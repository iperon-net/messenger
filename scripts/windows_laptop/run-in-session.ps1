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
  if (Test-Path $file) { Get-Content $file } else { "no status file after $TimeoutSeconds s; task: " + (Get-ScheduledTask -TaskName $task | Get-ScheduledTaskInfo | Select-Object -ExpandProperty LastTaskResult) }
}
