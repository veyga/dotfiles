# Pink border on the focused window, like komorebi's border (Windows 11 only).
# Recolours the window's own border through DWM (DWMWA_BORDER_COLOR), so it's
# the normal thin Windows border, just coloured; the window that loses focus
# goes back to the default colour. (Windows' border is always 1px; a thicker
# one would need a separate window drawn around the focused one.)
#
# Stays running: it waits for Windows' "foreground window changed" event, so it
# uses no CPU in between. A second copy exits straight away.
#   focus-border.ps1                     start (pink, #de1fcf)
#   focus-border.ps1 -Colour '#e5c07b'   start with another colour
#   focus-border.ps1 -Stop               stop the running copy
#
# Started at login by a shortcut in the Startup folder (see setup.txt):
#   conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File <this file>
# Windows PowerShell, for the same compile-to-DLL step as focus-zone.ps1.
param([string]$Colour = '#de1fcf', [switch]$Stop)

if ($Stop) {
    Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
        Where-Object CommandLine -Match 'focus-border\.ps1' |
        Where-Object ProcessId -ne $PID |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    return
}

$mutex = [Threading.Mutex]::new($false, 'Local\dotfiles-focus-border')
if (-not $mutex.WaitOne(0)) { return }

$src = @'
[StructLayout(LayoutKind.Sequential)] public struct MSG {
    public IntPtr hwnd; public uint message; public IntPtr wParam, lParam; public uint time; public int x, y; }
public delegate void WinEventProc(IntPtr hook, uint ev, IntPtr hwnd, int idObject, int idChild, uint thread, uint time);
[DllImport("user32.dll")] static extern IntPtr SetWinEventHook(uint min, uint max, IntPtr hmod, WinEventProc proc, uint pid, uint tid, uint flags);
[DllImport("user32.dll")] static extern int GetMessage(out MSG m, IntPtr hwnd, uint min, uint max);
[DllImport("user32.dll")] static extern bool TranslateMessage(ref MSG m);
[DllImport("user32.dll")] static extern IntPtr DispatchMessage(ref MSG m);
[DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
[DllImport("dwmapi.dll")] static extern int DwmSetWindowAttribute(IntPtr hwnd, int attr, ref int value, int size);

const int DWMWA_BORDER_COLOR = 34;
const int DWMWA_COLOR_DEFAULT = unchecked((int)0xFFFFFFFF);
const uint EVENT_SYSTEM_FOREGROUND = 3;
static WinEventProc proc;   // kept in a field so it isn't garbage collected
static IntPtr last;
static int colour;

static void SetBorder(IntPtr h, int c) { if (h != IntPtr.Zero) DwmSetWindowAttribute(h, DWMWA_BORDER_COLOR, ref c, 4); }

static void Focus(IntPtr h) {
    if (h == last) return;
    SetBorder(last, DWMWA_COLOR_DEFAULT);
    SetBorder(h, colour);
    last = h;
}

// Blocks for as long as the process runs.
public static void Run(int colourRef) {
    colour = colourRef;
    proc = (hook, ev, hwnd, idObject, idChild, thread, time) => { if (idObject == 0) Focus(hwnd); };
    SetWinEventHook(EVENT_SYSTEM_FOREGROUND, EVENT_SYSTEM_FOREGROUND, IntPtr.Zero, proc, 0, 0, 0);
    Focus(GetForegroundWindow());
    MSG m;
    while (GetMessage(out m, IntPtr.Zero, 0, 0) > 0) { TranslateMessage(ref m); DispatchMessage(ref m); }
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
[Win32.FocusBorder]::Run($r -bor ($g -shl 8) -bor ($b -shl 16))
