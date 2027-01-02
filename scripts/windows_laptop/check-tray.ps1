# Проверка значка в трее и автозапуска (docs/plans/39-windows-client.md, шаг 12) —
# по SSH через run-in-session.ps1 (интерактивный сеанс, скриншоты — Desktop
# Duplication, как launch.ps1). Новый значок Windows прячет под «^» (скрытые
# значки), пока пользователь не включит для него «Всегда отображать» в
# Параметрах, — сценарий допускает оба места и кликает по значку настоящей
# мышью по прямоугольнику из Shell_NotifyIconGetRect при открытом
# переполнении. Окно переполнения само не закрывается — ни от Esc, ни от клика
# по значку, — поэтому открывается и закрывается по состоянию, кнопкой «^».
# Сценарий:
#
#   1. обычный запуск — окно появилось, значок найден, снимок переполнения
#      со значком (подсказка «Iperon»); число кнопок в тулбарах — для сведений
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
# После прогона приложение закрыто (и при ошибке сценария). Клавиши — только
# пока меню на месте и активно наше окно; окно ищется по PID запущенного
# процесса. Ожидания шагов 2–6 — проверки: последняя строка «done in … s,
# failed N», код выхода 1 при провале.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -Script C:\iperon\tools\check-tray.ps1 `
#     -LaunchArgs "-Exe C:\iperon\builds\<каталог>\Iperon.exe -StatusFile C:\iperon\out\tray\status.txt" -TimeoutSeconds 240
param(
  [Parameter(Mandatory = $true)] [string] $Exe,
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Ffmpeg = "C:\iperon\tools\ffmpeg\bin\ffmpeg.exe",
  # Сценарий кликает настоящей мышью и жмёт клавиши: ноутбук общий, при вводе
  # за последние N секунд он не трогается (код выхода 2).
  [int] $MinIdleSeconds = 60
)
$ErrorActionPreference = "Stop"
Add-Type -Namespace Iperon -Name Tray -MemberDefinition @"
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Unicode)] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
[DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LASTINPUTINFO info);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder name, int max);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, uint data, UIntPtr extra);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, IntPtr wParam, IntPtr lParam, uint flags, uint timeout, out IntPtr result);
[DllImport("shell32.dll")] public static extern int Shell_NotifyIconGetRect(ref NOTIFYICONIDENTIFIER id, out RECT rect);
public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
public struct NOTIFYICONIDENTIFIER { public uint cbSize; public IntPtr hWnd; public uint uID; public Guid guidItem; }
public struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
"@

$out = Split-Path $StatusFile -Parent
New-Item -ItemType Directory -Path $out -Force | Out-Null
$script:lines = New-Object System.Collections.Generic.List[string]
# Файл могут читать по SSH во время прогона (Get-Content в другом процессе
# иногда сталкивается с записью) — запись повторяется.
function Say([string] $s) {
  $script:lines.Add($s)
  for ($i = 0; $i -lt 10; $i++) {
    try { $script:lines | Set-Content -Path $StatusFile -Encoding UTF8; return } catch { Start-Sleep -Milliseconds 200 }
  }
}
# Ошибка (Stop) иначе оборвала бы сценарий без последней строки.
trap { try { Say ("STOPPED: " + $_.Exception.Message) } catch {}; exit 1 }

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
  return @{ chevron = $chevron; chevronTop = $c.Top; visible = (Count $visible); overflow = (Count $overflow) }
}
function OverflowVisible {
  $w = [Iperon.Tray]::FindWindow("NotifyIconOverflowWindow", [NullString]::Value)
  return ($w -ne [IntPtr]::Zero -and [Iperon.Tray]::IsWindowVisible($w))
}
function Click-Chevron {
  $info = TrayInfo
  if ($info.chevron -eq [IntPtr]::Zero) { return $false }
  [void][Iperon.Tray]::PostMessage($info.chevron, 0x0201, [IntPtr]1, [IntPtr]::Zero)  # WM_LBUTTONDOWN
  [void][Iperon.Tray]::PostMessage($info.chevron, 0x0202, [IntPtr]::Zero, [IntPtr]::Zero)  # WM_LBUTTONUP
  return $true
}
# Кнопка «^» переключает окно переполнения: сначала смотрим, открыто ли оно.
function Set-Overflow([bool] $open) {
  if ((OverflowVisible) -eq $open) { return $true }
  if (-not (Click-Chevron)) { return $false }
  $deadline = (Get-Date).AddSeconds(4)
  while ((OverflowVisible) -ne $open -and (Get-Date) -lt $deadline) { Start-Sleep -Milliseconds 100 }
  return ((OverflowVisible) -eq $open)
}

