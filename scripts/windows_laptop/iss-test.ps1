# Тихая установка и удаление IperonSetup.exe на ноутбуке — по SSH (docs/plans/
# 39-windows-client.md, шаг 6). Повторяет проверки шага "Install silently, smoke
# test the installed copy, uninstall" из windows.yaml; запуск установленной копии
# — отдельным вызовом в интерактивном сеансе:
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\iss-test.ps1 -Mode install
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -LaunchArgs "-Exe $env:LOCALAPPDATA\Programs\Iperon\Iperon.exe -StatusFile C:\iperon\out\inst.txt"
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\iss-test.ps1 -Mode uninstall
#
# Установщик — результат iss-compile.ps1. AppId у него настоящий: установка
# ставится как настоящая, поэтому «Install» отказывается, если уже стоит
# чужая установка (иначе установщик заменил бы её), а «Uninstall» удаляет
# только ту, что поставил этот тест (отметка iss-installed.txt от «Install»
# — каталог и версия совпадают с реестром).
param([ValidateSet("Install", "Uninstall")] [string] $Mode = "Install")
$ErrorActionPreference = "Stop"
$installer = "C:\iperon\iss\build\windows\installer\IperonSetup.exe"
# AppId из Iperon.iss + суффикс _is1 — ключ удаления per-user установки в HKCU.
$key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{50B57EC7-4489-4D32-8921-8EF8620B2594}_is1"
$marker = "C:\iperon\out\iss-installed.txt"
if ($Mode -eq "Install") {
  # AppId настоящий: установщик не «ставит рядом», а обновляет то, что стоит с
  # тем же AppId. Стоит чужая установка (не отмечена этим тестом) — отказ: иначе
  # тест заменил бы Iperon человека своей сборкой, а «Uninstall» удалил бы его.
  if ((Test-Path $key) -and -not (Test-Path $marker)) {
    $other = Get-ItemProperty $key
    throw "an Iperon installation not made by this test exists ($($other.InstallLocation), $($other.DisplayVersion)): the installer would replace it - not running; remove it by hand or test on a free account"
  }
  $log = "C:\iperon\out\install.log"
  $setup = Start-Process -FilePath $installer -ArgumentList "/VERYSILENT","/SUPPRESSMSGBOXES","/NORESTART","/SP-","/LOG=$log" -Wait -PassThru
  if ($setup.ExitCode -ne 0) { throw "installer exit code $($setup.ExitCode)" }
  "installer exit code $($setup.ExitCode)"
  $install = Get-ItemProperty $key
  "installed to: $($install.InstallLocation), version $($install.DisplayVersion), publisher $($install.Publisher)"
  $installed = Join-Path $install.InstallLocation "Iperon.exe"
  if (-not (Test-Path $installed)) { throw "Iperon.exe not found in $($install.InstallLocation)" }
  $dev = Get-ChildItem $install.InstallLocation -Recurse -File -Include *.lib, *.exp
  if ($dev) { throw "development files installed: $(($dev.FullName | Select-Object -First 5) -join ', ')" } else { "no *.lib/*.exp: ok" }
  $shortcut = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Iperon.lnk"
  if (-not (Test-Path $shortcut)) { throw "Start Menu shortcut missing: $shortcut" } else { "start menu shortcut: ok" }
  "desktop shortcut: " + (Test-Path (Join-Path ([Environment]::GetFolderPath("Desktop")) "Iperon.lnk"))
  "size: {0:N1} MB, files {1}" -f ((Get-ChildItem $install.InstallLocation -Recurse -File | Measure-Object Length -Sum).Sum / 1MB), (Get-ChildItem $install.InstallLocation -Recurse -File).Count
  "exe version: " + (Get-Item $installed).VersionInfo.FileVersion
  # Отметка — каталог и версия тестовой установки: «Uninstall» сверяет с ними.
  Set-Content -Path $marker -Value ("{0}|{1}" -f $install.InstallLocation, $install.DisplayVersion) -Encoding ASCII
} else {
  if (-not (Test-Path $marker)) { throw "no ${marker}: Iperon was not installed by iss-test.ps1 -Mode Install; a user's installation is not removed" }
  $install = Get-ItemProperty $key
  # Стоит уже не то, что поставил тест (человек переустановил свой Iperon поверх) — не трогаем.
  $marked = (Get-Content $marker -ErrorAction SilentlyContinue) -join ""
  if ($marked -ne ("{0}|{1}" -f $install.InstallLocation, $install.DisplayVersion)) {
    throw "installed is $($install.InstallLocation) $($install.DisplayVersion), the test installed '$marked': not removing - it is not the test installation"
  }
  # Inno кладёт деинсталлятор в {app}\unins000.exe.
  $uninstaller = Join-Path $install.InstallLocation "unins000.exe"
  "uninstaller: $uninstaller"
  $un = Start-Process -FilePath $uninstaller -ArgumentList "/VERYSILENT","/SUPPRESSMSGBOXES","/NORESTART" -Wait -PassThru
  if ($un.ExitCode -ne 0) { throw "uninstaller exit code $($un.ExitCode)" }
  $deadline = (Get-Date).AddSeconds(60)
  $left = @($install.InstallLocation, $key, "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Iperon.lnk")
  while (@($left | Where-Object { Test-Path $_ }).Count -and ((Get-Date) -lt $deadline)) { Start-Sleep -Milliseconds 500 }
  $left = @($left | Where-Object { Test-Path $_ })
  if ($left.Count) { throw "left after uninstall: $($left -join ', ')" }
  Remove-Item $marker -Force
  "uninstalled: no install dir, registry key or shortcut left"
}
