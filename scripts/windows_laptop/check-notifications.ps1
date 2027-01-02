# Проверка уведомлений (docs/plans/39-windows-client.md, шаг 13) в интерактивном
# сеансе ноутбука: тот же toast_notifier.cpp, что в раннере, — харнесс
# scripts/windows_laptop/harness (сборка build.sh на станции, на ноутбуке
# C:\iperon\tools\harness\toast-harness.exe). Клиент на ноутбуке не залогинен,
# уведомления в нём не вызвать, поэтому сценарий говорит с харнессом: команды —
# по строке в <каталог>\cmd.txt, ответы и события — в status.txt. События
# харнесс получает от настоящих кликов мышью по плашке тоста; поле «Ответить»
# заполняется клавиатурой, только когда оно в фокусе и плашка на первом плане
# (иначе клавиши уйдут в чужое окно), иначе — через ValuePattern.
#
# Сценарий двигает настоящую мышь и печатает: перед запуском ноутбук должен
# быть свободен (ввода не было 60 с), иначе он выходит с кодом 2.
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -Script C:\iperon\tools\check-notifications.ps1 `
#     -LaunchArgs "-StatusFile C:\iperon\out\toast\status-scenario.txt" -TimeoutSeconds 300
#
# Шаги (каждый — на свежем хосте тостов и новом харнессе: плашка одного тоста
# живёт до перезапуска хоста): AUMID и разрешение; плашка тоста и Центр
# уведомлений (history); тап («Открыть»); «Ответить» с текстом; экранирование
# разметки; удаление по id и очистка; уведомление в Центре уведомлений. Снимки — <каталог статусного файла>\<шаг>.png (Desktop
# Duplication, иначе GDI), статус — «failed N, done in … s».
param(
  [Parameter(Mandatory = $true)] [string] $StatusFile,
  [string] $Dir = "C:\iperon\out\toast",
  [string] $Harness = "C:\iperon\tools\harness\toast-harness.exe",
  [string] $Ffmpeg = "C:\iperon\tools\ffmpeg\bin\ffmpeg.exe",
  # Свой AUMID на запуск: у известного системе AUMID с ярлыком (как у
  # установленного приложения) показ плашек на тестовом ноутбуке после
  # многочисленных проб нестабилен; на чистом AUMID всё повторяемо. Только
  # пробный — net.iperon.toastprobe.*: сценарий снимает регистрацию AUMID и
  # чистит его уведомления, и маска («*») или пустое имя задели бы чужие.
  [string] $AppId = ("net.iperon.toastprobe." + (Get-Date -Format "yyyyMMddHHmmss")),
  # Ярлык «Пуска» с AUMID (как у установщика) на время сценария.
  [switch] $WithShortcut,
  [int] $MinIdleSeconds = 60
)
$ErrorActionPreference = "Stop"
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes, System.Windows.Forms
Add-Type -Namespace Iperon -Name Toast -MemberDefinition @"
public struct LASTINPUTINFO { public uint cbSize; public uint dwTime; }
public struct POINT { public int X; public int Y; }
public struct RECT { public int Left; public int Top; public int Right; public int Bottom; }
[DllImport("user32.dll")] public static extern bool GetLastInputInfo(ref LASTINPUTINFO info);
[DllImport("user32.dll")] public static extern IntPtr WindowFromPoint(POINT p);
[DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr hWnd, uint flags);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT rect);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hWnd, System.Text.StringBuilder name, int max);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string cls, string title);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr parent, IntPtr after, string cls, string title);
[DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
[DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern void mouse_event(uint flags, int dx, int dy, uint data, UIntPtr extra);
[DllImport("user32.dll")] public static extern void keybd_event(byte key, byte scan, uint flags, UIntPtr extra);
"@
# Ярлык меню «Пуск» с AUMID (System.AppUserModel_ID) — так установщик регистрирует
# приложение; с -WithShortcut такой же кладётся на харнесс. В mingw-сборке
# харнесса CoCreateInstance in-proc классов не работает, поэтому ярлык делает
# сценарий.
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;
[StructLayout(LayoutKind.Sequential, Pack = 4)]
public struct PropertyKey { public Guid fmtid; public uint pid; }
[StructLayout(LayoutKind.Explicit, Size = 16)]
public struct PropVariant { [FieldOffset(0)] public ushort vt; [FieldOffset(8)] public IntPtr pwszVal; }
[ComImport, Guid("00021401-0000-0000-C000-000000000046")] public class CShellLink { }
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
public interface IShellLinkW {
  void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder pszFile, int cchMaxPath, IntPtr pfd, uint fFlags);
  void GetIDList(out IntPtr ppidl);
  void SetIDList(IntPtr pidl);
  void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder pszName, int cchMaxName);
  void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string pszName);
  void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder pszDir, int cchMaxPath);
  void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string pszDir);
  void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder pszArgs, int cchMaxPath);
  void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string pszArgs);
  void GetHotkey(out short pwHotkey);
  void SetHotkey(short wHotkey);
  void GetShowCommand(out int piShowCmd);
  void SetShowCommand(int iShowCmd);
  void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder pszIconPath, int cchIconPath, out int piIcon);
  void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string pszIconPath, int iIcon);
  void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string pszPathRel, uint dwReserved);
  void Resolve(IntPtr hwnd, uint fFlags);
  void SetPath([MarshalAs(UnmanagedType.LPWStr)] string pszFile);
}
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("0000010b-0000-0000-C000-000000000046")]
public interface IPersistFile {
  void GetClassID(out Guid pClassID);
  [PreserveSig] int IsDirty();
  void Load([MarshalAs(UnmanagedType.LPWStr)] string pszFileName, uint dwMode);
  void Save([MarshalAs(UnmanagedType.LPWStr)] string pszFileName, [MarshalAs(UnmanagedType.Bool)] bool fRemember);
  void SaveCompleted([MarshalAs(UnmanagedType.LPWStr)] string pszFileName);
  void GetCurFile([MarshalAs(UnmanagedType.LPWStr)] out string ppszFileName);
}
[ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99")]
public interface IPropertyStore {
  void GetCount(out uint cProps);
  void GetAt(uint iProp, out PropertyKey pkey);
  void GetValue(ref PropertyKey key, out PropVariant pv);
  void SetValue(ref PropertyKey key, ref PropVariant pv);
  void Commit();
}
public static class IperonShortcut {
  public static string Create(string path, string target, string appId) {
    IShellLinkW link = (IShellLinkW)new CShellLink();
    link.SetPath(target);
    IPersistFile file = (IPersistFile)link;
    file.Save(path, true);
    IPropertyStore store = (IPropertyStore)link;
    PropertyKey key = new PropertyKey();
    key.fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E2D8DF303F0E");
    key.pid = 5;
    PropVariant value = new PropVariant();
    value.vt = 31;
    value.pwszVal = Marshal.StringToCoTaskMemUni(appId);
    try {
      store.SetValue(ref key, ref value);
      store.Commit();
    } finally { Marshal.FreeCoTaskMem(value.pwszVal); }
    file.Save(path, true);
    return path;
  }
}
"@
$out = Split-Path $StatusFile -Parent
New-Item -ItemType Directory -Path $out -Force | Out-Null
New-Item -ItemType Directory -Path $Dir -Force | Out-Null
$script:shortcut = Join-Path ([Environment]::GetFolderPath("Programs")) "Iperon Test.lnk"
$script:launched = Join-Path $env:TEMP "toast-harness-args.txt"
$script:lines = New-Object System.Collections.Generic.List[string]
function Say([string] $s) {
  $script:lines.Add($s)
  for ($i = 0; $i -lt 10; $i++) {
    try { $script:lines | Set-Content -Path $StatusFile -Encoding UTF8; return } catch { Start-Sleep -Milliseconds 200 }
  }
}
trap {
  try {
    Say ("STOPPED: " + $_.Exception.Message)
    Remove-Item $script:shortcut -Force -ErrorAction SilentlyContinue
    Say ("shortcut removed: " + (-not (Test-Path $script:shortcut)))
    Leftover-Harness | Stop-Process -Force
  } catch {}
  exit 1
}
$script:failed = 0
function Check([bool] $ok, [string] $what) {
  if ($ok) { Say "ok: $what" } else { $script:failed++; Say "FAILED: $what" }
}

function Shot([string] $name) {
  if (-not (Test-Path $Ffmpeg)) { Say "screenshot $name skipped: ffmpeg not found"; return }
  $file = Join-Path $out "$name.png"
  $ErrorActionPreference = "Continue"
  $t = & $Ffmpeg -hide_banner -loglevel error -y -f lavfi -i "ddagrab=output_idx=0:framerate=2" -frames:v 1 -update 1 -vf "hwdownload,format=bgra" $file 2>&1
  $how = "ddagrab"
  if ($LASTEXITCODE -ne 0) {
    # Desktop Duplication занята (например, окном удалённого доступа) — GDI.
    $t = & $Ffmpeg -hide_banner -loglevel error -y -f gdigrab -framerate 2 -i desktop -frames:v 1 -update 1 $file 2>&1
    $how = "gdigrab"
  }
  $ErrorActionPreference = "Stop"
  if ($LASTEXITCODE -ne 0) { Say ("screenshot $name failed: " + ($t -join " ")) } else { Say "screenshot $name ($how)" }
}
# Секунд без ввода в интерактивном сеансе.
function Idle-Seconds {
  $i = New-Object Iperon.Toast+LASTINPUTINFO
  $i.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($i)
  if (-not [Iperon.Toast]::GetLastInputInfo([ref]$i)) { return -1 }
  $idle = [int64][Environment]::TickCount - [int64]$i.dwTime
  if ($idle -lt 0) { $idle += 4294967296 }
  # Вниз до целых секунд: округление давало 60 на 59,5 с без ввода.
  return [int][Math]::Floor($idle / 1000)
}
# Курсор подальше от плашки: под наведённым курсором тост не уходит сам.
function Park-Mouse { [void][Iperon.Toast]::SetCursorPos(960, 540); Start-Sleep -Milliseconds 300 }
function Cursor-Pos {
  $p = New-Object Iperon.Toast+POINT
  [void][Iperon.Toast]::GetCursorPos([ref]$p)
  return ("" + $p.X + "," + $p.Y)
}
function Click([int] $x, [int] $y, [int] $hold = 30) {
  [void][Iperon.Toast]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 150
  [Iperon.Toast]::mouse_event(0x0002, 0, 0, 0, [UIntPtr]::Zero)
  Start-Sleep -Milliseconds $hold
  [Iperon.Toast]::mouse_event(0x0004, 0, 0, 0, [UIntPtr]::Zero)
}
function Click-El($el, [int] $hold = 30) {
  if ($null -eq $el) { return $false }
  $r = $el.Current.BoundingRectangle
  if ([double]::IsNaN($r.X) -or $r.Width -le 0 -or $r.Height -le 0) { return $false }
  Click ([int]($r.X + $r.Width / 2)) ([int]($r.Y + $r.Height / 2)) $hold
  return $true
}
function Press([byte] $key) {
  [Iperon.Toast]::keybd_event($key, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 60
  [Iperon.Toast]::keybd_event($key, 0, 2, [UIntPtr]::Zero)
}
function Class-Of([IntPtr] $w) {
  if ($w -eq [IntPtr]::Zero) { return "<none>" }
  $c = New-Object System.Text.StringBuilder 256
  [void][Iperon.Toast]::GetClassName($w, $c, 256)
  return $c.ToString()
}
function Root-At([int] $x, [int] $y) {
  $p = New-Object Iperon.Toast+POINT; $p.X = $x; $p.Y = $y
  return [Iperon.Toast]::GetAncestor([Iperon.Toast]::WindowFromPoint($p), 2)
}
$script:desc = [System.Windows.Automation.TreeScope]::Descendants
function Part($parent, [string] $id) {
  if ($null -eq $parent) { return $null }
  $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty, $id)
  return $parent.FindFirst($script:desc, $cond)
}
function Text-Of($el, [string] $id) {
  $part = Part $el $id
  if ($null -eq $part) { return "<no $id>" }
  return $part.Current.Name
}
# Тост в корневом окне [w]: CoreWindow хоста оболочки, в нём NormalToastView
# (хост тостов EnumWindows не отдаёт, WindowFromPoint — да).
function Toast-In([IntPtr] $w) {
  if ((Class-Of $w) -ne "Windows.UI.Core.CoreWindow") { return $null }
  $el = [System.Windows.Automation.AutomationElement]::FromHandle($w)
  return Part $el "NormalToastView"
}
function Banner { return Toast-In (Root-At 1600 960) }
# Плашки на экране: по одной в окне CoreWindow хоста, столбиком над часами.
# Плашка тоста, чей харнесс уже вышел, остаётся висеть («зомби») и может
# стоять под новой — ищем тост по тексту, а не «первый попавшийся».
function Toasts-OnScreen {
  $seen = @{}
  $cond = New-Object System.Windows.Automation.PropertyCondition([System.Windows.Automation.AutomationElement]::AutomationIdProperty, "NormalToastView")
  $list = New-Object System.Collections.Generic.List[object]
  for ($y = 600; $y -le 1000; $y += 40) {
    $w = Root-At 1700 $y
    if (($seen.ContainsKey($w)) -or ((Class-Of $w) -ne "Windows.UI.Core.CoreWindow")) { continue }
    $seen[$w] = $true
    $el = [System.Windows.Automation.AutomationElement]::FromHandle($w)
    foreach ($t in $el.FindAll($script:desc, $cond)) { $list.Add($t) }
  }
  return $list
}
function Toasts-Texts { return ((Toasts-OnScreen | ForEach-Object { "'" + (Text-Of $_ "MessageText") + "'" }) -join " | ") }
# Плашка въезжает справа: прямоугольник, прочитанный на ходу, сдвинут — ждём,
# пока он перестанет меняться (300 мс подряд).
function Wait-Settled($el, [int] $seconds = 4) {
  $deadline = (Get-Date).AddSeconds($seconds)
  $last = ""
  $stable = 0
  while ((Get-Date) -lt $deadline) {
    $r = $el.Current.BoundingRectangle
    $now = "" + $r.X + "," + $r.Y + "," + $r.Width + "," + $r.Height
    if ($now -eq $last) { $stable++; if ($stable -ge 3) { return $true } } else { $stable = 0; $last = $now }
    Start-Sleep -Milliseconds 100
  }
  return $false
}
# Плашка с текстом сообщения like [like] — до [seconds] секунд.
function Toast-With([string] $like, [int] $seconds) {
  $deadline = (Get-Date).AddSeconds($seconds)
  while ((Get-Date) -lt $deadline) {
    foreach ($t in (Toasts-OnScreen)) {
      if ((Text-Of $t "MessageText") -like $like) { return $t }
    }
    Start-Sleep -Milliseconds 150
  }
  return $null
}
# Ожидание, что плашка уйдёт сама; курсор всё время вне её — иначе она висит.
function Wait-Banner-Gone([int] $seconds) {
  $deadline = (Get-Date).AddSeconds($seconds)
  while ((Get-Date) -lt $deadline) {
    $t = Banner
    if ($null -eq $t) { return $true }
    Park-Mouse
    Start-Sleep -Milliseconds 250
  }
  return ($null -eq (Banner))
}
# Остатки прошлых запусков на экране: плашка тоста или прилипшая подсказка
# хоста тостов (она перекрывает кнопку Центра уведомлений). Хост тостов
# перезапускается — система поднимает его сама.
function Stale-Ui {
  if ($null -ne (Banner)) { return $true }
  return ((Class-Of (Root-At 1770 1075)) -eq "Xaml_WindowedPopupClass")
}
function Clear-Stale-Ui {
  # Харнесс прошлого запуска держит свою плашку; его останки — убрать первым.
  $left = @(Leftover-Harness)
  if ($left.Count) { $left | Stop-Process -Force; Start-Sleep -Seconds 2 }
  if (-not (Stale-Ui)) { return "clean" }
  Get-Process ShellExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Seconds 6
  return ("toast host restarted, stale left: " + (Stale-Ui))
}
function Center-Open { return ((Class-Of (Root-At 1700 300)) -eq "Windows.UI.Core.CoreWindow") }
function Center-Window { return (Root-At 1700 300) }
# Кнопка «Центр уведомлений» в трее: дочернее окно TrayNotifyWnd класса TrayButton
# (самое правое — текст кнопки зависит от языка и числа уведомлений).
function Center-Button {
  $notify = [Iperon.Toast]::FindWindowEx([Iperon.Toast]::FindWindow("Shell_TrayWnd", [NullString]::Value), [IntPtr]::Zero, "TrayNotifyWnd", [NullString]::Value)
  $child = [IntPtr]::Zero; $button = [IntPtr]::Zero; $rightmost = -1
  while ($true) {
    $child = [Iperon.Toast]::FindWindowEx($notify, $child, [NullString]::Value, [NullString]::Value)
    if ($child -eq [IntPtr]::Zero) { break }
    if ((Class-Of $child) -eq "TrayButton") {
      $r = New-Object Iperon.Toast+RECT
      [void][Iperon.Toast]::GetWindowRect($child, [ref]$r)
      if ($r.Left -gt $rightmost) { $rightmost = $r.Left; $button = $child }
    }
  }
  return $button
}
function Open-Center {
  if (Center-Open) { return $true }
  $r = New-Object Iperon.Toast+RECT
  $b = Center-Button
  if ($b -eq [IntPtr]::Zero) { return $false }
  [void][Iperon.Toast]::GetWindowRect($b, [ref]$r)
  Click ([int](($r.Left + $r.Right) / 2)) ([int](($r.Top + $r.Bottom) / 2))
  $deadline = (Get-Date).AddSeconds(5)
  while ((Get-Date) -lt $deadline -and -not (Center-Open)) { Start-Sleep -Milliseconds 150 }
  return (Center-Open)
}
function Close-Center {
  if (-not (Center-Open)) { return $true }
  Press 0x1B
  $deadline = (Get-Date).AddSeconds(4)
  while ((Get-Date) -lt $deadline -and (Center-Open)) { Start-Sleep -Milliseconds 150 }
  return (-not (Center-Open))
}
# Элемент Центра уведомлений с именем-подстрокой [like] (тост лежит в ListItem).
function Center-Text([string] $like) {
  $w = Center-Window
  if ((Class-Of $w) -ne "Windows.UI.Core.CoreWindow") { return $null }
  $el = [System.Windows.Automation.AutomationElement]::FromHandle($w)
  foreach ($e in $el.FindAll($script:desc, [System.Windows.Automation.Condition]::TrueCondition)) {
    if ($e.Current.Name -like $like) { return $e }
  }
  return $null
}
function Harness-Procs { return @((Get-Process toast-harness -ErrorAction SilentlyContinue | ForEach-Object { $_.Id }) -join ",") }
# Харнессы под C:\iperon — наши (прошлого запуска, зависший); запущенный не оттуда — чужой, его не трогаем.
function Leftover-Harness { Get-Process toast-harness -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "C:\iperon\*" } }
function Launched-Args {
  if (Test-Path $script:launched) { return ((Get-Content $script:launched -Encoding UTF8) -join " | ") } else { return "<none>" }
}

# ---- Харнесс ----
$script:cmd = "$Dir\cmd.txt"; $script:st = "$Dir\status.txt"
Remove-Item $script:cmd, $script:st, $script:launched -ErrorAction SilentlyContinue
$script:number = 0
function Cmd([string] $c) {
  $script:number++
  $k = $script:number
  # Не Add-Content: тот требует, чтобы файл никто не читал, и отказывает, пока
  # харнесс опрашивает cmd.txt (около 1 % команд). Дописывание с повторами.
  $line = "$k $c`n"
  $utf8 = New-Object Text.UTF8Encoding($false)
  for ($i = 0; $i -lt 40; $i++) {
    try { [IO.File]::AppendAllText($script:cmd, $line, $utf8); $i = 1000 } catch { if ($i -eq 39) { throw }; Start-Sleep -Milliseconds 50 }
  }
  $deadline = (Get-Date).AddSeconds(15)
  while ((Get-Date) -lt $deadline) {
    $l = @(Get-Content $script:st -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_.StartsWith("$k ") })
    if ($l.Count) { return $l[-1].Substring("$k ".Length) }
    Start-Sleep -Milliseconds 100
  }
  return "timeout"
}
function Events { return @(Get-Content $script:st -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_.StartsWith("event ") }) }
function Show([string] $id, [string] $text, [string] $options) {
  $r = Cmd "show $id Iperon $text $options"
  Start-Sleep -Milliseconds 600
  return $r
}
function Wait-Events([int] $count, [int] $seconds) {
  $sw = [Diagnostics.Stopwatch]::StartNew()
  while ($sw.Elapsed.TotalSeconds -lt $seconds -and (Events).Count -le $count) { Start-Sleep -Milliseconds 100 }
  return ([int]$sw.Elapsed.TotalMilliseconds)
}

