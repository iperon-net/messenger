# Смоук-тест сборки Iperon для Windows (docs/plans/39-windows-client.md):
# запуск, первый кадр, N секунд жизни, завершение. Окно показывается только
# после первого кадра (SetNextFrameCallback → Show в раннере), поэтому окно
# «Iperon» = первый кадр нарисован; иное окно — системный диалог, например об
# отсутствующей DLL. Exit code 0 — тест пройден.
#
#   powershell -ExecutionPolicy Bypass -File scripts\windows_smoke.ps1 -Exe <путь>\Iperon.exe
#
#   -AliveSeconds 20         сколько процесс должен прожить после первого кадра
#   -FirstFrameSeconds 60    сколько ждать окно
#   -Stdout / -Stderr        потоки запущенного процесса (выводятся в лог)

param(
  [Parameter(Mandatory = $true)] [string] $Exe,
  [int] $AliveSeconds = 20,
  [int] $FirstFrameSeconds = 60,
  [string] $Stdout = "smoke-stdout.txt",
  [string] $Stderr = "smoke-stderr.txt"
)

$ErrorActionPreference = "Stop"

$exe = (Resolve-Path $Exe).Path
$dir = Split-Path $exe
"smoke: $exe"
$start = Get-Date
$process = Start-Process -FilePath $exe -WorkingDirectory $dir -PassThru -RedirectStandardError $Stderr -RedirectStandardOutput $Stdout
try {
  $deadline = $start.AddSeconds($FirstFrameSeconds)
  while ($process.MainWindowHandle -eq 0) {
    Start-Sleep -Milliseconds 500
    $process.Refresh()
    if ($process.HasExited) { throw "Iperon exited early with code $($process.ExitCode)" }
    if ((Get-Date) -gt $deadline) { throw "no window within $FirstFrameSeconds s" }
  }
  $seconds = [int]((Get-Date) - $start).TotalSeconds
  if ($process.MainWindowTitle -ne "Iperon") { throw "window '$($process.MainWindowTitle)' after $seconds s, expected 'Iperon'" }
  "window 'Iperon' after $seconds s"
  Start-Sleep -Seconds $AliveSeconds
  $process.Refresh()
  if ($process.HasExited) { throw "Iperon exited within $AliveSeconds s after the first frame, code $($process.ExitCode)" }
  "alive after $AliveSeconds s"
} finally {
  $process.Refresh()
  if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force }
  # Остановка — не мгновенная: пока процесс не вышел, его файлы заняты (следующий
  # шаг — упаковка каталога или удаление установки).
  if (-not $process.WaitForExit(10000)) { throw "Iperon (pid $($process.Id)) did not exit in 10 s after Stop-Process" }
  $process.Dispose()
}
Get-Content $Stderr, $Stdout -ErrorAction SilentlyContinue
