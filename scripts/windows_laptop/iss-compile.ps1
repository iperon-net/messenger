# Компиляция Iperon.iss на ноутбуке — без прогона CI (docs/plans/39-windows-client.md,
# шаг 6; Inno Setup ставит install-inno-setup.ps1). Повторяет шаг "Build installer"
# windows.yaml: собирает дерево как в репозитории (windows\installer + иконка раннера
# в windows\runner\resources — иконка извлекается из exe сборки) и берёт распакованную
# сборку как источник. Результат — C:\iperon\iss\build\windows\installer\IperonSetup.exe.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\iss-compile.ps1 `
#     -Source C:\iperon\builds\dev-<run-id> [-Version 0.0.0+1] [-VersionNumber 0.0.0.1]
#
#   Iperon.iss берётся из C:\iperon\tools\Iperon.iss (копия windows/installer/Iperon.iss).
param(
  [Parameter(Mandatory = $true)] [string] $Source,
  [string] $Version = "0.0.0+1",
  [string] $VersionNumber = "0.0.0.1"
)
$ErrorActionPreference = "Stop"
$tree = "C:\iperon\iss"
$iscc = Get-ChildItem "${env:ProgramFiles(x86)}", "$env:ProgramFiles" -Directory -Filter "Inno Setup*" |
  ForEach-Object { Join-Path $_.FullName "ISCC.exe" } | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $iscc) { throw "ISCC.exe not found (install-inno-setup.ps1)" }
if (-not (Test-Path (Join-Path $Source "Iperon.exe"))) { throw "no Iperon.exe under $Source" }
$output = "$tree\build\windows\installer\IperonSetup.exe"
# Прежний установщик убирается до компиляции: иначе после ошибки следующий тест
# поставил бы старую сборку.
if (Test-Path $output) { Remove-Item $output -Force }
New-Item -ItemType Directory -Path "$tree\windows\installer", "$tree\windows\runner\resources" -Force | Out-Null
Copy-Item "C:\iperon\tools\Iperon.iss" "$tree\windows\installer\Iperon.iss" -Force
$ico = "$tree\windows\runner\resources\app_icon.ico"
if (-not (Test-Path $ico)) {
  Add-Type -AssemblyName System.Drawing
  $icon = [System.Drawing.Icon]::ExtractAssociatedIcon((Join-Path $Source "Iperon.exe"))
  $fs = [IO.File]::Create($ico); $icon.Save($fs); $fs.Close()
}
$ErrorActionPreference = "Continue"
& $iscc "/Qp" "/DMyAppVersion=$Version" "/DMyAppVersionNumber=$VersionNumber" "/DSourceDir=$Source" "$tree\windows\installer\Iperon.iss" 2>&1 | ForEach-Object { "$_" }
if ($LASTEXITCODE -ne 0) { throw "ISCC failed with code $LASTEXITCODE" }
if (-not (Test-Path $output)) { throw "ISCC produced no $output" }
Get-ChildItem "$tree\build\windows\installer" -File | ForEach-Object { "{0} {1:N1} MB" -f $_.Name, ($_.Length / 1MB) }
