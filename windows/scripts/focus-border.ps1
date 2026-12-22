# Pink border on the focused window, like komorebi's border (Windows 11 only).
# Two parts:
#   - the window's own border, recoloured through DWM (DWMWA_BORDER_COLOR). That
#     one is always 1px; the window that loses focus gets the default back.
#   - for anything wider, a frame drawn around the window: a separate window that
#     clicks go through, shaped as a ring, which follows the focused one. Hidden
#     while the focused window is maximized or full screen.
#
# Stays running: it waits for Windows' events (focus changed; the focused app's
# windows moved), so it uses no CPU in between. A second copy exits straight
# away, so -Stop the running one before starting with other options.
#   focus-border.ps1                     start (pink, #de1fcf, 6px)
#   focus-border.ps1 -Width 10           start with a wider border, in pixels
#   focus-border.ps1 -Width 1            only the thin border
#   focus-border.ps1 -Colour '#e5c07b'   start with another colour
#   focus-border.ps1 -Stop               stop the running copy
#
# Started at login by a shortcut in the Startup folder (see setup.txt):
#   conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File <this file>
# Windows PowerShell, for the same compile-to-DLL step as focus-zone.ps1.

# $s = (Get-ChildItem "$HOME\mydotfiles" -Recurse -Filter focus-border.ps1 | Select-Object -First 1).FullName
# powershell -ExecutionPolicy Bypass -File $s -Stop
# Start-Process conhost.exe "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$s`""

param([string]$Colour = '#de1fcf', [ValidateRange(1, 50)][int]$Width = 6, [switch]$Stop)

if ($Stop) {
    Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
        Where-Object CommandLine -Match 'focus-border\.ps1' |
        Where-Object ProcessId -ne $PID |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    return
}

