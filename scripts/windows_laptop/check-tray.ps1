# Проверка значка в трее и автозапуска (docs/plans/39-windows-client.md, шаг 12) —
# по SSH через run-in-session.ps1 (интерактивный сеанс, скриншоты — Desktop
# Duplication, как launch.ps1). Новый значок Windows прячет под «^» (скрытые
# значки), пока пользователь не включит для него «Всегда отображать» в
# Параметрах, — сценарий допускает оба места и кликает по значку настоящей
# мышью по прямоугольнику из Shell_NotifyIconGetRect (переполнение открыто).
# Сценарий:
#
#   1. обычный запуск — окно появилось, у трея на одну кнопку больше
#      (TB_BUTTONCOUNT до запуска и после), снимок переполнения со значком
#   2. крестик — окно спрятано, процесс жив; клик по значку — окно показано
#      и активно (сообщение приходит от Explorer, а не от сценария)
#   3. правый клик — меню («Открыть Iperon» / «Завершить Iperon»), снимок;
#      меню закрывается клавишей Esc
#   4. «Завершить» — меню открывается снова, выбор клавишами (Вниз, Вниз,
#      Enter), только пока окно меню существует и активно наше окно; процесс
#      вышел с кодом 0
#   5. автозапуск: запуск с --autostart — окно не показывается, процесс жив,
#      значок есть; клик по значку показывает окно
#   6. журнал приложения — без ошибок канала desktop
#
# После прогона приложение закрыто.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -Script C:\iperon\tools\check-tray.ps1 `
#     -LaunchArgs "-Exe C:\iperon\builds\<каталог>\Iperon.exe -StatusFile C:\iperon\out\tray\status.txt" -TimeoutSeconds 240
param(
  [Parameter(Mandatory = $true)] [string] $Exe,
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Ffmpeg = "C:\iperon\tools\ffmpeg\bin\ffmpeg.exe"
)
$ErrorActionPreference = "Stop"
Add-Type -Namespace Iperon -Name Tray -MemberDefinition @"
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder name, int max);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, uint data, UIntPtr extra);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
[DllImport("shell32.dll")] public static extern int Shell_NotifyIconGetRect(ref NOTIFYICONIDENTIFIER id, out RECT rect);
public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
public struct NOTIFYICONIDENTIFIER { public uint cbSize; public IntPtr hWnd; public uint uID; public Guid guidItem; }
"@

$out = Split-Path $StatusFile -Parent
New-Item -ItemType Directory -Path $out -Force | Out-Null
$script:lines = New-Object System.Collections.Generic.List[string]
function Say([string] $s) { $script:lines.Add($s); $script:lines | Set-Content -Path $StatusFile -Encoding UTF8 }

function Shot([string] $name) {
  if (-not (Test-Path $Ffmpeg)) { Say "screenshot $name skipped: ffmpeg not found"; return }
  $file = Join-Path $out "$name.png"
  # stderr нативной команды при Stop становится завершающей ошибкой (PS 5.1).
  $ErrorActionPreference = "Continue"
  $t = & $Ffmpeg -hide_banner -loglevel error -y -f lavfi -i "ddagrab=output_idx=0:framerate=2" -frames:v 1 -update 1 -vf "hwdownload,format=bgra" $file 2>&1
  $ErrorActionPreference = "Stop"
  if ($LASTEXITCODE -ne 0) { Say "screenshot $name failed: $t" }
}

function Press([byte] $key) {
  [Iperon.Tray]::keybd_event($key, 0, 0, [UIntPtr]::Zero)
  [Iperon.Tray]::keybd_event($key, 0, 2, [UIntPtr]::Zero)  # KEYEVENTF_KEYUP
}

function Click([int] $x, [int] $y, [bool] $right) {
  [void][Iperon.Tray]::SetCursorPos($x, $y)
  Start-Sleep -Milliseconds 150
  $down = 0x0008; $up = 0x0010  # правая кнопка
  if (-not $right) { $down = 0x0002; $up = 0x0004 }  # левая
  [Iperon.Tray]::mouse_event($down, 0, 0, 0, [UIntPtr]::Zero)
  [Iperon.Tray]::mouse_event($up, 0, 0, 0, [UIntPtr]::Zero)
}

