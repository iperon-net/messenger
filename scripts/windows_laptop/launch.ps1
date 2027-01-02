# Запуск приложения на экране ноутбука со скриншотами по моментам (docs/plans/
# 39-windows-client.md, шаг 5). Работает только внутри интерактивного сеанса —
# через run-in-session.ps1; по SSH его вызывает go.ps1.
#
# Скриншот — Desktop Duplication (ffmpeg ddagrab, ставит install-ffmpeg.ps1).
# GDI-захват (CopyFromScreen, PrintWindow) содержимого Flutter-окна не
# показывает: клиентскую область отдаёт пустой, а со временем перестаёт
# показывать и сами окна, — суждать о рендере по нему нельзя.
#
#   -Exe          запускаемый файл
#   -Waits        секунды с запуска для статуса и скриншота ("6,15")
#   -Prefix       имя скриншотов <Prefix>-<секунды>.png (в каталоге статус-файла)
#   -StatusFile   куда писать статус (обязательно)
#   -KeepRunning  не завершать приложение после последнего снимка
#   -ExeArgs      аргументы приложения одной строкой
#   -Env          переменные окружения "NAME=VALUE;NAME=VALUE"
#   -Ffmpeg       путь к ffmpeg.exe
param(
  [Parameter(Mandatory = $true)] [string] $Exe,
  [string] $Waits = "6,15",
  [string] $Prefix = "shot",
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [switch] $KeepRunning,
  [string] $ExeArgs = "",
  [string] $Env = "",
  [string] $Ffmpeg = "C:\iperon\tools\ffmpeg\bin\ffmpeg.exe"
)
$ErrorActionPreference = "Stop"
$out = Split-Path $StatusFile -Parent
New-Item -ItemType Directory -Path $out -Force | Out-Null
foreach ($pair in ($Env -split ";" | Where-Object { $_ })) {
  $kv = $pair -split "=", 2
  if ($kv.Count -eq 2) { Set-Item -Path ("Env:" + $kv[0]) -Value $kv[1] }
}
$stdout = Join-Path $out "app-stdout.txt"
$stderr = Join-Path $out "app-stderr.txt"
$start = @{ FilePath = $Exe; WorkingDirectory = (Split-Path $Exe); PassThru = $true; RedirectStandardOutput = $stdout; RedirectStandardError = $stderr }
if ($ExeArgs) { $start.ArgumentList = $ExeArgs }
$sw = [Diagnostics.Stopwatch]::StartNew()
$p = Start-Process @start
$done = $false
try {
  $status = "exe: $Exe`npid: $($p.Id), session: $($p.SessionId)"
  # Раннер показывает окно только после первого кадра (SetNextFrameCallback ->
  # Show), поэтому появление окна = первый кадр нарисован.
  $deadline = (Get-Date).AddSeconds(60)
  while (-not $p.MainWindowHandle -and (Get-Date) -lt $deadline -and -not $p.HasExited) { Start-Sleep -Milliseconds 100; $p.Refresh() }
  $status += "`nwindow handle after {0:N1} s" -f $sw.Elapsed.TotalSeconds
  foreach ($w in ($Waits -split "," | ForEach-Object { [int]$_.Trim() })) {
    $left = $w * 1000 - $sw.ElapsedMilliseconds
    if ($left -gt 0) { Start-Sleep -Milliseconds $left }
    $p.Refresh()
    $line = "t={0} s: " -f $w
    if ($p.HasExited) { $line += "exited, code $($p.ExitCode)" }
    else { $line += "window '$($p.MainWindowTitle)', responding $($p.Responding), cpu {0:N1} s, memory {1:N0} MB" -f $p.TotalProcessorTime.TotalSeconds, ($p.WorkingSet64 / 1MB) }
    if (-not $p.HasExited) {
      $shot = Join-Path $out ("{0}-{1}.png" -f $Prefix, $w)
      if (Test-Path $Ffmpeg) {
        # stderr нативной команды при Stop становится завершающей ошибкой (PS 5.1).
        $ErrorActionPreference = "Continue"
        $t = & $Ffmpeg -hide_banner -loglevel error -y -f lavfi -i "ddagrab=output_idx=0:framerate=2" -frames:v 1 -update 1 -vf "hwdownload,format=bgra" $shot 2>&1
        $ErrorActionPreference = "Stop"
        $line += ", shot $shot"
        if ($LASTEXITCODE -ne 0) {
          $line += " (ffmpeg exit ${LASTEXITCODE}: $t)"
          # Дисплей не активен (крышка закрыта, дисплей выключен) - DuplicateOutput даёт E_ACCESSDENIED.
          if ("$t" -match "access denied") { $line += " [display inactive: lid closed?]" }
        }
      } else {
        $line += ", no screenshot: ffmpeg not found at $Ffmpeg (install-ffmpeg.ps1)"
      }
    }
    $status += "`n$line"
    if ($p.HasExited) { break }
  }
  $done = $true
} finally {
  # Ошибка сценария не оставляет приложение на экране ноутбука (и с
  # -KeepRunning: его держат открытым после удачного прогона); статус пишется
  # и при ошибке.
  if ((-not $KeepRunning -or -not $done) -and -not $p.HasExited) {
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    if ($p.WaitForExit(10000)) { $status += "`nstopped" } else { $status += "`nstill running after Stop-Process (pid $($p.Id))" }
  }
  $status | Set-Content -Path $StatusFile -Encoding ASCII
}