# From PowerShell 7, start it the way the login shortcut does: a DLL compiled by
# PowerShell 7 wouldn't load in Windows PowerShell.
if ($PSVersionTable.PSEdition -eq 'Core') {
    Start-Process conhost.exe ("--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`"" +
        " -Colour `"$Colour`" -Width $Width")
    return
}

$mutex = [Threading.Mutex]::new($false, 'Local\dotfiles-focus-border')
if (-not $mutex.WaitOne(0)) { return }

$src = @'
[StructLayout(LayoutKind.Sequential)] public struct MSG {
    public IntPtr hwnd; public uint message; public IntPtr wParam, lParam; public uint time; public int x, y; }
[StructLayout(LayoutKind.Sequential)] struct RECT { public int Left, Top, Right, Bottom; }
[StructLayout(LayoutKind.Sequential)] struct MONITORINFO { public int cbSize; public RECT rcMonitor, rcWork; public uint dwFlags; }
[StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct WNDCLASS {
    public uint style; public WndProc proc; public int clsExtra, wndExtra; public IntPtr instance, icon, cursor, background;
    public string menu, name; }
delegate IntPtr WndProc(IntPtr h, uint m, IntPtr w, IntPtr l);
public delegate void WinEventProc(IntPtr hook, uint ev, IntPtr hwnd, int idObject, int idChild, uint thread, uint time);
[DllImport("user32.dll")] static extern IntPtr SetWinEventHook(uint min, uint max, IntPtr hmod, WinEventProc proc, uint pid, uint tid, uint flags);
[DllImport("user32.dll")] static extern bool UnhookWinEvent(IntPtr hook);
[DllImport("user32.dll")] static extern int GetMessage(out MSG m, IntPtr hwnd, uint min, uint max);
[DllImport("user32.dll")] static extern bool TranslateMessage(ref MSG m);
[DllImport("user32.dll")] static extern IntPtr DispatchMessage(ref MSG m);
[DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr c);
[DllImport("user32.dll")] static extern uint GetDpiForWindow(IntPtr h);
[DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern ushort RegisterClassW(ref WNDCLASS c);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr CreateWindowExW(uint ex, string cls, string title,
    uint style, int x, int y, int w, int h, IntPtr parent, IntPtr menu, IntPtr instance, IntPtr param);
[DllImport("user32.dll")] static extern IntPtr DefWindowProcW(IntPtr h, uint m, IntPtr w, IntPtr l);
[DllImport("user32.dll")] static extern bool SetLayeredWindowAttributes(IntPtr h, uint key, byte alpha, uint flags);
[DllImport("user32.dll")] static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int w, int ht, uint flags);
[DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
[DllImport("user32.dll")] static extern int SetWindowRgn(IntPtr h, IntPtr rgn, bool redraw);
[DllImport("user32.dll")] static extern IntPtr SetTimer(IntPtr h, IntPtr id, uint ms, IntPtr proc);
[DllImport("user32.dll")] static extern bool KillTimer(IntPtr h, IntPtr id);
[DllImport("user32.dll")] static extern IntPtr GetWindow(IntPtr h, uint cmd);
[DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int index);
[DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
[DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
[DllImport("user32.dll")] static extern bool IsZoomed(IntPtr h);
[DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassNameW(IntPtr h, System.Text.StringBuilder s, int max);
[DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr h, uint flags);
[DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr mon, ref MONITORINFO mi);
[DllImport("gdi32.dll")] static extern IntPtr CreateSolidBrush(int c);
[DllImport("gdi32.dll")] static extern IntPtr CreateRoundRectRgn(int l, int t, int r, int b, int w, int h);
[DllImport("gdi32.dll")] static extern int CombineRgn(IntPtr dst, IntPtr a, IntPtr b, int mode);
[DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr o);
[DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);
[DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out int value, int size);
[DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr hwnd, int attr, out RECT value, int size);

const int DWMWA_BORDER_COLOR = 34;
const int DWMWA_COLOR_DEFAULT = unchecked((int)0xFFFFFFFF);
const uint EVENT_SYSTEM_FOREGROUND = 3;
const uint WM_TIMER = 0x113;
static WinEventProc proc, moved;   // kept in fields so they aren't garbage collected
static WndProc wndProc;
static IntPtr last, frame, movedHook;
static int colour, width, shapeW, shapeH, shapeR;
static bool shown;

// Shell surfaces that take focus but aren't app windows
static readonly string[] skip = { "Progman", "WorkerW", "Shell_TrayWnd", "Shell_SecondaryTrayWnd",
    "Windows.UI.Core.CoreWindow", "XamlExplorerHostIslandWindow", "MultitaskingViewFrame", "ForegroundStaging" };

static void SetBorder(IntPtr h, int c) { if (h != IntPtr.Zero) DwmSetWindowAttribute(h, DWMWA_BORDER_COLOR, ref c, 4); }

static void Focus(IntPtr h) {
    if (h != last) {
        SetBorder(last, DWMWA_COLOR_DEFAULT);
        SetBorder(h, colour);
        last = h;
        if (frame != IntPtr.Zero) {
            // Follow only this app's windows: every app's would be a lot of events
            if (movedHook != IntPtr.Zero) UnhookWinEvent(movedHook);
            uint pid; GetWindowThreadProcessId(h, out pid);
            movedHook = pid == 0 ? IntPtr.Zero : SetWinEventHook(0x8001, 0x8018, IntPtr.Zero, moved, pid, 0, 0);
        }
    }
    if (frame == IntPtr.Zero) return;
    Place();
    SetTimer(frame, new IntPtr(1), 80, IntPtr.Zero);   // once more when it has settled
}

static bool WantsFrame(IntPtr h, out RECT r) {
    r = new RECT(); int cloaked;
    if (h == IntPtr.Zero || !IsWindowVisible(h) || IsIconic(h) || IsZoomed(h)) return false;
    if ((GetWindowLong(h, -20) & 0x80) != 0) return false;                            // WS_EX_TOOLWINDOW
    if (DwmGetWindowAttribute(h, 14, out cloaked, 4) == 0 && cloaked != 0) return false;   // on another desktop
    var cls = new System.Text.StringBuilder(64); GetClassNameW(h, cls, 64);
    if (Array.IndexOf(skip, cls.ToString()) >= 0) return false;
    if (DwmGetWindowAttribute(h, 9, out r, 16) != 0) return false;                    // the visible edges
    var mi = new MONITORINFO(); mi.cbSize = Marshal.SizeOf(mi);
    GetMonitorInfo(MonitorFromWindow(h, 2), ref mi);
    RECT m = mi.rcMonitor;                                                            // full screen?
    return !(r.Left <= m.Left && r.Top <= m.Top && r.Right >= m.Right && r.Bottom >= m.Bottom);
}

static void Place() {
    RECT r;
    if (!WantsFrame(last, out r)) { if (shown) { ShowWindow(frame, 0); shown = false; } return; }
    // Lies over the window's own 1px border, so there's no gap in between
    int o = width - 1, w = r.Right - r.Left + 2 * o, h = r.Bottom - r.Top + 2 * o;
    int radius = (int)(8 * GetDpiForWindow(last) / 96);   // Windows 11's corners
    if (w != shapeW || h != shapeH || radius != shapeR) {
        IntPtr ring = CreateRoundRectRgn(0, 0, w + 1, h + 1, 2 * (radius + o), 2 * (radius + o));
        IntPtr hole = CreateRoundRectRgn(width, width, w - width + 1, h - width + 1, 2 * radius, 2 * radius);
        CombineRgn(ring, ring, hole, 4);                  // RGN_DIFF
        DeleteObject(hole);
        SetWindowRgn(frame, ring, true);                  // Windows owns the ring now
        shapeW = w; shapeH = h; shapeR = radius;
    }
    // Just above the focused window, so its own dialogs and menus stay on top
    IntPtr above = GetWindow(last, 3);                    // GW_HWNDPREV
    uint flags = 0x10 | 0x40;                             // NOACTIVATE | SHOWWINDOW
    if (above == frame) flags |= 0x4;                     // already there: NOZORDER
    SetWindowPos(frame, above, r.Left - o, r.Top - o, w, h, flags);
    shown = true;
}

static void CreateFrame() {
    wndProc = DefWindowProcW;
    var c = new WNDCLASS(); c.style = 3; c.proc = wndProc; c.background = CreateSolidBrush(colour); c.name = "dotfiles-focus-border";
    RegisterClassW(ref c);
    // LAYERED + TRANSPARENT: clicks go through. TOOLWINDOW: not in Alt+Tab. NOACTIVATE. Style: WS_POPUP
    frame = CreateWindowExW(0x80000 | 0x20 | 0x80 | 0x8000000, c.name, "", 0x80000000, 0, 0, 0, 0,
        IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero);
    SetLayeredWindowAttributes(frame, 0, 255, 2);
}

// Blocks for as long as the process runs.
public static void Run(int colourRef, int borderWidth) {
    colour = colourRef; width = borderWidth;
    SetThreadDpiAwarenessContext(new IntPtr(-4));         // per monitor: real pixels everywhere
    if (width > 1) CreateFrame();
    proc = (hook, ev, hwnd, idObject, idChild, thread, time) => { if (idObject == 0) Focus(hwnd); };
    moved = (hook, ev, hwnd, idObject, idChild, thread, time) => { if (idObject == 0 && idChild == 0 && hwnd == last) Place(); };
    SetWinEventHook(EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, IntPtr.Zero, proc, 0, 0, 0);
    Focus(GetForegroundWindow());
    MSG m;
    while (GetMessage(out m, IntPtr.Zero, 0, 0) > 0) {
        if (m.message == WM_TIMER && m.hwnd == frame) { KillTimer(frame, new IntPtr(1)); Place(); continue; }
        TranslateMessage(ref m); DispatchMessage(ref m);
    }
}
'@

# Cached compile, as in focus-zone.ps1
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($src))
$dll = "$env:LOCALAPPDATA\dotfiles\focus-border-$(([BitConverter]::ToString($sha) -replace '-').Substring(0, 12)).dll"
if (-not (Test-Path $dll)) {
    New-Item -ItemType Directory -Force (Split-Path $dll) | Out-Null
    Add-Type -Namespace Win32 -Name FocusBorder -MemberDefinition $src -OutputAssembly $dll
}
Add-Type -Path $dll

# '#rrggbb' -> COLORREF (0x00bbggrr)
$rgb = [Convert]::ToInt32($Colour.TrimStart('#'), 16)
$r = ($rgb -shr 16) -band 0xFF; $g = ($rgb -shr 8) -band 0xFF; $b = $rgb -band 0xFF
[Win32.FocusBorder]::Run($r -bor ($g -shl 8) -bor ($b -shl 16), $Width)
