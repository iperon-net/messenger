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

"== selftest"
& $exe selftest
"selftest exit: $LASTEXITCODE"

"== compare / parse / latest"
& $exe compare 1.2 1.10
& $exe parse (Join-Path $dir "appcast-test.xml")
& $exe latest (Join-Path $dir "appcast-test.xml") 150
& $exe latest (Join-Path $dir "appcast-test.xml") 200

"== fetch / check (WinHTTP, сервер станции)"
& $exe fetch "$Server/appcast-test.xml"
"fetch exit: $LASTEXITCODE"
& $exe fetch "$Server/missing.xml"
"fetch missing exit: $LASTEXITCODE"
& $exe check "$Server/appcast-test.xml" 150
& $exe check "$Server/appcast-test.xml" 200

"== ключ не принимается: Configure false"
& $exe e2e "$Server/appcast-test.xml" - 150 $reg 5 noclick
"exit: $LASTEXITCODE (expected 5)"

function Reset-Harness {
  Remove-Item -Path "HKCU:\$reg" -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item $marker -Force -ErrorAction SilentlyContinue
}

"== e2e: верная подпись"
Reset-Harness
& $exe e2e "$Server/appcast-test.xml" $key 150 $reg 120
"e2e exit: $LASTEXITCODE (expected 0)"
if (Test-Path $marker) { "marker: " + ((Get-Content $marker) -join " | ") } else { "marker: MISSING" }
"registry:"
reg query "HKCU\$reg"

"== повторный запуск в пределах интервала: без проверки и окна"
& $exe e2e "$Server/appcast-test.xml" $key 150 $reg 15 noclick
"second exit: $LASTEXITCODE (expected 3)"

"== e2e: испорченная подпись"
Reset-Harness
& $exe e2e "$Server/appcast-bad.xml" $key 150 $reg 60
"bad exit: $LASTEXITCODE (expected 2)"
"marker after bad: " + (Test-Path $marker) + " (expected False)"

"== реестр харнесса после"
reg query "HKCU\$reg"
"done"
