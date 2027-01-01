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
param([Parameter(Mandatory = $true)] [string] $LaunchArgs, [int] $TimeoutSeconds = 120, [string] $Script = "C:\iperon\tools\launch.ps1")
$ErrorActionPreference = "Stop"
# Сценарий кликает мышью и клавиатурой на рабочем столе того, кто вошёл в
# систему. Ноутбук общий: чужой рабочий стол — не наш, останавливаемся.
$console = (Get-CimInstance Win32_ComputerSystem).UserName
if (-not $console) { throw "nobody is logged on at the console: the script has no desktop to run in" }
if ((($console -split "\\")[-1]) -ne $env:USERNAME) { throw "the console session belongs to $console, this SSH session to $env:USERNAME: the script would run in someone else's desktop" }
$task = "IperonLaunch"
$action = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File $Script $LaunchArgs"
# Имя пользователя — из Win32_ComputerSystem: по SSH USERDOMAIN даёт WORKGROUP,
# и Register-ScheduledTask с «WORKGROUP\kostya» не находит SID.
$principal = New-ScheduledTaskPrincipal -UserId (Get-CimInstance Win32_ComputerSystem).UserName -LogonType Interactive -RunLevel Limited
Register-ScheduledTask -TaskName $task -Action $action -Principal $principal -Force | Out-Null
if ($LaunchArgs -match '-StatusFile (\S+)') { Remove-Item $Matches[1] -ErrorAction SilentlyContinue }
Start-ScheduledTask -TaskName $task
if ($LaunchArgs -match '-StatusFile (\S+)') {
  $file = $Matches[1]
  $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
  while (-not (Test-Path $file) -and (Get-Date) -lt $deadline) { Start-Sleep -Seconds 1 }
  if (Test-Path $file) { Get-Content $file; return }
  # Не начал писать статус — задача (или приложение в ней) зависла: остановить
  # её и процессы тестовых сборок, иначе они остаются на экране ноутбука.
  Stop-ScheduledTask -TaskName $task -ErrorAction SilentlyContinue
  Get-Process Iperon, sample, toast-harness -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "C:\iperon\*" } | Stop-Process -Force -ErrorAction SilentlyContinue
  throw "no status file after $TimeoutSeconds s: task stopped, last result " + (Get-ScheduledTask -TaskName $task | Get-ScheduledTaskInfo | Select-Object -ExpandProperty LastTaskResult)
}
