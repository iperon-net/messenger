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
# Ожидания шагов — проверки («ok:» / «FAIL:»), последняя строка «failed N, done»,
# код выхода 1 при провале: код харнеса и итог игры в его выводе.
$script:failed = 0
function Check([bool] $ok, [string] $what) { if ($ok) { $L.Add("ok: $what") } else { $script:failed++; $L.Add("FAIL: $what") } }
function Run($arguments) {
  $script:out = (& $Harness @arguments 2>&1 | Out-String).TrimEnd()
  $script:code = $LASTEXITCODE
}

$L = New-Object System.Collections.Generic.List[string]
$L.Add((Get-Date).ToString("HH:mm:ss"))
$L.Add("--- harness outputs (WASAPI endpoint ids and names)")
Run @("outputs")
$outputs = $script:out
$L.Add($outputs)
Check ($script:code -eq 0 -and $outputs.Trim().Length -gt 0) "outputs listed (exit $script:code)"
$L.Add("--- harness play (silence, 1 s file) through the default communication device, waited 1500 ms")
Run @("play", $Wav, "--ms", "1500"); $L.Add($script:out)
Check ($script:code -eq 0 -and $script:out -match "end of file" -and $script:out -match "wrote \d+ ms") "default device: file played to the end (exit $script:code)"
$L.Add("--- harness play looped for 700 ms, then stop")
Run @("play", $Wav, "--loop", "--ms", "700"); $L.Add($script:out)
Check ($script:code -eq 0 -and $script:out -match "stopped") "loop stopped by Stop (exit $script:code)"
$first = ($outputs -split "`r?`n" | Where-Object { $_ -match '\{' } | Select-Object -First 1)
if ($first) {
  $id = ($first -split ' \| ')[0]
  $L.Add("--- harness play through the listed device $id (300 ms of the loop, then stop)")
  Run @("play", $Wav, $id, "--loop", "--ms", "300"); $L.Add($script:out)
  Check ($script:code -eq 0) "listed device id accepted (exit $script:code)"
} else {
  $L.Add("FAIL: no output device listed, play by id skipped")
  $script:failed++
}
$L.Add("--- harness play through an unknown device id (error reported, sound goes to the default device)")
Run @("play", $Wav, "{0.0.0.00000000}.{00000000-0000-0000-0000-000000000000}", "--ms", "200"); $L.Add($script:out)
Check ($script:code -ne 0 -and $script:out -match "not found") "unknown device id: error reported (exit $script:code)"
$L.Add("--- harness missing file (error expected)")
Run @("missing"); $L.Add($script:out)
Check ($script:code -ne 0 -and $script:out -match "failed") "missing file: error reported (exit $script:code)"
$L.Add("--- harness state (sessionState)")
Run @("state"); $L.Add($script:out)
Check ($script:code -eq 0 -and $script:out.Trim().Length -gt 0) "sessionState read (exit $script:code)"

$L.Add("--- Windows: present audio endpoints (PnP, class AudioEndpoint): status | id | name")
Get-PnpDevice -Class AudioEndpoint -PresentOnly -ErrorAction SilentlyContinue | ForEach-Object {
  $L.Add(("{0} | {1} | {2}" -f $_.Status, ($_.InstanceId -replace '^SWD\\MMDEVAPI\\', ''), $_.FriendlyName))
}

$dir = Split-Path $StatusFile
if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
$L.Add("failed $($script:failed), done")
$L | Set-Content -Path $StatusFile -Encoding UTF8
if ($script:failed) { exit 1 }
