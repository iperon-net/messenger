# Проверка окна и канала desktop (docs/plans/39-windows-client.md, шаг 11) — по
# SSH через run-in-session.ps1 (интерактивный сеанс, скриншоты — Desktop
# Duplication, как launch.ps1). Сценарий:
#
#   1. первый запуск — окно появилось, прямоугольник, DPI, тема рамки
#   1b. рамка за системой (тема приложения по умолчанию — system): временно
#       тёмная тема системы (реестр + рассылка ImmersiveColorSet) — рамка
#       тёмная; обратно светлую — светлая. Значение системы возвращается.
#   2. перемещение и размер (SetWindowPos) — записаны в HKCU\Software\Iperon\Window
#   3. крестик (WM_CLOSE) — окно спрятано, процесс жив, стрим работает
#   4. второй запуск, пока окно спрятано, — второй процесс вышел, окно первой
#      копии показано и активно, процесс один
#   5. перезапуск — положение и размер восстановлены (физическая позиция,
#      логический размер × DPI)
#   6. развёрнутое окно — после перезапуска развёрнуто
#   7. WM_ENDSESSION — приложение завершается по-настоящему (код 0)
#   8. журнал приложения — нет ошибок канала desktop (MissingPluginException,
#      неотвеченных методов)
#
# Перед началом закрывает сборки из C:\iperon\builds и стирает
# HKCU\Software\Iperon\Window (окно стартует по умолчанию — по центру);
# запомненные значения возвращаются в конце. После прогона приложение закрыто
# (и при ошибке сценария). Ожидания шагов 3–8 — проверки: последняя строка
# «done in … s, failed N», код выхода 1 при провале.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -Script C:\iperon\tools\check-window.ps1 `
#     -LaunchArgs "-Exe C:\iperon\builds\<каталог>\Iperon.exe -StatusFile C:\iperon\out\window\status.txt" -TimeoutSeconds 240
param(
  [Parameter(Mandatory = $true)] [string] $Exe,
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Ffmpeg = "C:\iperon\tools\ffmpeg\bin\ffmpeg.exe"
)
$ErrorActionPreference = "Stop"
Add-Type -Namespace Iperon -Name Native -MemberDefinition @"
[DllImport("user32.dll", SetLastError = true)] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr after, int X, int Y, int cx, int cy, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
[DllImport("user32.dll")] public static extern uint GetDpiForWindow(IntPtr hWnd);
[DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hWnd, int attr, out int value, int size);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, IntPtr wParam, string lParam, uint flags, uint timeout, out IntPtr result);
public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
"@

$out = Split-Path $StatusFile -Parent
New-Item -ItemType Directory -Path $out -Force | Out-Null
$script:lines = New-Object System.Collections.Generic.List[string]
function Say([string] $s) { $script:lines.Add($s); $script:lines | Set-Content -Path $StatusFile -Encoding UTF8 }

# Ошибка (Stop) иначе оборвала бы сценарий без последней строки.
trap { try { Say ("STOPPED: " + $_.Exception.Message + " (line " + $_.InvocationInfo.ScriptLineNumber + ")") } catch {}; exit 1 }

function Shot([string] $name) {
  if (-not (Test-Path $Ffmpeg)) { Say "screenshot $name skipped: ffmpeg not found"; return }
  $file = Join-Path $out "$name.png"
  # stderr нативной команды при Stop становится завершающей ошибкой (PS 5.1).
  $ErrorActionPreference = "Continue"
  $t = & $Ffmpeg -hide_banner -loglevel error -y -f lavfi -i "ddagrab=output_idx=0:framerate=2" -frames:v 1 -update 1 -vf "hwdownload,format=bgra" $file 2>&1
  $ErrorActionPreference = "Stop"
  if ($LASTEXITCODE -ne 0) { Say "screenshot $name failed: $t" }
}

function Rect([IntPtr] $h) {
  $r = New-Object Iperon.Native+RECT
  [void][Iperon.Native]::GetWindowRect($h, [ref]$r)
  return "{0},{1} {2}x{3}" -f $r.Left, $r.Top, ($r.Right - $r.Left), ($r.Bottom - $r.Top)
}

function FrameDark([IntPtr] $h) {
  $v = 0
  $hr = [Iperon.Native]::DwmGetWindowAttribute($h, 20, [ref]$v, 4)
  if ($hr -ne 0) { return "hr=$hr" }
  return $v
}

