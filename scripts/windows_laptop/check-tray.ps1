# Проверка значка в трее и автозапуска (docs/plans/39-windows-client.md, шаг 12) —
# по SSH через run-in-session.ps1 (интерактивный сеанс, скриншоты — Desktop
# Duplication, как launch.ps1). Сценарий:
#
#   1. обычный запуск — окно появилось, значок в трее есть (Shell_NotifyIconGetRect
#      по GUID), снимок угла панели задач
#   2. крестик — окно спрятано, значок остался; клик по значку (сообщение значка
#      с WM_LBUTTONUP) — окно показано и активно
#   3. правый клик — меню («Открыть Iperon» / «Завершить Iperon»), снимок; меню
#      закрывается клавишей Esc
#   4. «Завершить» — меню открывается снова, выбор клавишами (Вниз, Вниз, Enter),
#      только если меню действительно на переднем плане; процесс вышел с кодом 0
#   5. автозапуск: запуск с --autostart — окно не показывается, процесс жив,
#      значок есть; клик по значку показывает окно
#   6. журнал приложения — без ошибок канала desktop
#
# Клавиши отправляются только когда foreground — меню (класс #32768): иначе они
# ушли бы в чужое окно. После прогона приложение закрыто.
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
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int cmd);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder name, int max);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern uint RegisterWindowMessage(string name);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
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

# GUID значка (tray_icon.cpp).
$iconGuid = [Guid]"9F4F2C3E-6B1A-4E2D-8C7B-3A5D1E0F2B64"
function TrayRect([IntPtr] $window) {
  $id = New-Object Iperon.Tray+NOTIFYICONIDENTIFIER
  $id.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($id)
  $id.hWnd = $window
  $id.uID = 1
  $id.guidItem = $iconGuid
  $r = New-Object Iperon.Tray+RECT
  $hr = [Iperon.Tray]::Shell_NotifyIconGetRect([ref]$id, [ref]$r)
  if ($hr -ne 0) { return "hr=0x{0:X8}" -f $hr }
  return "{0},{1} {2}x{3}" -f $r.Left, $r.Top, ($r.Right - $r.Left), ($r.Bottom - $r.Top)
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
    $h = [Iperon.Tray]::FindWindow("IperonWindow", $null)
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

# Сообщение значка: [lParam] — WM_LBUTTONUP (клик) или WM_CONTEXTMENU (правый клик).
function TrayClick([IntPtr] $window, [int] $lParam) {
  [void][Iperon.Tray]::PostMessage($window, $script:trayMessage, [IntPtr]::Zero, [IntPtr]$lParam)
}

function ForegroundClass {
  $sb = New-Object System.Text.StringBuilder 64
  [void][Iperon.Tray]::GetClassName([Iperon.Tray]::GetForegroundWindow(), $sb, 64)
  return $sb.ToString()
}

function Press([byte] $key) {
  [Iperon.Tray]::keybd_event($key, 0, 0, [UIntPtr]::Zero)
  [Iperon.Tray]::keybd_event($key, 0, 2, [UIntPtr]::Zero)  # KEYEVENTF_KEYUP
}

# --- подготовка -------------------------------------------------------------
Get-Process Iperon -ErrorAction SilentlyContinue | Stop-Process -Force
$script:trayMessage = [Iperon.Tray]::RegisterWindowMessage("Iperon.TrayIcon")
# Курсор — на рабочий стол: меню откроется там, а не поверх панели задач.
[void][Iperon.Tray]::SetCursorPos(960, 500)
$sw = [Diagnostics.Stopwatch]::StartNew()

# --- 1. обычный запуск ------------------------------------------------------
$p1 = Start-Iperon ""
$h1 = Find-Window
if ($h1 -eq [IntPtr]::Zero) { Say "FAIL: no window after {0:N1} s" -f $sw.Elapsed.TotalSeconds; exit 1 }
$visible = Wait-Visible $h1
Start-Sleep -Milliseconds 1500
Say ("1 start: {0:N1} s, visible {1}, tray {2}, processes {3}" -f $sw.Elapsed.TotalSeconds, $visible, (TrayRect $h1), (Procs))
Say ("1 promoted (NotifyIconSettings IsPromoted): " + (Get-ItemProperty ("HKCU:\Control Panel\NotifyIconSettings\{" + $iconGuid.ToString().ToUpper() + "}") -ErrorAction SilentlyContinue).IsPromoted)
Shot "1-start"

# --- 2. крестик, затем клик по значку ---------------------------------------
[void][Iperon.Tray]::PostMessage($h1, 0x10, [IntPtr]::Zero, [IntPtr]::Zero)  # WM_CLOSE
Start-Sleep -Milliseconds 1500
Say ("2 close: visible {0}, tray {1}, processes {2}" -f [Iperon.Tray]::IsWindowVisible($h1), (TrayRect $h1), (Procs))
TrayClick $h1 0x0202  # WM_LBUTTONUP
Start-Sleep -Milliseconds 1500
Say ("2 tray click: visible {0}, foreground is ours {1}" -f [Iperon.Tray]::IsWindowVisible($h1), ([Iperon.Tray]::GetForegroundWindow() -eq $h1))

# --- 3. меню ----------------------------------------------------------------
TrayClick $h1 0x007B  # WM_CONTEXTMENU
Start-Sleep -Milliseconds 1200
$fg = ForegroundClass
Say ("3 menu open: foreground class '{0}'" -f $fg)
Shot "3-menu"
if ($fg -eq "#32768") { Press 0x1B; Start-Sleep -Milliseconds 600 }  # VK_ESCAPE
Say ("3 after Esc: foreground class '{0}', processes {1}" -f (ForegroundClass), (Procs))

# --- 4. «Завершить» из меню --------------------------------------------------
TrayClick $h1 0x007B
Start-Sleep -Milliseconds 1200
$fg = ForegroundClass
if ($fg -eq "#32768") {
  Start-Sleep -Milliseconds 300
  Press 0x28; Start-Sleep -Milliseconds 300; Press 0x28; Start-Sleep -Milliseconds 300; Press 0x0D  # Down, Down, Enter
  $exited = $p1.WaitForExit(20000)
  Start-Sleep -Milliseconds 500
  Say ("4 quit from menu: exited {0} (code {1}), processes {2}" -f $exited, $(if ($exited) { $p1.ExitCode } else { "-" }), (Procs))
} else {
  Say "4 quit from menu skipped: menu is not foreground"
}
if (-not $p1.HasExited) { Stop-Process -Id $p1.Id -Force }
Start-Sleep -Milliseconds 800

# --- 5. автозапуск скрытым --------------------------------------------------
$p5 = Start-Iperon "--autostart"
$h5 = Find-Window
if ($h5 -eq [IntPtr]::Zero) { Say "FAIL: no window object on autostart"; exit 1 }
Start-Sleep -Seconds 6
$p5.Refresh()
Say ("5 autostart after 6 s: visible {0}, tray {1}, processes {2}, cpu {3:N1} s" -f [Iperon.Tray]::IsWindowVisible($h5), (TrayRect $h5), (Procs), $p5.TotalProcessorTime.TotalSeconds)
Shot "5-autostart-hidden"
TrayClick $h5 0x0202
Start-Sleep -Milliseconds 2000
Say ("5 tray click: visible {0}, foreground is ours {1}" -f [Iperon.Tray]::IsWindowVisible($h5), ([Iperon.Tray]::GetForegroundWindow() -eq $h5))
Shot "5-autostart-shown"
Stop-Process -Id $p5.Id -Force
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
