# Проверка доступа к микрофону и камере (docs/plans/39-windows-client.md, шаг 14) —
# по SSH через run-in-session.ps1 (интерактивный сеанс: статус права знает
# процесс пользователя). Харнесс media-harness.exe (scripts/windows_laptop/harness)
# спрашивает систему тем же media_access.cpp, что и раннер; сценарий рядом
# читает, не меняя, переключатели «Параметров → Конфиденциальность и
# безопасность» (HKLM CapabilityAccessManager: ConsentStore — приложения из
# Microsoft Store, NonPackaged — классические). Ответ системы и реестр должны
# сходиться: Value Allow ↔ allowed, Deny ↔ denied.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -Script C:\iperon\tools\check-media-access.ps1 `
#     -LaunchArgs "-StatusFile C:\iperon\out\media-access\status.txt" -TimeoutSeconds 60
param(
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Harness = "C:\iperon\tools\media-harness.exe"
)
$ErrorActionPreference = "Continue"
$L = New-Object System.Collections.Generic.List[string]
$L.Add((Get-Date).ToString("HH:mm:ss"))
$L.Add("--- harness (AppCapability)")
$L.Add((& $Harness 2>&1 | Out-String).TrimEnd())
$L.Add("--- Windows")
$os = Get-CimInstance Win32_OperatingSystem
$L.Add($os.Caption + " build " + $os.BuildNumber)
$L.Add("--- ConsentStore")
foreach ($cap in "microphone", "webcam") {
  foreach ($scope in "", "\NonPackaged") {
    $key = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\$cap$scope"
    $value = (Get-ItemProperty -Path $key -Name Value -ErrorAction SilentlyContinue).Value
    if ($value) { $L.Add("$cap$scope : $value") } else { $L.Add("$cap$scope : (нет значения)") }
  }
}
$dir = Split-Path $StatusFile
if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
$L | Set-Content -Path $StatusFile -Encoding UTF8