# Процессы, запущенные сценарием: закрываются в finally — ошибка сценария не
# оставляет их на экране ноутбука.
$script:started = New-Object System.Collections.Generic.List[int]
function Start-Iperon {
  $p = Start-Process -FilePath $Exe -WorkingDirectory (Split-Path $Exe) -PassThru
  $script:started.Add($p.Id)
  return $p
}
function Stop-Started {
  foreach ($id in $script:started) { Get-Process -Id $id -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue }
  $script:started.Clear()
  Start-Sleep -Milliseconds 500
}

$script:failed = 0
function Check([bool] $ok, [string] $what) {
  if ($ok) { Say "ok: $what" } else { $script:failed++; Say "FAIL: $what" }
}

$windowKey = "HKCU:\Software\Iperon\Window"
$savedPlacement = @{}
function Restore-Placement {
  Remove-Item $windowKey -ErrorAction SilentlyContinue
  if ($savedPlacement.Count) {
    New-Item -Path $windowKey -Force | Out-Null
    foreach ($name in $savedPlacement.Keys) { New-ItemProperty -Path $windowKey -Name $name -Type DWord -Value $savedPlacement[$name] -Force | Out-Null }
  }
  Say ("placement restored: " + (Window-Reg))
}

function Wait-Window($p) {
  # Окно показывается после первого кадра (SetNextFrameCallback -> Show); до
  # этого MainWindowHandle равен нулю у скрытого окна.
  $deadline = (Get-Date).AddSeconds(60)
  while ((Get-Date) -lt $deadline -and -not $p.HasExited) {
    $p.Refresh()
    if ($p.MainWindowHandle -ne [IntPtr]::Zero) { return $p.MainWindowHandle }
    Start-Sleep -Milliseconds 100
  }
  return [IntPtr]::Zero
}

function Window-Reg {
  $k = "HKCU:\Software\Iperon\Window"
  if (-not (Test-Path $k)) { return "no HKCU\Software\Iperon\Window" }
  $v = Get-ItemProperty $k
  return "X={0} Y={1} Width={2} Height={3} Maximized={4}" -f $v.X, $v.Y, $v.Width, $v.Height, $v.Maximized
}

function Procs { return @(Get-Process Iperon -ErrorAction SilentlyContinue).Count }
# Все процессы Iperon с путём и родителем — кто именно жив (для сведений и при странностях).
function Procs-Detail {
  Get-CimInstance Win32_Process -Filter "Name='Iperon.exe'" | ForEach-Object { Say ("   pid {0} parent {1} started {2:HH:mm:ss} {3}" -f $_.ProcessId, $_.ParentProcessId, $_.CreationDate, $_.ExecutablePath) }
}
# Остановить и убедиться, что процесс вышел: не вышел за 10 с — строка в статус.
function Stop-Iperon($p) {
  if ($p.HasExited) { return $true }
  Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
  $exited = $p.WaitForExit(10000)
  if (-not $exited) { Say ("WARN: pid {0} still alive 10 s after Stop-Process" -f $p.Id); Procs-Detail }
  return $exited
}