# Панель задач: кнопка «^», окно переполнения и число кнопок в тулбарах
# (TB_BUTTONCOUNT): видимые значки и скрытые.
function Count([IntPtr] $toolbar) {
  $r = [IntPtr]::Zero
  if ($toolbar -eq [IntPtr]::Zero) { return -1 }
  [void][Iperon.Tray]::SendMessageTimeout($toolbar, 0x0418, [IntPtr]::Zero, [IntPtr]::Zero, 2, 2000, [ref]$r)
  return $r.ToInt32()
}
function TrayInfo {
  $tray = [Iperon.Tray]::FindWindow("Shell_TrayWnd", [NullString]::Value)
  $notify = [Iperon.Tray]::FindWindowEx($tray, [IntPtr]::Zero, "TrayNotifyWnd", [NullString]::Value)
  $visible = [Iperon.Tray]::FindWindowEx($notify, [IntPtr]::Zero, "ToolbarWindow32", [NullString]::Value)
  $chevron = [Iperon.Tray]::FindWindowEx($notify, [IntPtr]::Zero, "Button", [NullString]::Value)
  $c = New-Object Iperon.Tray+RECT
  if ($chevron -ne [IntPtr]::Zero) { [void][Iperon.Tray]::GetWindowRect($chevron, [ref]$c) }
  $overflowWindow = [Iperon.Tray]::FindWindow("NotifyIconOverflowWindow", [NullString]::Value)
  $overflow = [IntPtr]::Zero
  if ($overflowWindow -ne [IntPtr]::Zero) { $overflow = [Iperon.Tray]::FindWindowEx($overflowWindow, [IntPtr]::Zero, "ToolbarWindow32", [NullString]::Value) }
  return @{ chevron = $chevron; chevronLeft = $c.Left; visible = (Count $visible); overflow = (Count $overflow) }
}
function Open-Overflow($info) {
  if ($info.chevron -eq [IntPtr]::Zero) { return $false }
  [void][Iperon.Tray]::PostMessage($info.chevron, 0x0201, [IntPtr]1, [IntPtr]::Zero)  # WM_LBUTTONDOWN
  [void][Iperon.Tray]::PostMessage($info.chevron, 0x0202, [IntPtr]::Zero, [IntPtr]::Zero)  # WM_LBUTTONUP
  Start-Sleep -Milliseconds 1500
  $w = [Iperon.Tray]::FindWindow("NotifyIconOverflowWindow", [NullString]::Value)
  return ($w -ne [IntPtr]::Zero -and [Iperon.Tray]::IsWindowVisible($w))
}

# Прямоугольник значка (окно + uID 1): на панели задач — слева от «^», иначе
# в открытом переполнении; $null — Explorer значка не нашёл.
function IconRect([IntPtr] $window, $info) {
  $id = New-Object Iperon.Tray+NOTIFYICONIDENTIFIER
  $id.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($id)
  $id.hWnd = $window
  $id.uID = 1
  $r = New-Object Iperon.Tray+RECT
  $hr = [Iperon.Tray]::Shell_NotifyIconGetRect([ref]$id, [ref]$r)
  if ($hr -ne 0) { Say ("icon not found: hr=0x{0:X8}" -f $hr); return $null }
  $where = "taskbar"
  if ($info.chevron -ne [IntPtr]::Zero -and $r.Left -ge $info.chevronLeft) { $where = "overflow" }
  Say ("icon rect {0},{1} {2}x{3} ({4})" -f $r.Left, $r.Top, ($r.Right - $r.Left), ($r.Bottom - $r.Top), $where)
  return $r
}

function Start-Iperon([string] $arguments) {
  $start = @{ FilePath = $Exe; WorkingDirectory = (Split-Path $Exe); PassThru = $true }
  if ($arguments) { $start.ArgumentList = $arguments }
  return Start-Process @start
}

