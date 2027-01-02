# Проверка динамиков звонка (docs/plans/39-windows-client.md, шаг 19) — по SSH
# через run-in-session.ps1 (интерактивный сеанс: звук играет поток пользователя).
# Харнесс audio-harness.exe (scripts/windows_laptop/harness) — тот же
# audio_output.cpp, что и раннер: перечисляет устройства вывода (id — строка
# конечной точки WASAPI, имя — PKEY_Device_FriendlyName; их же отдаёт WebRTC),
# играет silence.wav (без звука: ноутбук общий) и читает снимок sessionState.
# Сверка — PnP-устройства класса AudioEndpoint: тот же id конечной точки
# (SWD\MMDEVAPI\{0.0.0.00000000}.…) и то же имя.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -Script C:\iperon\tools\check-audio-output.ps1 `
#     -LaunchArgs "-StatusFile C:\iperon\out\audio-output\status.txt" -TimeoutSeconds 90
param(
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Harness = "C:\iperon\tools\audio-harness.exe",
  [string] $Wav = "C:\iperon\tools\silence.wav"
)
$ErrorActionPreference = "Continue"
# Харнесс пишет имена устройств в UTF-8: иначе PowerShell читает его вывод в
# кодовой странице консоли и русские имена превращаются в мусор.
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
function Run($arguments) { (& $Harness @arguments 2>&1 | Out-String).TrimEnd() }

$L = New-Object System.Collections.Generic.List[string]
$L.Add((Get-Date).ToString("HH:mm:ss"))
$L.Add("--- harness outputs (WASAPI endpoint ids and names)")
$outputs = Run @("outputs")
$L.Add($outputs)
$L.Add("--- harness play (silence, 1 s file) through the default communication device, waited 1500 ms")
$L.Add((Run @("play", $Wav, "--ms", "1500")))
$L.Add("--- harness play looped for 700 ms, then stop")
$L.Add((Run @("play", $Wav, "--loop", "--ms", "700")))
$first = ($outputs -split "`r?`n" | Where-Object { $_ -match '\{' } | Select-Object -First 1)
if ($first) {
  $id = ($first -split ' \| ')[0]
  $L.Add("--- harness play through the listed device $id (300 ms of the loop, then stop)")
  $L.Add((Run @("play", $Wav, $id, "--loop", "--ms", "300")))
}
$L.Add("--- harness play through an unknown device id (error reported, sound goes to the default device)")
$L.Add((Run @("play", $Wav, "{0.0.0.00000000}.{00000000-0000-0000-0000-000000000000}", "--ms", "200")))
$L.Add("--- harness missing file (error expected)")
$L.Add((Run @("missing")))
$L.Add("--- harness state (sessionState)")
$L.Add((Run @("state")))

$L.Add("--- Windows: present audio endpoints (PnP, class AudioEndpoint): status | id | name")
Get-PnpDevice -Class AudioEndpoint -PresentOnly -ErrorAction SilentlyContinue | ForEach-Object {
  $L.Add(("{0} | {1} | {2}" -f $_.Status, ($_.InstanceId -replace '^SWD\\MMDEVAPI\\', ''), $_.FriendlyName))
}

$dir = Split-Path $StatusFile
if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
$L | Set-Content -Path $StatusFile -Encoding UTF8
