# Дерево окон приложения на ноутбуке — классы, видимость, прямоугольники,
# стили, состояние DWM (docs/plans/39-windows-client.md, шаг 5). Работает
# внутри интерактивного сеанса — через run-in-session.ps1 с -Script:
#
#   powershell -ExecutionPolicy Bypass -File C:\iperon\tools\run-in-session.ps1 `
#     -LaunchArgs "-Exe C:\iperon\builds\<каталог>\Iperon.exe -StatusFile C:\iperon\out\inspect.txt" -Script C:\iperon\tools\inspect.ps1
#
# Показывает, что окно есть и где оно; содержимого не показывает.
param([Parameter(Mandatory = $true)] [string] $Exe, [Parameter(Mandatory = $true)] [string] $StatusFile, [int] $WaitSeconds = 6)
$ErrorActionPreference = "Stop"
$lines = New-Object System.Collections.Generic.List[string]
try {
  Add-Type @"
using System;
using System.Text;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class WinEnum {
  public delegate bool EnumProc(IntPtr hwnd, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumChildWindows(IntPtr parent, EnumProc cb, IntPtr lParam);
  [DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetClassName(IntPtr hwnd, StringBuilder sb, int max);
  [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern int GetWindowText(IntPtr hwnd, StringBuilder sb, int max);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hwnd, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr hwnd, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hwnd, int idx);
  [DllImport("user32.dll")] public static extern IntPtr GetParent(IntPtr hwnd);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out int value, int size);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  public static List<IntPtr> TopLevel(uint pid) {
    var list = new List<IntPtr>();
    EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid) list.Add(h); return true; }, IntPtr.Zero);
    return list;
  }
  public static List<IntPtr> Children(IntPtr parent) {
    var list = new List<IntPtr>();
    EnumChildWindows(parent, (h, l) => { list.Add(h); return true; }, IntPtr.Zero);
    return list;
  }
  public static string Describe(IntPtr h) {
    var cls = new StringBuilder(256); GetClassName(h, cls, 256);
    var txt = new StringBuilder(256); GetWindowText(h, txt, 256);
    RECT wr, cr; GetWindowRect(h, out wr); GetClientRect(h, out cr);
    int style = GetWindowLong(h, -16);
    int exstyle = GetWindowLong(h, -20);
    int cloaked = -1; DwmGetWindowAttribute(h, 14, out cloaked, 4);
    return string.Format("hwnd=0x{0:X} class={1} text='{2}' visible={3} window={4},{5} {6}x{7} client={8}x{9} style=0x{10:X8} exstyle=0x{12:X8} cloaked={13} parent=0x{11:X}",
      h.ToInt64(), cls, txt, IsWindowVisible(h), wr.Left, wr.Top, wr.Right - wr.Left, wr.Bottom - wr.Top, cr.Right - cr.Left, cr.Bottom - cr.Top, style, GetParent(h).ToInt64(), exstyle, cloaked);
  }
}
"@
  [WinEnum]::SetProcessDPIAware() | Out-Null
  $p = Start-Process -FilePath $Exe -WorkingDirectory (Split-Path $Exe) -PassThru
  Start-Sleep -Seconds $WaitSeconds
  $p.Refresh()
  $lines.Add("pid $($p.Id) session $($p.SessionId) exited $($p.HasExited)")
  foreach ($t in [WinEnum]::TopLevel([uint32]$p.Id)) {
    $lines.Add("TOP " + [WinEnum]::Describe($t))
    foreach ($c in [WinEnum]::Children($t)) { $lines.Add("  CHILD " + [WinEnum]::Describe($c)) }
  }
} catch {
  $lines.Add("ERROR: " + $_.Exception.Message + " (line " + $_.InvocationInfo.ScriptLineNumber + ")")
} finally {
  # Ошибка сценария не оставляет приложение на экране ноутбука.
  if ($p -and -not $p.HasExited) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
  $lines | Set-Content -Path $StatusFile -Encoding ASCII
}
