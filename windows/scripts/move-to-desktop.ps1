# Move the focused window to virtual desktop <n> (1-based, as in Task View) and
# switch to that desktop, keeping the window focused. Does nothing if desktop <n> doesn't exist.
#   move-to-desktop.ps1 2
#   move-to-desktop.ps1 2 -Window <hwnd>   move that window instead (for testing)
#
# Bound by PowerToys Keyboard Manager ("Run program") to Win+Ctrl+Shift+1..2, as:
#   conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File <this file> 2
# (see toggle-maximize.ps1 for why conhost --headless)
#
# Windows' documented virtual desktop API (IVirtualDesktopManager) can only move
# windows that belong to the calling program, so this uses the internal one that
# Task View's "Move to" menu uses. Its interface IDs change between Windows
# versions; these are for Windows 11 24H2/25H2 and 23H2. If a Windows update
# changes them, this prints an error and moves nothing.
#
# The window also goes into a FancyZones zone of the layout desktop <n> uses: the
# zone with the same number as the one it's in now, or the last zone if there
# aren't that many. It's marked the way FancyZones marks windows it has snapped.
# As in focus-zone.ps1, only custom layouts are supported and one monitor is
# assumed; otherwise the window keeps its size and position.
param([Parameter(Mandatory)][int]$Desktop, [long]$Window = 0)

# PowerShell 7's .NET can't make these calls ("Marshalling as IInspectable is
# not supported"), so hand over to Windows PowerShell when run from there.
if ($PSVersionTable.PSEdition -eq 'Core') {
    powershell.exe -NoProfile -ExecutionPolicy Bypass -File $PSCommandPath $Desktop -Window $Window
    return
}

$src = @'
using System;
using System.Runtime.InteropServices;

