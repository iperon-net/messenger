# Тихая установка собранного установщика, смоук установленной копии, удаление
# (docs/plans/39-windows-client.md, шаги 6 и 18): per-user установка без UAC
# (PrivilegesRequired=lowest) — каталог установки читаем из HKCU, проверяем, что
# *.lib/*.exp не поставились и ярлык «Пуска» на месте; установленная копия проходит
# тот же смоук, что и распакованная сборка (windows_smoke.ps1). Удаляется и при
# красном смоуке. Вызывает scripts/windows_release.sh. Exit code 0 — пройдено.
#
#   pwsh -NoProfile -File scripts/windows_install_smoke.ps1 -Installer <путь>\Iperon.exe `
#     [-Version "0.0.753+75301"] [-Log install.log]
#
#   -Version   запись «Установка и удаление программ» должна показывать её
#   -Log       журнал Inno Setup (absolute path), в лог — артефакт

param(
  [Parameter(Mandatory = $true)] [string] $Installer,
  [string] $Version = "",
  [string] $Log = "install.log"
)

$ErrorActionPreference = "Stop"

$installer = (Resolve-Path $Installer).Path
$setup = Start-Process -FilePath $installer -ArgumentList "/VERYSILENT","/SUPPRESSMSGBOXES","/NORESTART","/SP-","/LOG=$PWD\$Log" -Wait -PassThru
if ($setup.ExitCode -ne 0) { throw "installer exit code $($setup.ExitCode)" }

$key = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{50B57EC7-4489-4D32-8921-8EF8620B2594}_is1"
$install = Get-ItemProperty $key
"installed to: $($install.InstallLocation), version $($install.DisplayVersion)"
if ($Version -and $install.DisplayVersion -ne $Version) {
  throw "installed version '$($install.DisplayVersion)', expected '$Version'"
}
$installed = Join-Path $install.InstallLocation "Iperon.exe"
if (-not (Test-Path $installed)) { throw "Iperon.exe not found in $($install.InstallLocation)" }
$dev = Get-ChildItem $install.InstallLocation -Recurse -File -Include *.lib, *.exp
if ($dev) { throw "development files installed: $(($dev.FullName | Select-Object -First 5) -join ', ')" }
$shortcut = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Iperon.lnk"
if (-not (Test-Path $shortcut)) { throw "Start Menu shortcut missing: $shortcut" }

try {
  & (Join-Path $PSScriptRoot "windows_smoke.ps1") -Exe $installed -Stdout installed-stdout.txt -Stderr installed-stderr.txt
} finally {
  # Inno кладёт деинсталлятор в {app}\unins000.exe (UninstallFilesDir по умолчанию);
  # при удалении он копирует себя в %TEMP% и выходит — ждём, пока приложение
  # действительно исчезнет.
  $uninstaller = Join-Path $install.InstallLocation "unins000.exe"
  if (Test-Path $uninstaller) {
    Start-Process -FilePath $uninstaller -ArgumentList "/VERYSILENT","/SUPPRESSMSGBOXES","/NORESTART" -Wait
  }
  $deadline = (Get-Date).AddSeconds(60)
  while ((Test-Path $installed) -and ((Get-Date) -lt $deadline)) { Start-Sleep -Milliseconds 500 }
  if (Test-Path $installed) { throw "uninstall left $installed" }
  "uninstalled"
}