# --- подготовка -------------------------------------------------------------
# Только сборки из C:\iperon\builds: ноутбук общий, приложение, запущенное не из
# них, не трогаем (тогда вторая копия только покажет его окно — сценарий честно
# провалится).
Get-Process Iperon -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "C:\iperon\builds\*" } | Stop-Process -Force
# Запомненное положение окна — не наше: сценарий стартует с чистого и в конце
# возвращает как было.
if (Test-Path $windowKey) {
  (Get-ItemProperty $windowKey).PSObject.Properties | Where-Object { $_.Name -notlike "PS*" } | ForEach-Object { $savedPlacement[$_.Name] = $_.Value }
}
$light = (Get-ItemProperty "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -ErrorAction SilentlyContinue).AppsUseLightTheme
Say "system AppsUseLightTheme: $light"
$sw = [Diagnostics.Stopwatch]::StartNew()
$log = "$env:APPDATA\net.iperon\Iperon\logs\iperon.log"
$logOffset = 0
if (Test-Path $log) { $logOffset = (Get-Item $log).Length }

try {
  # Само удаление — внутри try: иначе ошибка между ним и finally оставила бы
  # положение окна человека удалённым.
  Remove-Item $windowKey -ErrorAction SilentlyContinue

  # --- 1. первый запуск -------------------------------------------------------
  $p1 = Start-Iperon
  $h1 = Wait-Window $p1
  if ($h1 -eq [IntPtr]::Zero) { Say "FAIL: no window after {0:N1} s (exited: {1})" -f $sw.Elapsed.TotalSeconds, $p1.HasExited; exit 1 }
  Start-Sleep -Milliseconds 800
  Say ("1 start: {0:N1} s, visible {1}, rect {2}, dpi {3}, zoomed {4}, frame dark {5}, reg: {6}" -f $sw.Elapsed.TotalSeconds, [Iperon.Native]::IsWindowVisible($h1), (Rect $h1), [Iperon.Native]::GetDpiForWindow($h1), [Iperon.Native]::IsZoomed($h1), (FrameDark $h1), (Window-Reg))
  Shot "1-start"
  Start-Sleep -Seconds 4
  $p1.Refresh()
  Say ("1 after 5 s: processes {0}, cpu {1:N1} s, memory {2:N0} MB, responding {3}" -f (Procs), $p1.TotalProcessorTime.TotalSeconds, ($p1.WorkingSet64 / 1MB), $p1.Responding)

  # --- 1b. рамка за системой --------------------------------------------------
  $personalize = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"
  function Broadcast-Theme {
    # Как Explorer при смене темы: WM_SETTINGCHANGE (0x1A) со строкой в lParam.
    $result = [IntPtr]::Zero
    [void][Iperon.Native]::SendMessageTimeout([IntPtr]0xFFFF, 0x1A, [IntPtr]::Zero, "ImmersiveColorSet", 2, 2000, [ref]$result)
  }
  if ($null -ne $light) {
    try {
      Set-ItemProperty $personalize -Name AppsUseLightTheme -Type DWord -Value 0
      Broadcast-Theme
      Start-Sleep -Milliseconds 1500
      Say ("1b system dark: frame dark {0}" -f (FrameDark $h1))
      Shot "1b-system-dark"
    } finally {
      Set-ItemProperty $personalize -Name AppsUseLightTheme -Type DWord -Value $light
      Broadcast-Theme
    }
    Start-Sleep -Milliseconds 1500
    Say ("1b system light again: frame dark {0}, AppsUseLightTheme {1}" -f (FrameDark $h1), (Get-ItemProperty $personalize).AppsUseLightTheme)
  } else { Say "1b skipped: no AppsUseLightTheme value" }

  # --- 2. перемещение и размер ------------------------------------------------
  $dpi = [Iperon.Native]::GetDpiForWindow($h1)
  $scale = $dpi / 96.0
  # Логический размер 900×600 в физических пикселях.
  $w = [int](900 * $scale); $h = [int](600 * $scale)
  [void][Iperon.Native]::SetWindowPos($h1, [IntPtr]::Zero, 160, 120, $w, $h, 0x44)  # SWP_SHOWWINDOW | SWP_NOZORDER
  Start-Sleep -Milliseconds 800
  $rect2 = Rect $h1
  Say ("2 moved: rect {0}, reg: {1}" -f $rect2, (Window-Reg))
  Shot "2-moved"

  # --- 3. крестик -------------------------------------------------------------
  [void][Iperon.Native]::PostMessage($h1, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)  # WM_CLOSE
  Start-Sleep -Milliseconds 1500
  $p1.Refresh()
  Say ("3 close: visible {0}, processes {1}, exited {2}" -f [Iperon.Native]::IsWindowVisible($h1), (Procs), $p1.HasExited)
  Check ((-not [Iperon.Native]::IsWindowVisible($h1)) -and (-not $p1.HasExited)) "close hides the window, process alive"
  Shot "3-closed"

  # --- 4. второй запуск, пока окно спрятано -----------------------------------
  $p2 = Start-Iperon
  $exited = $p2.WaitForExit(20000)
  Start-Sleep -Milliseconds 1500
  $fg = [Iperon.Native]::GetForegroundWindow()
  $p1.Refresh()
  Say ("4 second launch: second exited {0} (code {1}), first visible {2}, foreground is ours {3}, processes {4}" -f $exited, $(if ($exited) { $p2.ExitCode } else { "-" }), [Iperon.Native]::IsWindowVisible($h1), ($fg -eq $h1), (Procs))
  Check ($exited -and [Iperon.Native]::IsWindowVisible($h1) -and ($fg -eq $h1)) "second launch: second copy exits, first shown and in front"
  Shot "4-second-launch"

  # --- 5. перезапуск: восстановление ------------------------------------------
  $before = Window-Reg
  [void](Stop-Iperon $p1)
  $p3 = Start-Iperon
  $h3 = Wait-Window $p3
  if ($h3 -eq [IntPtr]::Zero) { Say "FAIL: no window on relaunch"; exit 1 }
  Start-Sleep -Milliseconds 800
  Say ("5 relaunch: rect {0} (saved {1}), zoomed {2}, visible {3}, processes {4} (started pid {5})" -f (Rect $h3), $before, [Iperon.Native]::IsZoomed($h3), [Iperon.Native]::IsWindowVisible($h3), (Procs), $p3.Id)
  Procs-Detail
  Check ((Rect $h3) -eq $rect2) "placement restored: $rect2"
  Shot "5-restored"

  # --- 6. развёрнутое ---------------------------------------------------------
  [void][Iperon.Native]::ShowWindow($h3, 3)  # SW_MAXIMIZE
  Start-Sleep -Milliseconds 1000
  Say ("6 maximize: zoomed {0}, reg: {1}" -f [Iperon.Native]::IsZoomed($h3), (Window-Reg))
  [void](Stop-Iperon $p3)
  $p4 = Start-Iperon
  $h4 = Wait-Window $p4
  Start-Sleep -Milliseconds 1000
  Say ("6 relaunch: zoomed {0}, rect {1}, reg: {2}" -f [Iperon.Native]::IsZoomed($h4), (Rect $h4), (Window-Reg))
  Check ([Iperon.Native]::IsZoomed($h4)) "maximized state restored"
  Shot "6-maximized"
  [void][Iperon.Native]::ShowWindow($h4, 9)  # SW_RESTORE
  Start-Sleep -Milliseconds 800
  Say ("6 restored back: zoomed {0}, rect {1}" -f [Iperon.Native]::IsZoomed($h4), (Rect $h4))

  # --- 7. WM_ENDSESSION -------------------------------------------------------
  [void][Iperon.Native]::PostMessage($h4, 0x16, [IntPtr]1, [IntPtr]::Zero)  # WM_ENDSESSION, wParam = end
  $ended = $p4.WaitForExit(20000)
  Start-Sleep -Milliseconds 500
  Say ("7 WM_ENDSESSION: exited {0} (code {1}), processes {2}" -f $ended, $(if ($ended) { $p4.ExitCode } else { "-" }), (Procs))
  Check ($ended -and $p4.ExitCode -eq 0) "WM_ENDSESSION quits for real (code 0)"
  Shot "7-ended"
  if (-not $ended) { [void](Stop-Iperon $p4) }

  # --- 8. журнал --------------------------------------------------------------
  # Только то, что дописано с начала прогона (смещение файла до старта).
  $run = @()
  if (Test-Path $log) {
    $fs = [IO.File]::Open($log, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
    try {
      [void]$fs.Seek($logOffset, [IO.SeekOrigin]::Begin)
      $reader = New-Object IO.StreamReader($fs, [Text.Encoding]::UTF8)
      $run = @($reader.ReadToEnd() -split "`r?`n" | Where-Object { $_ })
    } finally { $fs.Dispose() }
  }
  if ($run.Count) {
    $errors = @($run | Select-String -Pattern "MissingPluginException|desktop: |Unhandled Exception|MissingPluginException\(.*desktop")
    Say ("8 log: {0} lines of this run, channel/desktop errors: {1}" -f $run.Count, $errors.Count)
    $errors | Select-Object -First 10 | ForEach-Object { Say ("8   " + $_.Line.Trim()) }
    Say "8 last lines:"
    $run | Select-Object -Last 12 | ForEach-Object { Say ("8   " + $_.Trim()) }
    Check ($errors.Count -eq 0) "no channel/desktop errors in the log of this run"
  } else { Say "8 log: nothing new at $log" }
  Say ("done in {0:N0} s, failed {1}" -f $sw.Elapsed.TotalSeconds, $script:failed)
} finally {
  Stop-Started
  Restore-Placement
}
if ($script:failed) { exit 1 }
