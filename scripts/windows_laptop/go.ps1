# Запуск сборки из C:\iperon\builds\<Build> на ноутбуке — по SSH (docs/plans/
# 39-windows-client.md, шаг 5): гасит предыдущий запуск, вызывает launch.ps1 в
# интерактивном сеансе (run-in-session.ps1), печатает статус, хвосты stdout/stderr
# приложения и хвост лога приложения. Скриншоты — C:\iperon\out\<Prefix>-*.png.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\go.ps1 -Build dev-<run-id> [-Waits 6,15] [-Prefix shot] [-KeepRunning] [-Env "NAME=VALUE"] [-ExeArgs "..."]
#
#   -Build      каталог сборки под C:\iperon\builds (Iperon.exe или первый *.exe)
#   -KeepRunning оставить приложение открытым (например, чтобы посмотреть глазами)
param(
  [Parameter(Mandatory = $true)] [string] $Build,
  [string] $Waits = "6,15",
  [string] $Prefix = "shot",
  [switch] $KeepRunning,
  [string] $ExeArgs = "",
  [string] $Env = ""
)
$ErrorActionPreference = "Stop"
# Каталог сборки — только имя под C:\iperon\builds: «..» или абсолютный путь
# запустили бы и закрыли приложение вне тестовых сборок.
if ($Build -match '[\\/:*?"<>|]' -or $Build -eq "." -or $Build -eq "..") { throw "Build must be a plain directory name under C:\iperon\builds, got '$Build'" }
$dir = "C:\iperon\builds\$Build"
$exe = Join-Path $dir "Iperon.exe"
if (-not (Test-Path $exe)) { $exe = Get-ChildItem $dir -Filter *.exe | Select-Object -First 1 -ExpandProperty FullName }
if (-not $exe -or -not (Test-Path $exe)) { throw "no exe under $dir" }
# Только сборки из C:\iperon\builds: ноутбук общий, приложение, запущенное не из них, не трогаем.
Get-Process Iperon, sample -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "C:\iperon\builds\*" } | Stop-Process -Force
$launchArgs = "-Exe $exe -Waits $Waits -Prefix $Prefix -StatusFile C:\iperon\out\status.txt"
if ($KeepRunning) { $launchArgs += " -KeepRunning" }
if ($ExeArgs) { $launchArgs += " -ExeArgs `"$ExeArgs`"" }
if ($Env) { $launchArgs += " -Env `"$Env`"" }
& C:\iperon\tools\run-in-session.ps1 -LaunchArgs $launchArgs
"== stdout"
Get-Content C:\iperon\out\app-stdout.txt -ErrorAction SilentlyContinue | Select-Object -Last 15
"== stderr"
Get-Content C:\iperon\out\app-stderr.txt -ErrorAction SilentlyContinue | Select-Object -Last 25
"== app log"
$log = "$env:APPDATA\net.iperon\Iperon\logs\iperon.log"
if (Test-Path $log) { Get-Content $log -Tail 25 } else { "no log at $log" }
