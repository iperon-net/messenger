#Requires -RunAsAdministrator
# Подготовка Windows-ПК как тестового устройства Iperon (docs/plans/39-windows-client.md, шаг 5).
#
#   powershell -ExecutionPolicy Bypass -File scripts\windows_pc_setup.ps1 -AgentKey "ssh-rsa AAAA…"
#
# Запускается на самом ПК от имени администратора. Сборки клиент получает из
# GitHub Actions (.github/workflows/windows.yaml, dev-job), поэтому по умолчанию
# ставится только то, что нужно для удалённой работы по SSH: OpenSSH-сервер и
# открытый ключ агента. Ключ -AgentKey можно опустить и добавить ключ вручную.
# Идемпотентен: установленное пропускает, ничего не удаляет.
#
#   -AgentKey "ssh-rsa AAAA…"  ключ, который получит доступ к ПК
#   -WithToolchain            плюс инструменты для локальных `flutter build
#                             windows` (решение плана — собирать в CI)
#   -FlutterVersion 3.50.0    тег Flutter (с -WithToolchain)
#   -FlutterDir C:\src\flutter куда клонировать Flutter (bin добавляется в PATH)
#   -VisualStudio BuildTools | Community

param(
  [string] $AgentKey = "",
  [switch] $WithToolchain,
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

if ($AgentKey) {
  Write-Host "== Agent key"
  # Администраторам sshd раздаёт ключи из ProgramData (файл должен быть доступен
  # только администраторам и SYSTEM — иначе sshd его игнорирует), остальным — из
  # профиля; пишем в оба. Add-Content без -Encoding пишет ASCII: BOM сломал бы
  # первую строку ключа.
  $adminKeys = "C:\ProgramData\ssh\administrators_authorized_keys"
  foreach ($file in @((Join-Path $env:USERPROFILE ".ssh\authorized_keys"), $adminKeys)) {
    if ((Test-Path $file) -and (Select-String -Path $file -SimpleMatch $AgentKey -Quiet)) { continue }
    New-Item -ItemType Directory -Path (Split-Path $file) -Force | Out-Null
    if (Test-Path $file) {
      $text = Get-Content $file -Raw
      if ($text -and -not $text.EndsWith("`n")) { Add-Content -Path $file -Value "" }
    }
    Add-Content -Path $file -Value $AgentKey
  }
  # Права — по SID (имя группы «Администраторы» зависит от языка системы).
  icacls $adminKeys /inheritance:r /grant "*S-1-5-32-544:F" /grant "*S-1-5-18:F" | Out-Null
  if ($LASTEXITCODE -ne 0) { throw "icacls failed with code $LASTEXITCODE" }
}

if ($WithToolchain) {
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
  if ($LASTEXITCODE -ne 0) { throw "git config failed with code $LASTEXITCODE" }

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
    # Не склонировалось — PATH не трогаем и дальше не идём.
    if ($LASTEXITCODE -ne 0) { throw "git clone flutter failed with code $LASTEXITCODE" }
  }
  $userPath = @([Environment]::GetEnvironmentVariable("Path", "User") -split ";" | Where-Object { $_ })
  if ($userPath -notcontains $flutterBin) {
    [Environment]::SetEnvironmentVariable("Path", (@($flutterBin) + $userPath) -join ";", "User")
  }
  Refresh-Path

  & (Join-Path $flutterBin "flutter.bat") precache --windows
  if ($LASTEXITCODE -ne 0) { throw "flutter precache --windows failed with code $LASTEXITCODE" }
  Write-Host "== flutter doctor (сборке нужны пункты Flutter, Windows и Visual Studio)"
  & (Join-Path $flutterBin "flutter.bat") doctor
}