# Прямоугольник значка (окно + uID 1) при открытом переполнении: над панелью
# задач — в переполнении, иначе на панели; $null — Explorer значка не нашёл
# (S_OK приходит не сразу после открытия — опрашиваем до 3 с).
function IconRect([IntPtr] $window, $info) {
  $id = New-Object Iperon.Tray+NOTIFYICONIDENTIFIER
  $id.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($id)
  $id.hWnd = $window
  $id.uID = 1
  $r = New-Object Iperon.Tray+RECT
  $deadline = (Get-Date).AddSeconds(3)
  do {
    $hr = [Iperon.Tray]::Shell_NotifyIconGetRect([ref]$id, [ref]$r)
    if ($hr -eq 0) { break }
    Start-Sleep -Milliseconds 200
  } while ((Get-Date) -lt $deadline)
  if ($hr -ne 0) { Say ("icon not found: hr=0x{0:X8}, overflow open {1}" -f $hr, (OverflowVisible)); return $null }
  $where = "taskbar"
  if ($info.chevron -ne [IntPtr]::Zero -and $r.Bottom -le ($info.chevronTop + 4)) { $where = "overflow" }
  Say ("icon rect {0},{1} {2}x{3} ({4})" -f $r.Left, $r.Top, ($r.Right - $r.Left), ($r.Bottom - $r.Top), $where)
  return $r
}

# Процессы, запущенные сценарием: закрываются в finally — ошибка сценария не
# оставляет их на экране ноутбука.
$script:started = New-Object System.Collections.Generic.List[int]
$script:menuPid = 0
function Start-Iperon([string] $arguments) {
  $start = @{ FilePath = $Exe; WorkingDirectory = (Split-Path $Exe); PassThru = $true }
  if ($arguments) { $start.ArgumentList = $arguments }
  $p = Start-Process @start
  $script:started.Add($p.Id)
  return $p
}
function Stop-Started {
  foreach ($id in $script:started) { Get-Process -Id $id -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue }
  $script:started.Clear()
  Start-Sleep -Milliseconds 800
}

$script:failed = 0
function Check([bool] $ok, [string] $what) {
  if ($ok) { Say "ok: $what" } else { $script:failed++; Say "FAIL: $what" }
}

