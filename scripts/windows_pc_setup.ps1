#Requires -RunAsAdministrator
# Подготовка Windows-ПК к сборкам Iperon (docs/plans/39-windows-client.md, шаг 5).
#
#   powershell -ExecutionPolicy Bypass -File scripts\windows_pc_setup.ps1
#
# Запускается на самом ПК от имени администратора — вручную или по SSH. Ставит
# то, что нужно для `flutter build windows` и для удалённой работы по SSH:
# OpenSSH-сервер, Git, Visual Studio 2022 с нагрузкой C++ (по умолчанию Build
# Tools — для сборки достаточно, `flutter doctor` принимает и его, и IDE) и
# Flutter из репозитория по тегу (как FLUTTER_VERSION в .github/workflows).
# Идемпотентен: установленное пропускает, ничего не удаляет.
#
#   -FlutterVersion 3.50.0     тег Flutter
#   -FlutterDir C:\src\flutter куда клонировать Flutter (bin добавляется в PATH)
#   -VisualStudio BuildTools | Community

param(
  [string] $FlutterVersion = "3.50.0",
  [string] $FlutterDir = "C:\src\flutter",
  [ValidateSet("BuildTools", "Community")]
  [string] $VisualStudio = "BuildTools"
)

$ErrorActionPreference = "Stop"

function Refresh-Path {
  # Установщики меняют PATH в реестре — текущая сессия об этом не узнаёт сама.
  $env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" + [Environment]::GetEnvironmentVariable("Path", "User")
}

function Install-Winget([string] $Id, [string[]] $Arguments = @()) {
  if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    throw "winget not found: install App Installer (Microsoft Store) or install $Id by hand"
  }
  winget install --id $Id -e --accept-package-agreements --accept-source-agreements @Arguments
  if ($LASTEXITCODE -ne 0) { throw "winget install $Id failed with code $LASTEXITCODE" }
  Refresh-Path
}

Write-Host "== OpenSSH Server"
$capability = Get-WindowsCapability -Online -Name "OpenSSH.Server*"
if ($capability.State -ne "Installed") {
  Add-WindowsCapability -Online -Name $capability.Name | Out-Null
}
Set-Service -Name sshd -StartupType Automatic
if (-not (Get-Service -Name sshd).Running) { Start-Service -Name sshd }
if (-not (Get-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -ErrorAction SilentlyContinue)) {
  New-NetFirewallRule -Name "OpenSSH-Server-In-TCP" -DisplayName "OpenSSH Server (sshd)" -Enabled True `
    -Direction Inbound -Protocol TCP -Action Allow -LocalPort 22 | Out-Null
}
# Оболочка по умолчанию — PowerShell: удалённые команды и scp с путями Windows.
New-Item -Path "HKLM:\SOFTWARE\OpenSSH" -Force | Out-Null
New-ItemProperty -Path "HKLM:\SOFTWARE\OpenSSH" -Name DefaultShell -PropertyType String -Force `
  -Value "C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" | Out-Null

Write-Host "== Developer Mode, long paths"
# «Режим разработчика» — право на симлинки: плагины Flutter подключаются ими.
New-Item -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock" -Force | Out-Null
New-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock" `
  -Name AllowDevelopmentWithoutDevLicense -PropertyType DWord -Value 1 -Force | Out-Null
# Длинные пути (исходники плагинов в pub cache уходят за MAX_PATH); вступает
# после перезагрузки.
New-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem" `
  -Name LongPathsEnabled -PropertyType DWord -Value 1 -Force | Out-Null

Write-Host "== Git"
if (-not (Get-Command git -ErrorAction SilentlyContinue)) { Install-Winget "Git.Git" }
git config --system core.longpaths true

Write-Host "== Visual Studio 2022 ($VisualStudio)"
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
# Идентификатор нагрузки различается для IDE и Build Tools (flutter_tools:
# windows/visual_studio.dart принимает оба).
$workload = if ($VisualStudio -eq "BuildTools") { "Microsoft.VisualStudio.Workload.VCTools" } else { "Microsoft.VisualStudio.Workload.NativeDesktop" }
$installed = if (Test-Path $vswhere) { & $vswhere -latest -products * -requires $workload -property installationPath }
if (-not $installed) {
  Install-Winget "Microsoft.VisualStudio.2022.$VisualStudio" @("--override", "--wait --passive --norestart --add $workload --includeRecommended")
}

Write-Host "== Flutter $FlutterVersion"
$flutterBin = Join-Path $FlutterDir "bin"
if (-not (Test-Path (Join-Path $flutterBin "flutter.bat"))) {
  New-Item -ItemType Directory -Path (Split-Path $FlutterDir) -Force | Out-Null
  git clone --depth 1 --branch $FlutterVersion https://github.com/flutter/flutter.git $FlutterDir
}
$userPath = @([Environment]::GetEnvironmentVariable("Path", "User") -split ";" | Where-Object { $_ })
if ($userPath -notcontains $flutterBin) {
  [Environment]::SetEnvironmentVariable("Path", (@($flutterBin) + $userPath) -join ";", "User")
}
Refresh-Path

& (Join-Path $flutterBin "flutter.bat") precache --windows
Write-Host "== flutter doctor (сборке нужны пункты Flutter, Windows и Visual Studio)"
& (Join-Path $flutterBin "flutter.bat") doctor
