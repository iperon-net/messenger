# Запуск скрипта в интерактивном сеансе пользователя ноутбука (docs/plans/
# 39-windows-client.md, шаг 5). Вызывается по SSH: сеанс SSH живёт в session 0
# без рабочего стола, поэтому скрипт запускается запланированной задачей
# IperonLaunch от консольного пользователя, а её статус-файл печатается сюда.
# По SSH — только так (иначе политика выполнения не пускает):
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -LaunchArgs "-Exe C:\iperon\builds\<каталог>\Iperon.exe -StatusFile C:\iperon\out\status.txt"
#
#   -LaunchArgs      аргументы запускаемого скрипта одной строкой (обязательно;
#                    для launch.ps1 их собирает go.ps1)
#   -Script          запускаемый скрипт (по умолчанию launch.ps1)
#   -TimeoutSeconds  сколько ждать статус-файл
#
# Скрипт сначала проверяется парсером PowerShell: сценарий с ошибкой разбора
# под -File молча выходит с кодом 1, без статус-файла это выглядит как
# зависание. По таймауту останавливаются задача и процессы тестовых сборок,
# появившиеся после её запуска; запущенные до неё (Iperon, открытый
# человеком на этом же ноутбуке) остаются. Ждёт конца задачи (до
# -TimeoutSeconds), не первой строки статус-файла. При запущенном удалённом
# доступе (RustDesk, AnyDesk) и уже идущей задаче — отказ.
param([Parameter(Mandatory = $true)] [string] $LaunchArgs, [int] $TimeoutSeconds = 120, [string] $Script = "C:\iperon\tools\launch.ps1")
$ErrorActionPreference = "Stop"
# Сценарий кликает мышью и клавиатурой на рабочем столе того, кто вошёл в
# систему. Ноутбук общий: чужой рабочий стол — не наш, останавливаемся.
$console = (Get-CimInstance Win32_ComputerSystem).UserName
if (-not $console) { throw "nobody is logged on at the console: the script has no desktop to run in" }
if ((($console -split "\\")[-1]) -ne $env:USERNAME) { throw "the console session belongs to $console, this SSH session to $env:USERNAME: the script would run in someone else's desktop" }
# Удалённый доступ (RustDesk, AnyDesk): человек работает за этим же рабочим
# столом — часто с погашенным дисплеем ноутбука, — и ввод идёт не с его
# клавиатуры. Сценарий с мышью и клавиатурой мешал бы ему.
$remote = @(Get-Process RustDesk, AnyDesk -ErrorAction SilentlyContinue)
if ($remote.Count) { throw "remote desktop software is running ($($remote.Name | Select-Object -Unique)): someone may be working at this desktop - not starting" }
if (-not (Test-Path $Script)) { throw "no script $Script" }
$tokens = $null; $errors = $null
[void][System.Management.Automation.Language.Parser]::ParseFile($Script, [ref]$tokens, [ref]$errors)
if ($errors.Count -gt 0) {
  foreach ($e in $errors) { Write-Host ("{0}: {1}" -f $e.Extent.StartLineNumber, $e.Message) }
  throw "$Script does not parse"
}
$task = "IperonLaunch"
# Задача одна на все сценарии: одновременные прогоны не предусмотрены (по одному за раз).
if ((Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue).State -eq "Running") { throw "task $task is already running: one scenario at a time" }
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File $Script $LaunchArgs"
# Имя пользователя — из Win32_ComputerSystem: по SSH USERDOMAIN даёт WORKGROUP,
# и Register-ScheduledTask с «WORKGROUP\kostya» не находит SID.
$principal = New-ScheduledTaskPrincipal -UserId (Get-CimInstance Win32_ComputerSystem).UserName -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName $task -Action $action -Principal $principal -Force | Out-Null
if ($LaunchArgs -match '-StatusFile (\S+)') { Remove-Item $Matches[1] -ErrorAction SilentlyContinue }
# Процессы под C:\iperon (сборки, любые харнессы) — кандидаты на уборку.
# Запущенные до нас не наши: на общем ноутбуке это может быть Iperon, открытый
# человеком. Закрываются только появившиеся после запуска задачи — и только
# когда задача не закончилась или не дала статус.
function Test-Procs { @(Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "C:\iperon\*" } | ForEach-Object { $_.Id }) }
$before = Test-Procs
Start-ScheduledTask -TaskName $task
if ($LaunchArgs -match '-StatusFile (\S+)') {
  $file = $Matches[1]
  $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
  # Ждём конца задачи, а не первой строки статус-файла: сценарий, начавший
  # писать статус и зависший, иначе оставался на экране ноутбука. Задача видна
  # «Running» не сразу после запуска и очень короткий сценарий успевает
  # закончиться между опросами — поэтому конец задачи считается только вместе
  # со статус-файлом (он удалён перед запуском: появился — сценарий был).
  $state = "Running"
  while ((Get-Date) -lt $deadline) {
    $state = (Get-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue).State
    if ($state -ne "Running" -and (Test-Path $file)) { break }
    Start-Sleep -Seconds 1
  }
  $result = (Get-ScheduledTask -TaskName $task | Get-ScheduledTaskInfo | Select-Object -ExpandProperty LastTaskResult)
  # Зависла — остановить задачу и запущенные ею процессы тестовых сборок.
  # Закончилась без статус-файла (ошибка до первой записи) — процессы тоже убрать.
  if ($state -eq "Running") { Stop-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue; Start-Sleep -Seconds 1 }
  if ($state -eq "Running" -or -not (Test-Path $file)) {
    Test-Procs | Where-Object { $before -notcontains $_ } | Stop-Process -Force -ErrorAction SilentlyContinue
  }
  if (Test-Path $file) { Get-Content $file }
  if ($state -eq "Running") { throw "still running after $TimeoutSeconds s: task stopped, processes from C:\iperon started by it closed, last result $result" }
  if (-not (Test-Path $file)) { throw "no status file after $TimeoutSeconds s: task ended with result $result, processes from C:\iperon started by it closed" }
}