namespace Dotfiles {
[ComImport, Guid("6D5140C1-7436-11CE-8034-00AA006009FA"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IServiceProvider10 {
    [return: MarshalAs(UnmanagedType.IUnknown)] object QueryService(ref Guid service, ref Guid riid);
}
[ComImport, Guid("92CA9DCD-5622-4BBA-A805-5E9F541BD8C9"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IObjectArray {
    void GetCount(out int count);
    void GetAt(int index, ref Guid iid, [MarshalAs(UnmanagedType.Interface)] out object obj);
}
// Only passed back to Windows, so no methods need declaring.
[ComImport, Guid("372E1D3B-38D3-42E4-A15B-8AB2B178F513"), InterfaceType(ComInterfaceType.InterfaceIsIInspectable)]
interface IApplicationView { }
[ComImport, Guid("3F07F4BE-B107-441A-AF0F-39D82529072C"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IVirtualDesktop { }
[ComImport, Guid("1841C6D7-4F9D-42C0-AF41-8747538F10E5"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IApplicationViewCollection {
    int GetViews(out IObjectArray a);
    int GetViewsByZOrder(out IObjectArray a);
    int GetViewsByAppUserModelId([MarshalAs(UnmanagedType.LPWStr)] string id, out IObjectArray a);
    int GetViewForHwnd(IntPtr hwnd, out IApplicationView view);
}
// The first methods, which are all this uses, are the same in both versions.
[ComImport, Guid("53F5CA0B-158F-4124-900C-057158060B27"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IVirtualDesktopManagerInternal24H2 {
    int GetCount();
    void MoveViewToDesktop(IApplicationView view, IVirtualDesktop desktop);
    bool CanViewMoveDesktops(IApplicationView view);
    IVirtualDesktop GetCurrentDesktop();
    void GetDesktops(out IObjectArray desktops);
    [PreserveSig] int GetAdjacentDesktop(IVirtualDesktop from, int direction, out IVirtualDesktop desktop);
    void SwitchDesktop(IVirtualDesktop desktop);
}
[ComImport, Guid("A3175F2D-239C-4BD2-8AA0-EEBA8B0B138E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IVirtualDesktopManagerInternal23H2 {
    int GetCount();
    void MoveViewToDesktop(IApplicationView view, IVirtualDesktop desktop);
    bool CanViewMoveDesktops(IApplicationView view);
    IVirtualDesktop GetCurrentDesktop();
    void GetDesktops(out IObjectArray desktops);
    [PreserveSig] int GetAdjacentDesktop(IVirtualDesktop from, int direction, out IVirtualDesktop desktop);
    void SwitchDesktop(IVirtualDesktop desktop);
}

public static class Desktops {
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();

    static readonly Guid CLSID_ImmersiveShell = new Guid("C2F03A33-21F5-47FA-B4BB-156362A2F239");
    static readonly Guid SID_VirtualDesktopManagerInternal = new Guid("C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B");

    public static IntPtr Foreground() { return GetForegroundWindow(); }

    [DllImport("user32.dll")] static extern bool SetForegroundWindow(IntPtr h);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, IntPtr pid);
    [DllImport("user32.dll")] static extern bool AttachThreadInput(uint a, uint b, bool attach);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();

    // Windows picks a window to focus as it switches desktop, so keep asking for
    // ours until it sticks. (Borrowing the foreground app's input queue is what
    // lets us set the focus; see focus-zone.ps1.)
    static void Focus(IntPtr hwnd) {
        uint me = GetCurrentThreadId();
        for (int i = 0; i < 20 && GetForegroundWindow() != hwnd; i++) {
            uint other = GetWindowThreadProcessId(GetForegroundWindow(), IntPtr.Zero);
            AttachThreadInput(me, other, true);
            SetForegroundWindow(hwnd);
            AttachThreadInput(me, other, false);
            System.Threading.Thread.Sleep(25);
        }
    }

    // --- zones ---
    [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)] struct MONITORINFO { public int cbSize; public RECT rcMonitor, rcWork; public uint dwFlags; }
    [StructLayout(LayoutKind.Sequential)] struct WINDOWPLACEMENT {
        public int length, flags, showCmd, minX, minY, maxX, maxY; public RECT normal; }
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr h, out RECT r);
    [DllImport("user32.dll")] static extern int GetWindowLong(IntPtr h, int index);
    [DllImport("user32.dll")] static extern IntPtr MonitorFromWindow(IntPtr h, uint flags);
    [DllImport("user32.dll")] static extern bool GetMonitorInfo(IntPtr mon, ref MONITORINFO mi);
    [DllImport("user32.dll")] static extern bool GetWindowPlacement(IntPtr h, ref WINDOWPLACEMENT p);
    [DllImport("user32.dll")] static extern bool SetWindowPlacement(IntPtr h, ref WINDOWPLACEMENT p);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr GetProp(IntPtr h, string name);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern bool SetProp(IntPtr h, string name, IntPtr value);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern IntPtr RemoveProp(IntPtr h, string name);
    [DllImport("dwmapi.dll")] static extern int DwmGetWindowAttribute(IntPtr h, int attr, out RECT value, int size);

    static MONITORINFO Monitor(IntPtr h) {
        var mi = new MONITORINFO(); mi.cbSize = Marshal.SizeOf(mi);
        GetMonitorInfo(MonitorFromWindow(h, 2), ref mi);   // MONITOR_DEFAULTTONEAREST
        return mi;
    }
    public static RECT WorkArea(IntPtr h) { return Monitor(h).rcWork; }

    // The (first) zone FancyZones has marked the window as being in; 0 if none.
    // The mark is a window property with one bit per zone.
    public static int ZoneOf(IntPtr h) {
        long bits = GetProp(h, "FancyZones_zones").ToInt64();
        for (int i = 0; i < 64; i++) if ((bits >> i & 1) != 0) return i;
        return 0;
    }

    // Same steps as FancyZones' own snapping. Doesn't activate the window.
    public static void PutInZone(IntPtr h, int zone, int l, int t, int r, int b) {
        var p = new WINDOWPLACEMENT(); p.length = Marshal.SizeOf(p);
        GetWindowPlacement(h, ref p);
        p.flags = 0; p.showCmd = 4;                        // SW_SHOWNOACTIVATE
        SetWindowPlacement(h, ref p);                      // un-maximize, to measure its borders
        RECT win, frame;                                   // windows have invisible borders
        GetWindowRect(h, out win);
        if (DwmGetWindowAttribute(h, 9, out frame, 16) == 0) {   // DWMWA_EXTENDED_FRAME_BOUNDS
            l -= frame.Left - win.Left; r -= frame.Right - win.Right; b -= frame.Bottom - win.Bottom;
        }
        if ((GetWindowLong(h, -16) & 0x40000) == 0) {      // no WS_SIZEBOX: can't be resized
            r = l + win.Right - win.Left; b = t + win.Bottom - win.Top;
        }
        MONITORINFO mi = Monitor(h);                       // placements are relative to the work area
        int dx = mi.rcWork.Left - mi.rcMonitor.Left, dy = mi.rcWork.Top - mi.rcMonitor.Top;
        p.normal.Left = l - dx; p.normal.Right = r - dx; p.normal.Top = t - dy; p.normal.Bottom = b - dy;
        SetWindowPlacement(h, ref p);
        RemoveProp(h, "FancyZones_zones_max128");
        SetProp(h, "FancyZones_zones", new IntPtr(1L << zone));
    }

    static IVirtualDesktop At(IObjectArray all, int index) {
        int count; all.GetCount(out count);
        if (index < 0 || index >= count) return null;
        Guid iid = typeof(IVirtualDesktop).GUID; object d;
        all.GetAt(index, ref iid, out d);
        return (IVirtualDesktop)d;
    }

    // index is 0-based. Returns a message, or null on success.
    public static string Move(IntPtr hwnd, int index) {
        var shell = (IServiceProvider10)Activator.CreateInstance(Type.GetTypeFromCLSID(CLSID_ImmersiveShell));
        Guid sid = typeof(IApplicationViewCollection).GUID, iid = sid;
        var views = (IApplicationViewCollection)shell.QueryService(ref sid, ref iid);
        IApplicationView view;
        if (views.GetViewForHwnd(hwnd, out view) != 0 || view == null) return "not a window that can change desktops";

        sid = SID_VirtualDesktopManagerInternal;
        IObjectArray all; IVirtualDesktop d;
        try {
            iid = typeof(IVirtualDesktopManagerInternal24H2).GUID;
            var m = (IVirtualDesktopManagerInternal24H2)shell.QueryService(ref sid, ref iid);
            m.GetDesktops(out all);
            if ((d = At(all, index)) == null) return "no desktop " + (index + 1);
            m.MoveViewToDesktop(view, d); m.SwitchDesktop(d); Focus(hwnd);
            return null;
        } catch (Exception e24) {
            try {
                iid = typeof(IVirtualDesktopManagerInternal23H2).GUID;
                var m = (IVirtualDesktopManagerInternal23H2)shell.QueryService(ref sid, ref iid);
                m.GetDesktops(out all);
                if ((d = At(all, index)) == null) return "no desktop " + (index + 1);
                m.MoveViewToDesktop(view, d); m.SwitchDesktop(d); Focus(hwnd);
                return null;
            } catch (Exception e23) {
                return "this Windows version's virtual desktop interface isn't known (24H2: "
                    + e24.Message + "; 23H2: " + e23.Message + ")";
            }
        }
    }
}
}
'@

# Cached compile, as in focus-zone.ps1
# ("ps5": DLLs without it in the name may come from PowerShell 7, and Windows
# PowerShell can't load those)
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($src))
$dll = "$env:LOCALAPPDATA\dotfiles\move-to-desktop-ps5-$(([BitConverter]::ToString($sha) -replace '-').Substring(0, 12)).dll"
if (-not (Test-Path $dll)) {
    New-Item -ItemType Directory -Force (Split-Path $dll) | Out-Null
    Add-Type -TypeDefinition $src -OutputAssembly $dll
}
Add-Type -Path $dll

# The zones of the layout applied to desktop <n>, in screen coordinates; none if
# there's no such desktop, or no custom layout applied to it.
function Get-TargetZones($work) {
    $fz = "$env:LOCALAPPDATA\Microsoft\PowerToys\FancyZones"
    $ids = [byte[]](Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops').VirtualDesktopIDs
    $at = ($Desktop - 1) * 16
    if ($at -lt 0 -or $at + 16 -gt $ids.Length) { return }
    $vd = ([guid][byte[]]$ids[$at..($at + 15)]).ToString('B')

    # With "Allow zones to span across monitors" on, FancyZones files layouts
    # under a made-up monitor called FancyZones, and ignores the other entries.
    $span = [bool](Get-Content "$fz\settings.json" -Raw | ConvertFrom-Json).properties.fancyzones_span_zones_across_monitors.value
    $entry = (Get-Content "$fz\applied-layouts.json" -Raw | ConvertFrom-Json).'applied-layouts' |
        Where-Object { $_.device.'virtual-desktop' -eq $vd -and ($_.device.monitor -eq 'FancyZones') -eq $span } |
        Select-Object -First 1
    if (-not $entry) { return }
    $layout = (Get-Content "$fz\custom-layouts.json" -Raw | ConvertFrom-Json).'custom-layouts' |
        Where-Object uuid -eq $entry.'applied-layout'.uuid
    if (-not $layout) { return }
    $i = $layout.info
    $W = $work.Right - $work.Left; $H = $work.Bottom - $work.Top

    if ($layout.type -eq 'canvas') {
        foreach ($z in $i.zones) {
            $sx = $W / $i.'ref-width'; $sy = $H / $i.'ref-height'
            [pscustomobject]@{
                Left = [int]($work.Left + $z.X * $sx); Right = [int]($work.Left + ($z.X + $z.width) * $sx)
                Top = [int]($work.Top + $z.Y * $sy); Bottom = [int]($work.Top + ($z.Y + $z.height) * $sy) }
        }
        return
    }

    # Grid: start and end of each column/row. As FancyZones does it, the gap is
    # taken off each side: all of it at the screen's edge, half between zones.
    $gap = if ($i.'show-spacing') { $i.spacing } else { 0 }
    $half = [math]::Floor($gap / 2)
    function Get-Tracks($percents, $size) {
        $percents = @($percents); $sum = 0
        for ($k = 0; $k -lt $percents.Count; $k++) {
            $start = [math]::Floor($sum * $size / 10000); $sum += $percents[$k]
            $end = [math]::Floor($sum * $size / 10000)
            [pscustomobject]@{
                Start = $start + $(if ($k -eq 0) { $gap } else { $half })
                End = $end - $(if ($k -eq $percents.Count - 1) { $gap } else { $half }) }
        }
    }
    $cols = @(Get-Tracks $i.'columns-percentage' $W); $rows = @(Get-Tracks $i.'rows-percentage' $H)
    $map = $i.'cell-child-map'
    $last = ($map | ForEach-Object { $_ } | Measure-Object -Maximum).Maximum
    foreach ($z in 0..$last) {
        $cells = foreach ($y in 0..($rows.Count - 1)) { foreach ($x in 0..($cols.Count - 1)) {
            if ($map[$y][$x] -eq $z) { [pscustomobject]@{ X = $x; Y = $y } } } }
        $mx = $cells | Measure-Object X -Minimum -Maximum; $my = $cells | Measure-Object Y -Minimum -Maximum
        [pscustomobject]@{
            Left = [int]($work.Left + $cols[$mx.Minimum].Start); Right = [int]($work.Left + $cols[$mx.Maximum].End)
            Top = [int]($work.Top + $rows[$my.Minimum].Start); Bottom = [int]($work.Top + $rows[$my.Maximum].End) }
    }
}

[void][Dotfiles.Desktops]::SetProcessDPIAware()   # real pixels, as in focus-zone.ps1
$hwnd = if ($Window) { [IntPtr]$Window } else { [Dotfiles.Desktops]::Foreground() }

# Zone first, then move, so it's already in place when the desktop appears.
$zones = @(try { Get-TargetZones ([Dotfiles.Desktops]::WorkArea($hwnd)) } catch { Write-Warning "no zone: $_" })
if ($zones.Count) {
    $n = [math]::Min([Dotfiles.Desktops]::ZoneOf($hwnd), $zones.Count - 1)
    $z = $zones[$n]
    [Dotfiles.Desktops]::PutInZone($hwnd, $n, $z.Left, $z.Top, $z.Right, $z.Bottom)
}
$err = [Dotfiles.Desktops]::Move($hwnd, $Desktop - 1)
if ($err) { Write-Error "move-to-desktop: $err" }