$clock = [Diagnostics.Stopwatch]::StartNew()
$script:server = $null
function Stop-Server {
  if ($null -eq $script:server) { return }
  $p = $script:server
  $script:server = $null
  try { Say (Cmd "quit") } catch {}
  [void]$p.WaitForExit(8000)
  # Свой процесс — по PID, а не по имени: чужой toast-harness (не под C:\iperon) не трогаем.
  if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force; Say "harness killed" }
}
function Start-Server {
  # Файлы протокола — до запуска: иначе ожидание ready видит файл прошлой копии.
  Remove-Item $script:cmd, $script:st -ErrorAction SilentlyContinue
  $script:server = Start-Process $Harness -ArgumentList "serve", $Dir, $AppId -WindowStyle Hidden -PassThru
  $script:number = 0
  $deadline = (Get-Date).AddSeconds(10)
  # «error …» — харнесс не подготовился (COM, файлы): ждать дальше нечего.
  while ((Get-Date) -lt $deadline -and -not ((Test-Path $script:st) -and @(Get-Content $script:st -Encoding UTF8 | Where-Object { $_.StartsWith("ready") -or $_.StartsWith("error ") }).Count)) { Start-Sleep -Milliseconds 100 }
  if ((Test-Path $script:st) -and @(Get-Content $script:st -Encoding UTF8 | Where-Object { $_.StartsWith("error ") }).Count) { Get-Content $script:st -Encoding UTF8 | ForEach-Object { Say ("harness: " + $_) } }
  Check ((Test-Path $script:st) -and (@(Get-Content $script:st -Encoding UTF8 | Where-Object { $_.StartsWith("ready") }).Count -eq 1)) "harness ready (pid $($script:server.Id))"
  [void](Cmd "clear")
}
# Одна проверка = чистое состояние: свежий хост тостов (плашка прежнего тоста
# висит, пока хост её не уберёт; после перезапуска хоста она исчезает) и новый
# харнесс, затем один тост и одно действие с ним.
function Case([string] $name, [string] $id, [string] $text, [string] $options, [scriptblock] $do) {
  Stop-Server
  Leftover-Harness | Stop-Process -Force
  Get-Process ShellExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force
  Start-Sleep -Seconds 6
  if (@(Toasts-OnScreen).Count) { Say ("toasts left after the host restart: " + (Toasts-Texts)) }
  Park-Mouse
  Start-Server
  Say ("$name show ${id}: " + (Show $id $text $options))
  & $do
}
function Tap-Banner([string] $id, [string] $like) {
  $t = Toast-With $like 8
  if ($null -eq $t) { Check $false "banner" ; return $null }
  $before = (Events).Count
  $ms = 0
  # Как пользователь: нет реакции — тап ещё раз (не более двух раз).
  [void](Wait-Settled $t)
  for ($attempt = 1; $attempt -le 2; $attempt++) {
    $clicked = Click-El (Part $t "TitleText")
    $ms = Wait-Events $before 4
    if ((Events).Count -gt $before) { break }
    Say ("tap attempt " + $attempt + ": clicked " + $clicked + ", cursor " + (Cursor-Pos) + ", no event in " + $ms + " ms; toasts on screen: " + (Toasts-Texts))
    Start-Sleep -Milliseconds 500
  }
  $ev = @(Events)
  Check ($ev.Count -eq 1 -and $ev[0] -like "event activated $id route=/chats/abc text=*") ("tap event (" + $attempt + " attempt(s), " + $ms + " ms): " + ($ev -join " | "))
  return $t
}
try {
  if (-not (Test-Path $Harness)) { Say "harness not found: $Harness"; exit 1 }
  # Рабочий AUMID — не для пробы: сценарий чистит уведомления приложения и
  # снимает его регистрацию.
  if ($AppId -notmatch '^net\.iperon\.toastprobe\.[A-Za-z0-9._-]{1,64}$') { Say "AppId '$AppId' is not a probe AUMID (net.iperon.toastprobe.*): the script clears the AUMID's notifications and removes its registration - the application's own or a wildcard is not for it"; exit 1 }
  $idle = Idle-Seconds
  Say "idle before: $idle s"
  if ($idle -ge 0 -and $idle -lt $MinIdleSeconds) { Say "laptop in use (input $idle s ago) — not touching mouse; failed 0, done in 0 s"; exit 2 }
  Remove-Item $script:shortcut -Force -ErrorAction SilentlyContinue
  Say ("stale UI: " + (Clear-Stale-Ui))

  # AUMID: запись в реестре для сборки без установщика и ярлык «Пуска».
  Start-Server
  Say ("register: " + (Cmd "register"))
  $reg = Get-ItemProperty "HKCU:\Software\Classes\AppUserModelId\$AppId" -ErrorAction SilentlyContinue
  Check ($reg.DisplayName -eq "Iperon") ("AUMID in the registry: DisplayName='" + $reg.DisplayName + "'")
  if ($WithShortcut) {
    [void][IperonShortcut]::Create($script:shortcut, $Harness, $AppId)
    Check (Test-Path $script:shortcut) "Start menu shortcut with the AUMID: $script:shortcut"
    Start-Sleep -Seconds 30
  }
  Say ("setting: " + (Cmd "setting") + " (granted: до первого тоста система ещё не знает AUMID и отвечает ошибкой — это считается разрешением)")
  Say ("clear: " + (Cmd "clear"))

  # 1. Плашка тоста.
  Case "1" "n1" "Pervoe_uvedomlenie" "" {
    $t = Toast-With "Pervoe*" 8
    Say ("toasts on screen after the first show: " + (Toasts-Texts))
    Check ($null -ne $t) ("banner: '" + $(if ($null -ne $t) { Text-Of $t "TitleText" } else { "-" }) + "' / '" + $(if ($null -ne $t) { Text-Of $t "MessageText" } else { "-" }) + "'")
    Shot "1-banner"
    $count = Cmd "history"
    Check ($count -eq "count=1") "history after show: $count"
    # Сами плашки здесь не уходят: без ввода пользователя система считает, что
    # пользователя нет за экраном (MessageDuration=5 в реестре, но плашка
    # ждёт ввода) — это поведение системы, не проверка.
    $sw = [Diagnostics.Stopwatch]::StartNew()
    $gone = Wait-Banner-Gone 15
    Say ("banner gone by itself: " + $gone + " after " + [int]$sw.Elapsed.TotalSeconds + " s")
    Check ((Events).Count -eq 0) ("no events while untouched: " + (Events).Count)
  }

  # 2. Тап — событие с маршрутом; уведомление уходит из Центра уведомлений.
  Case "2" "n2" "Vtoroe" "route=/chats/abc thread=t1" {
    [void](Tap-Banner "n2" "Vtoroe*")
    $count = Cmd "history"
    Check ($count -eq "count=0") "history after tap: $count"
  }

  # 3. «Ответить» с полем ввода: текст ответа приходит в Dart.
  Case "3" "n3" "Tretie" "reply=Ответить route=/chats/abc thread=t1" {
    $t = Toast-With "Tretie*" 8
    Check ($null -ne $t) "banner"
    if ($null -ne $t) {
      Check ((Text-Of $t "BuddyButton") -eq "Ответить") ("reply button: '" + (Text-Of $t "BuddyButton") + "'")
      $before = (Events).Count
      $edit = Part $t "Edit"
      Check ($null -ne $edit) "edit field"
      if ($null -ne $edit) {
        [void](Wait-Settled $t)
        [void](Click-El $edit); Start-Sleep -Milliseconds 500
        # Настоящие клавиши — только когда поле в фокусе и плашка на первом
        # плане: иначе они уйдут в чужое окно. Иначе текст кладётся через
        # ValuePattern (без клавиш).
        $how = "nothing"
        $value = $null
        $foreground = [Iperon.Toast]::GetForegroundWindow()
        if ($edit.Current.HasKeyboardFocus -and $foreground -eq (Root-At 1600 960)) {
          [System.Windows.Forms.SendKeys]::SendWait("Otvet iz uvedomleniya"); Start-Sleep -Milliseconds 800
          $how = "keys"
        } elseif ($edit.TryGetCurrentPattern([System.Windows.Automation.ValuePattern]::Pattern, [ref]$value)) {
          $value.SetValue("Otvet iz uvedomleniya"); Start-Sleep -Milliseconds 800
          $how = "ValuePattern"
        }
        Say ("reply text entered by: " + $how)
        $b = Part $t "BuddyButton"
        Check ($null -ne $b -and $b.Current.IsEnabled) "send button enabled after typing"
        Shot "2-reply-typed"
        [void](Click-El $b)
        [void](Wait-Events $before 6)
        $ev = @(Events)
        Check ($ev.Count -eq 1 -and $ev[0] -like "event reply n3 route=/chats/abc text=Otvet iz uvedomleniya error=00000000 thread=*") ("reply event: " + ($ev -join " | "))
      }
    }
  }

  # 4. Экранирование разметки, тихое уведомление. Кавычка в тексте тоста
  # показывается с пробелами по краям — их ставит сам Windows.
  Case "4" "n4" 'Simvoly_<b>_&_&_"_konec' "silent" {
    $t = Toast-With "Simvoly*" 8
    Check ($null -ne $t -and (Text-Of $t "MessageText") -eq 'Simvoly <b> & & " konec') ("escaped text: '" + $(if ($null -ne $t) { Text-Of $t "MessageText" } else { "-" }) + "'")
    Shot "3-escaped"
  }

  # 5. Центр уведомлений: счётчик, удаление по id, очистка.
  Case "5" "n5" "Pyatoe" "" {
    $count = Cmd "history"
    Check ($count -eq "count=1") "history after show: $count"
    Say ("remove n5: " + (Cmd "remove n5"))
    Start-Sleep -Milliseconds 500
    $count = Cmd "history"
    Check ($count -eq "count=0") "history after remove: $count"
    Say ("show n6: " + (Show "n6" "Shestoe" ""))
    $count = Cmd "history"
    Check ($count -eq "count=1") "history after the second show: $count"
    Say ("clear: " + (Cmd "clear"))
    $count = Cmd "history"
    Check ($count -eq "count=0") "history after clear: $count"
  }

  # 6. Тап по уведомлению в Центре уведомлений: без COM-активатора событие в
  # процесс не приходит — только наблюдение (план 39, открытый вопрос).
  Case "6" "n7" "Sedmoe" "route=/chats/abc" {
    Check (Open-Center) "Action Center opened by the tray button"
    Start-Sleep -Milliseconds 1500
    Shot "4-action-center"
    $item = Center-Text "*Sedmoe*"
    Check ($null -ne $item) ("toast listed in the Action Center: " + $(if ($null -ne $item) { $item.Current.Name } else { "<none>" }))
    $before = (Events).Count
    $procs = Harness-Procs
    [void](Click-El $item 120)
    $ms = Wait-Events $before 6
    Say ("note: tap from the Action Center: " + $ms + " ms, events: " + ((Events) -join " | ") + "; center open " + (Center-Open) + "; harness " + $procs + " -> " + (Harness-Procs) + "; launched " + (Launched-Args))
    [void](Close-Center)
  }

  Say ("setting at the end: " + (Cmd "setting"))
  Say ("clear: " + (Cmd "clear"))
} catch { $script:failed++; Say ("ERROR: " + $_.Exception.GetType().Name + " at line " + $_.InvocationInfo.ScriptLineNumber + ": " + $_.Exception.Message) }
try {
  Stop-Server
  Remove-Item $script:shortcut -Force -ErrorAction SilentlyContinue
  Say ("shortcut removed: " + (-not (Test-Path $script:shortcut)))
  # Плашки тостов харнесса — за ним не убираются: хост тостов перезапускается.
  if ($null -ne (Banner)) { Get-Process ShellExperienceHost -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep -Seconds 6 }
  Say ("stale UI after: " + (Stale-Ui))
  # Запись AUMID пробы и настройки его уведомлений — убрать (рабочий AUMID
  # сценарию недоступен — см. начало).
  Remove-Item "HKCU:\Software\Classes\AppUserModelId\$AppId" -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item "HKCU:\Software\Microsoft\Windows\CurrentVersion\Notifications\Settings\$AppId" -Recurse -Force -ErrorAction SilentlyContinue
  Say ("AUMID keys left: " + ((Test-Path "HKCU:\Software\Classes\AppUserModelId\$AppId")))
} catch { Say ("cleanup: " + $_.Exception.GetType().Name + ": " + $_.Exception.Message) }
Say ("idle after: " + (Idle-Seconds) + " s")
Say ("failed " + $script:failed + ", done in " + [int]$clock.Elapsed.TotalSeconds + " s")
if ($script:failed -gt 0) { exit 1 }
exit 0