# Окно запущенного процесса по классу (спрятанное у процесса не видно через
# MainWindowHandle) и по PID — иначе нашлось бы окно чужого экземпляра.
function Find-Window($p) {
  $deadline = (Get-Date).AddSeconds(60)
  do {
    # $null PowerShell превратил бы в пустой заголовок; нужен настоящий null.
    $h = [Iperon.Tray]::FindWindow("IperonWindow", [NullString]::Value)
    if ($h -ne [IntPtr]::Zero) {
      $owner = [uint32]0
      [void][Iperon.Tray]::GetWindowThreadProcessId($h, [ref]$owner)
      if ($owner -eq $p.Id) { return $h }
    }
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
# Секунд без ввода в этом сеансе; -1 — узнать не удалось.
function Idle-Seconds {
  $i = New-Object Iperon.Tray+LASTINPUTINFO
  $i.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($i)
  if (-not [Iperon.Tray]::GetLastInputInfo([ref]$i)) { return -1 }
  $idle = [int64][Environment]::TickCount - [int64]$i.dwTime
  if ($idle -lt 0) { $idle += 4294967296 }
  # Вниз до целых секунд: округление давало 60 на 59,5 с без ввода.
  return [int][Math]::Floor($idle / 1000)
}
# Окно всплывающего меню (#32768 — класс любых меню системы) — только если оно
# принадлежит нашему процессу: Esc по чужому меню закрыла бы меню человека.
# $script:menuPid — PID процесса, чьё меню ждём.
function Menu-OfOurs {
  $h = [Iperon.Tray]::FindWindow("#32768", [NullString]::Value)
  if ($h -eq [IntPtr]::Zero) { return [IntPtr]::Zero }
  $owner = [uint32]0
  [void][Iperon.Tray]::GetWindowThreadProcessId($h, [ref]$owner)
  if ($owner -ne $script:menuPid) { return [IntPtr]::Zero }
  return $h
}
function ForegroundClass {
  $sb = New-Object System.Text.StringBuilder 64
  [void][Iperon.Tray]::GetClassName([Iperon.Tray]::GetForegroundWindow(), $sb, 64)
  return $sb.ToString()
}

# Открыть переполнение, найти значок и кликнуть по нему (левой или правой);
# false — значка нет.
function Click-Icon([IntPtr] $window, [bool] $right) {
  $info = TrayInfo
  [void](Set-Overflow $true)
  $r = IconRect $window $info
  if ($null -eq $r) { [void](Set-Overflow $false); return $false }
  Click ([int](($r.Left + $r.Right) / 2)) ([int](($r.Top + $r.Bottom) / 2)) $right
  return $true
}

# --- подготовка -------------------------------------------------------------
# Только сборки из C:\iperon\builds: ноутбук общий, приложение, запущенное не из
# них, не трогаем (тогда вторая копия только покажет его окно — сценарий честно
# провалится).
Get-Process Iperon -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "C:\iperon\builds\*" } | Stop-Process -Force
Start-Sleep -Milliseconds 500
$base = TrayInfo
$sw = [Diagnostics.Stopwatch]::StartNew()
$log = "$env:APPDATA\net.iperon\Iperon\logs\iperon.log"
$logOffset = 0
if (Test-Path $log) { $logOffset = (Get-Item $log).Length }

try {
  $idle = Idle-Seconds
  Say "idle before: $idle s"
  if ($idle -ge 0 -and $idle -lt $MinIdleSeconds) { Say "laptop in use (input $idle s ago) — not touching mouse and keyboard; done in 0 s, failed 0"; exit 2 }
  Say ("tray before start: visible toolbar {0} buttons, hidden toolbar {1} buttons" -f $base.visible, $base.overflow)

  # --- 1. обычный запуск ------------------------------------------------------
  $p1 = Start-Iperon ""
  $script:menuPid = $p1.Id
  $h1 = Find-Window $p1
  if ($h1 -eq [IntPtr]::Zero) { Say ("FAIL: no window after {0:N1} s" -f $sw.Elapsed.TotalSeconds); exit 1 }
  $visible = Wait-Visible $h1
  Start-Sleep -Milliseconds 2000
  [void](Set-Overflow $true)
  $info = TrayInfo
  $r1 = IconRect $h1 $info
  Say ("1 start: {0:N1} s, visible {1}; toolbar buttons before start visible {2} / hidden {3}, now {4} / {5}; processes {6}" -f $sw.Elapsed.TotalSeconds, $visible, $base.visible, $base.overflow, $info.visible, $info.overflow, (Procs))
  Shot "1-overflow"
  if ($null -eq $r1) { [void](Set-Overflow $false); Stop-Process -Id $p1.Id -Force; Say "FAIL: no tray icon"; exit 1 }

  # --- 2. крестик, затем клик по значку ---------------------------------------
  [void](Set-Overflow $false)
  [void][Iperon.Tray]::PostMessage($h1, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)  # WM_CLOSE
  Start-Sleep -Milliseconds 1500
  Say ("2 close: visible {0}, processes {1}" -f [Iperon.Tray]::IsWindowVisible($h1), (Procs))
  [void](Set-Overflow $true)
  $info = TrayInfo
  $r2 = IconRect $h1 $info
  Shot "2-hidden-overflow"
  if ($null -eq $r2) { [void](Set-Overflow $false) } else {
    Click ([int](($r2.Left + $r2.Right) / 2)) ([int](($r2.Top + $r2.Bottom) / 2)) $false
    Start-Sleep -Milliseconds 1500
    $ours = [Iperon.Tray]::GetForegroundWindow() -eq $h1
    Say ("2 tray click: visible {0}, foreground is ours {1}" -f [Iperon.Tray]::IsWindowVisible($h1), $ours)
    Check ([Iperon.Tray]::IsWindowVisible($h1) -and $ours) "tray click shows the window and brings it to front"
  }

  # --- 3. меню ----------------------------------------------------------------
  [void](Click-Icon $h1 $true)
  Start-Sleep -Milliseconds 1500
  $menu = (Menu-OfOurs) -ne [IntPtr]::Zero
  Say ("3 menu open: menu window {0}, foreground class '{1}'" -f $menu, (ForegroundClass))
  Shot "3-menu"
  Check $menu "right click opens the menu"
  # Esc — только пока меню на месте: иначе клавиша ушла бы в чужое окно.
  if ((Menu-OfOurs) -ne [IntPtr]::Zero) { Press 0x1B; Start-Sleep -Milliseconds 800 }
  [void](Set-Overflow $false)
  Say ("3 after Esc: menu window {0}, processes {1}" -f ((Menu-OfOurs) -ne [IntPtr]::Zero), (Procs))

  # --- 4. «Завершить» из меню --------------------------------------------------
  [void](Click-Icon $h1 $true)
  Start-Sleep -Milliseconds 1500
  $menu = (Menu-OfOurs) -ne [IntPtr]::Zero
  if ($menu -and [Iperon.Tray]::GetForegroundWindow() -eq $h1) {
    Start-Sleep -Milliseconds 300
    # Каждая клавиша — только пока меню на месте и активно наше окно (Вниз, Вниз, Enter).
    foreach ($key in @(0x28, 0x28, 0x0D)) {
      if (((Menu-OfOurs) -eq [IntPtr]::Zero) -or ([Iperon.Tray]::GetForegroundWindow() -ne $h1)) { Say ("4 menu gone before key 0x{0:X}" -f $key); break }
      Press $key
      Start-Sleep -Milliseconds 300
    }
    $exited = $p1.WaitForExit(20000)
    Start-Sleep -Milliseconds 500
    $code = "-"; if ($exited) { $code = $p1.ExitCode }
    Say ("4 quit from menu: exited {0} (code {1}), processes {2}" -f $exited, $code, (Procs))
    Check ($exited -and $code -eq 0) "Quit from the menu: process exits with code 0"
  } else {
    Say "4 quit from menu skipped: menu is not open or not ours"
    Check $false "right click opens our menu for the keyboard"
  }
  if ((Menu-OfOurs) -ne [IntPtr]::Zero) { Press 0x1B; Start-Sleep -Milliseconds 500 }
  [void](Set-Overflow $false)
  Get-Process -Id $p1.Id -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Milliseconds 800

  # --- 5. автозапуск скрытым --------------------------------------------------
  $p5 = Start-Iperon "--autostart"
  $h5 = Find-Window $p5
  if ($h5 -eq [IntPtr]::Zero) { Say "FAIL: no window object on autostart"; exit 1 }
  Start-Sleep -Seconds 6
  $p5.Refresh()
  [void](Set-Overflow $true)
  $info = TrayInfo
  $r5 = IconRect $h5 $info
  $p5.Refresh()
  Say ("5 autostart after 6 s: visible {0}; toolbar buttons visible {1}, hidden {2} (before the first start {3}/{4}), processes {5}, cpu {6:N1} s" -f [Iperon.Tray]::IsWindowVisible($h5), $info.visible, $info.overflow, $base.visible, $base.overflow, (Procs), $p5.TotalProcessorTime.TotalSeconds)
  Check ((-not [Iperon.Tray]::IsWindowVisible($h5)) -and (-not $p5.HasExited) -and ($null -ne $r5)) "autostart: window hidden, process alive, tray icon present"
  Shot "5-autostart-hidden"
  if ($null -ne $r5) { Click ([int](($r5.Left + $r5.Right) / 2)) ([int](($r5.Top + $r5.Bottom) / 2)) $false } else { [void](Set-Overflow $false) }
  Start-Sleep -Milliseconds 2000
  $ours = [Iperon.Tray]::GetForegroundWindow() -eq $h5
  Say ("5 tray click: visible {0}, foreground is ours {1}, processes {2}" -f [Iperon.Tray]::IsWindowVisible($h5), $ours, (Procs))
  Shot "5-autostart-shown"
  Check ([Iperon.Tray]::IsWindowVisible($h5) -and $ours) "autostart: tray click shows the window"
  [void](Set-Overflow $false)
  Get-Process -Id $p5.Id -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Milliseconds 800
  Say ("5 app closed: processes {0}" -f (Procs))

  # --- 6. журнал --------------------------------------------------------------
  # Только то, что дописано с начала прогона (смещение файла до старта), а не
  # весь журнал с границей «по минуте».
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
    $errors = @($run | Select-String -Pattern "MissingPlugin|desktop: |Unhandled Exception|\[exception\]|\[error\]")
    Say ("6 log: {0} lines of this run, channel/desktop errors: {1}" -f $run.Count, $errors.Count)
    $errors | Select-Object -First 8 | ForEach-Object { Say ("6   " + $_.Line.Trim()) }
    Check ($errors.Count -eq 0) "no channel/desktop errors in the log of this run"
  } else { Say "6 log: nothing new at $log" }
  Say ("done in {0:N0} s, failed {1}" -f $sw.Elapsed.TotalSeconds, $script:failed)
} finally {
  # Меню, оставшееся открытым, закрываем только если оно всё ещё наше.
  if (((Menu-OfOurs) -ne [IntPtr]::Zero) -and ([Iperon.Tray]::GetForegroundWindow() -eq $h1)) { Press 0x1B }
  [void](Set-Overflow $false)
  Stop-Started
}
if ($script:failed) { exit 1 }