# Окно по классу (спрятанное у процесса не видно через MainWindowHandle).
function Find-Window {
  $deadline = (Get-Date).AddSeconds(60)
  do {
    # $null PowerShell превратил бы в пустой заголовок; нужен настоящий null.
    $h = [Iperon.Tray]::FindWindow("IperonWindow", [NullString]::Value)
    if ($h -ne [IntPtr]::Zero) { return $h }
    Start-Sleep -Milliseconds 100
  } while ((Get-Date) -lt $deadline)
  return [IntPtr]::Zero
}

function Wait-Visible([IntPtr] $h) {
  $deadline = (Get-Date).AddSeconds(60)
  do {
    if ([Iperon.Tray]::IsWindowVisible($h)) { return $true }
    Start-Sleep -Milliseconds 100
  } while ((Get-Date) -lt $deadline)
  return $false
}

function Procs { return @(Get-Process Iperon -ErrorAction SilentlyContinue).Count }
function MenuWindow { return [Iperon.Tray]::FindWindow("#32768", [NullString]::Value) }
function ForegroundClass {
  $sb = New-Object System.Text.StringBuilder 64
  [void][Iperon.Tray]::GetClassName([Iperon.Tray]::GetForegroundWindow(), $sb, 64)
  return $sb.ToString()
}

# Открыть переполнение, найти значок и кликнуть по нему (левой или правой);
# false — значка нет.
function Click-Icon([IntPtr] $window, [bool] $right) {
  $info = TrayInfo
  [void](Open-Overflow $info)
  $r = IconRect $window $info
  if ($null -eq $r) { Press 0x1B; return $false }
  Click ([int](($r.Left + $r.Right) / 2)) ([int](($r.Top + $r.Bottom) / 2)) $right
  return $true
}

# --- подготовка -------------------------------------------------------------
Get-Process Iperon -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep -Milliseconds 500
$base = TrayInfo
$sw = [Diagnostics.Stopwatch]::StartNew()
Say ("tray before start: visible toolbar {0} buttons, hidden toolbar {1} buttons" -f $base.visible, $base.overflow)

# --- 1. обычный запуск ------------------------------------------------------
$p1 = Start-Iperon ""
$h1 = Find-Window
if ($h1 -eq [IntPtr]::Zero) { Stop-Process -Id $p1.Id -Force; Say ("FAIL: no window after {0:N1} s" -f $sw.Elapsed.TotalSeconds); exit 1 }
$visible = Wait-Visible $h1
Start-Sleep -Milliseconds 2000
$info = TrayInfo
[void](Open-Overflow $info)
$info = TrayInfo
$r1 = IconRect $h1 $info
Say ("1 start: {0:N1} s, visible {1}; toolbar buttons visible {2}->{3}, hidden {4}->{5}, processes {6}" -f $sw.Elapsed.TotalSeconds, $visible, $base.visible, $info.visible, $base.overflow, $info.overflow, (Procs))
Shot "1-overflow"
Press 0x1B
Start-Sleep -Milliseconds 600
if ($null -eq $r1) { Stop-Process -Id $p1.Id -Force; Say "FAIL: no tray icon"; exit 1 }

# --- 2. крестик, затем клик по значку ---------------------------------------
[void][Iperon.Tray]::PostMessage($h1, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)  # WM_CLOSE
Start-Sleep -Milliseconds 1500
Say ("2 close: visible {0}, processes {1}" -f [Iperon.Tray]::IsWindowVisible($h1), (Procs))
[void](Click-Icon $h1 $false)
Start-Sleep -Milliseconds 1500
Say ("2 tray click: visible {0}, foreground is ours {1}" -f [Iperon.Tray]::IsWindowVisible($h1), ([Iperon.Tray]::GetForegroundWindow() -eq $h1))

