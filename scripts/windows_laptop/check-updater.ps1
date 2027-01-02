# Харнесс автообновления (план 39, шаг 17): движок appcast (сравнение версий,
# разбор, тихая проверка, загрузка) и WinSparkle.dll по-настоящему — в
# SSH-сессии, где окна не видны: харнесс сам нажимает «Установить», DLL
# скачивает подписанный станцией файл, сверяет подпись EdDSA, запускает его
# и просит приложение завершиться. Файлы раздаёт станция:
#   sh scripts/windows_laptop/updater-serve.sh        (на станции, до остановки)
#   sh /tmp/iperon-white/sshps.sh check-updater.ps1    (сценарий, SSH-сессия)
# Реестр — раздел харнесса, не приложения (HKCU\Software\Iperon\HarnessUpdates).
# Сборка харнесса — 150, в appcast — 200: обновление «есть». Файл передаётся
# без BOM: с ним -EncodedCommand разбирает первую строку-комментарий как код.
param([string] $Server = "http://192.168.88.194:8766")
$ErrorActionPreference = "Stop"
$dir = "C:\iperon\tools\harness17"
$reg = "Software\Iperon\HarnessUpdates"
$marker = "C:\iperon\out\updater-target-ran.txt"
# Открытый ключ сборки (windows/runner/app_updater.cpp).
$key = "K0fHQs86p4PRf6TTG1NRzM+kFMozrGy68ghRQpDXC1g="

New-Item -ItemType Directory -Path $dir -Force | Out-Null
foreach ($f in "updater-harness.exe", "updater-target.exe", "WinSparkle.dll", "appcast-test.xml", "appcast-bad.xml") {
  Invoke-WebRequest "$Server/$f" -OutFile (Join-Path $dir $f) -UseBasicParsing
}
(Get-FileHash (Join-Path $dir "WinSparkle.dll") -Algorithm SHA256).Hash.ToLower()
$exe = Join-Path $dir "updater-harness.exe"

# Ожидания — проверки: «ok: …» / «FAIL: …», последняя строка «failed N, done»,
# код выхода 1 при провале (до этого сценарий только печатал exit-коды).
$script:failed = 0
function Check([bool] $ok, [string] $what) { if ($ok) { "ok: $what" } else { $script:failed++; "FAIL: $what" } }
function Run($arguments) {
  $out = @(& $exe @arguments 2>&1 | ForEach-Object { "$_" })
  $script:code = $LASTEXITCODE
  return $out
}
function Text($out) { return (($out | ForEach-Object { "$_" }) -join "`n").Trim() }

"== selftest"
$out = Run @("selftest"); $out | ForEach-Object { $_ }
Check ($script:code -eq 0) "selftest exit 0 (got $script:code)"

"== compare / parse / latest"
$out = Run @("compare", "1.2", "1.10"); $out | ForEach-Object { $_ }
Check ((Text $out) -eq "-1") "compare 1.2 vs 1.10 is -1 (got '$(Text $out)')"
$out = Run @("parse", (Join-Path $dir "appcast-test.xml")); $out | ForEach-Object { $_ }
Check ($script:code -eq 0 -and (Text $out) -match 'version=200 short=0\.0\.2 minimum= downloadable=1') "parse: one downloadable item 200 / 0.0.2 without minimum (got '$(Text $out)')"
$out = Run @("latest", (Join-Path $dir "appcast-test.xml"), "150")
Check ((Text $out) -eq 'latest: "0.0.2"') "latest for build 150 is 0.0.2 (got '$(Text $out)')"
$out = Run @("latest", (Join-Path $dir "appcast-test.xml"), "200")
Check ((Text $out) -eq 'latest: ""') "latest for build 200 is nothing (got '$(Text $out)')"

"== fetch / check (WinHTTP, сервер станции)"
$out = Run @("fetch", "$Server/appcast-test.xml"); $out | ForEach-Object { $_ }
Check ($script:code -eq 0 -and (Text $out) -match '^fetched: \d+ bytes') "fetch appcast (got exit $script:code, '$(Text $out)')"
$out = Run @("fetch", "$Server/missing.xml"); $out | ForEach-Object { $_ }
Check ($script:code -ne 0 -and (Text $out) -match '404') "fetch missing.xml is HTTP 404 (got exit $script:code, '$(Text $out)')"
$out = Run @("check", "$Server/appcast-test.xml", "150")
Check ($script:code -eq 0 -and (Text $out) -match '"0\.0\.2"') "check for build 150 offers 0.0.2 (got exit $script:code, '$(Text $out)')"
$out = Run @("check", "$Server/appcast-test.xml", "200")
Check ($script:code -eq 0 -and (Text $out) -match '""') "check for build 200 offers nothing (got exit $script:code, '$(Text $out)')"

"== ключ не принимается: Configure false"
$out = Run @("e2e", "$Server/appcast-test.xml", "-", "150", $reg, "5", "noclick"); $out | Select-Object -Last 3 | ForEach-Object { $_ }
Check ($script:code -eq 5) "bad key: exit 5 (got $script:code)"

function Reset-Harness {
  Remove-Item -Path "HKCU:\$reg" -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item $marker -Force -ErrorAction SilentlyContinue
}

"== e2e: верная подпись"
Reset-Harness
$out = Run @("e2e", "$Server/appcast-test.xml", $key, "150", $reg, "120"); $out | ForEach-Object { $_ }
Check ($script:code -eq 0) "good signature: exit 0 (got $script:code)"
Check (Test-Path $marker) "updater-target ran (marker)"
if (Test-Path $marker) { "marker: " + ((Get-Content $marker) -join " | ") } else { "marker: MISSING" }
"registry:"
reg query "HKCU\$reg"

"== повторный запуск в пределах интервала: без проверки и окна"
$out = Run @("e2e", "$Server/appcast-test.xml", $key, "150", $reg, "15", "noclick"); $out | Select-Object -Last 3 | ForEach-Object { $_ }
Check ($script:code -eq 3) "second run within the interval: exit 3 (got $script:code)"

"== e2e: испорченная подпись"
Reset-Harness
$out = Run @("e2e", "$Server/appcast-bad.xml", $key, "150", $reg, "60"); $out | ForEach-Object { $_ }
Check ($script:code -eq 2) "corrupted signature: exit 2 (got $script:code)"
Check (-not (Test-Path $marker)) "corrupted signature: updater-target did not run (marker absent)"

"== реестр харнесса после"
reg query "HKCU\$reg"
Reset-Harness
"failed $($script:failed), done"
if ($script:failed) { exit 1 }