# --- 3. меню ----------------------------------------------------------------
[void](Click-Icon $h1 $true)
Start-Sleep -Milliseconds 1500
$menu = (MenuWindow) -ne [IntPtr]::Zero
Say ("3 menu open: menu window {0}, foreground class '{1}'" -f $menu, (ForegroundClass))
Shot "3-menu"
if ($menu) { Press 0x1B; Start-Sleep -Milliseconds 800 }
Say ("3 after Esc: menu window {0}, processes {1}" -f ((MenuWindow) -ne [IntPtr]::Zero), (Procs))

# --- 4. «Завершить» из меню --------------------------------------------------
[void](Click-Icon $h1 $true)
Start-Sleep -Milliseconds 1500
$menu = (MenuWindow) -ne [IntPtr]::Zero
if ($menu -and [Iperon.Tray]::GetForegroundWindow() -eq $h1) {
  Start-Sleep -Milliseconds 300
  Press 0x28; Start-Sleep -Milliseconds 300; Press 0x28; Start-Sleep -Milliseconds 300; Press 0x0D  # Down, Down, Enter
  $exited = $p1.WaitForExit(20000)
  Start-Sleep -Milliseconds 500
  $code = "-"; if ($exited) { $code = $p1.ExitCode }
  Say ("4 quit from menu: exited {0} (code {1}), processes {2}" -f $exited, $code, (Procs))
} else {
  Say "4 quit from menu skipped: menu is not open or not ours"
}
if (-not $p1.HasExited) { if ($menu) { Press 0x1B }; Stop-Process -Id $p1.Id -Force }
Start-Sleep -Milliseconds 800

# --- 5. автозапуск скрытым --------------------------------------------------
$p5 = Start-Iperon "--autostart"
$h5 = Find-Window
if ($h5 -eq [IntPtr]::Zero) { Stop-Process -Id $p5.Id -Force; Say "FAIL: no window object on autostart"; exit 1 }
Start-Sleep -Seconds 6
$p5.Refresh()
$info = TrayInfo
[void](Open-Overflow $info)
$info = TrayInfo
$r5 = IconRect $h5 $info
Say ("5 autostart after 6 s: visible {0}; toolbar buttons visible {1}, hidden {2} (before start {3}/{4}), processes {5}, cpu {6:N1} s" -f [Iperon.Tray]::IsWindowVisible($h5), $info.visible, $info.overflow, $base.visible, $base.overflow, (Procs), $p5.TotalProcessorTime.TotalSeconds)
Shot "5-autostart-hidden"
if ($null -ne $r5) { Click ([int](($r5.Left + $r5.Right) / 2)) ([int](($r5.Top + $r5.Bottom) / 2)) $false } else { Press 0x1B }
Start-Sleep -Milliseconds 2000
Say ("5 tray click: visible {0}, foreground is ours {1}" -f [Iperon.Tray]::IsWindowVisible($h5), ([Iperon.Tray]::GetForegroundWindow() -eq $h5))
Shot "5-autostart-shown"
if (-not $p5.HasExited) { Stop-Process -Id $p5.Id -Force }
Start-Sleep -Milliseconds 800

# --- 6. журнал --------------------------------------------------------------
$log = "$env:APPDATA\net.iperon\Iperon\logs\iperon.log"
if (Test-Path $log) {
  $lines = Get-Content $log
  $start = ($lines | Select-String -Pattern (" {0:HH:mm}" -f (Get-Date).AddMinutes(-3)) | Select-Object -First 1).LineNumber
  $run = if ($start) { $lines[($start - 1)..($lines.Count - 1)] } else { $lines | Select-Object -Last 300 }
  $errors = @($run | Select-String -Pattern "MissingPlugin|desktop: |Unhandled Exception|\[exception\]|\[error\]")
  Say ("6 log: {0} lines, channel/desktop errors: {1}" -f $run.Count, $errors.Count)
  $errors | Select-Object -First 8 | ForEach-Object { Say ("6   " + $_.Line.Trim()) }
} else { Say "6 log: no log at $log" }
Say ("done in {0:N0} s" -f $sw.Elapsed.TotalSeconds)
