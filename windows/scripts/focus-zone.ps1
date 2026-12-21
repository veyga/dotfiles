# Focus the topmost window in FancyZones zone <n> (0-based) of the monitor the
# focused window is on. FancyZones itself can only move windows between zones,
# not focus one.
#   focus-zone.ps1 0     focus the left zone of a two-zone layout
#
# Bound by PowerToys Keyboard Manager ("Run program"), e.g. Win+Shift+H, as:
#   conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File <this file> 0
# (see toggle-maximize.ps1 for why conhost --headless)
#
# Zones come from FancyZones' own files: applied-layouts.json says which layout
# the monitor + virtual desktop uses; custom-layouts.json defines it. Grid and
# canvas custom layouts are supported; the built-in templates (Columns, Rows,
# Grid, Priority Grid) aren't, so save a template as a custom layout to use it.
# A window counts as in a zone when its centre is inside the zone.
#   focus-zone.ps1 -List print the zones and the windows in each, change nothing
param([int]$Zone = -1, [switch]$List)

$ErrorActionPreference = 'Stop'
$fz = "$env:LOCALAPPDATA\Microsoft\PowerToys\FancyZones"

$src = @'
[DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
[StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
[StructLayout(LayoutKind.Sequential)] public struct MONITORINFO { public int cbSize; public RECT rcMonitor, rcWork; public uint dwFlags; }
public delegate bool EnumProc(IntPtr hWnd, IntPtr lParam);
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool EnumWindows(EnumProc cb, IntPtr lParam);
[DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool IsIconic(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hWnd);
[DllImport("user32.dll")] public static extern IntPtr GetWindow(IntPtr hWnd, uint cmd);
[DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hWnd, int index);
[DllImport("user32.dll")] public static extern int GetWindowTextLength(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr hWnd, out RECT r);
[DllImport("user32.dll")] public static extern IntPtr MonitorFromWindow(IntPtr hWnd, uint flags);
[DllImport("user32.dll")] public static extern bool GetMonitorInfo(IntPtr hMon, ref MONITORINFO mi);
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, IntPtr pid);
[DllImport("user32.dll")] public static extern bool AttachThreadInput(uint a, uint b, bool attach);
[DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, IntPtr extra);
[DllImport("kernel32.dll")] public static extern uint GetCurrentThreadId();
[DllImport("dwmapi.dll")] public static extern int DwmGetWindowAttribute(IntPtr hWnd, int attr, out int value, int size);

[DllImport("user32.dll", EntryPoint = "GetWindowThreadProcessId")] static extern uint GetPid(IntPtr hWnd, out uint pid);
public static uint Pid(IntPtr h) { uint p; GetPid(h, out p); return p; }

// Top-level windows a person would think of as "a window", topmost first.
public static System.Collections.Generic.List<IntPtr> AppWindows() {
    var list = new System.Collections.Generic.List<IntPtr>();
    EnumWindows((h, l) => {
        int cloaked;   // windows on other virtual desktops are cloaked
        if (IsWindowVisible(h) && !IsIconic(h) && !IsZoomed(h)
            && GetWindow(h, 4) == IntPtr.Zero                  // GW_OWNER: no owner
            && (GetWindowLong(h, -20) & 0x80) == 0              // not WS_EX_TOOLWINDOW
            && GetWindowTextLength(h) > 0
            && !(DwmGetWindowAttribute(h, 14, out cloaked, 4) == 0 && cloaked != 0))
            list.Add(h);
        return true;
    }, IntPtr.Zero);
    return list;
}
'@

# Compiling that takes ~0.25s, on every keypress; so compile it once into a
# DLL named after the source's hash, and load that afterwards.
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($src))
$dll = "$env:LOCALAPPDATA\dotfiles\focus-zone-$(([BitConverter]::ToString($sha) -replace '-').Substring(0, 12)).dll"
if (-not (Test-Path $dll)) {
    New-Item -ItemType Directory -Force (Split-Path $dll) | Out-Null
    Add-Type -Namespace Win32 -Name Zone -MemberDefinition $src -OutputAssembly $dll
}
Add-Type -Path $dll

# Real pixels rather than ones scaled for the display's DPI setting
[void][Win32.Zone]::SetProcessDPIAware()
$fg = [Win32.Zone]::GetForegroundWindow()

# The monitor's work area (zones are laid out inside it)
$mi = New-Object Win32.Zone+MONITORINFO
$mi.cbSize = [Runtime.InteropServices.Marshal]::SizeOf($mi)
[void][Win32.Zone]::GetMonitorInfo([Win32.Zone]::MonitorFromWindow($fg, 2), [ref]$mi)   # MONITOR_DEFAULTTONEAREST
$work = $mi.rcWork

# The layout applied to this virtual desktop. (One monitor is assumed: with
# more, the first entry for the current desktop wins.)
$vdKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VirtualDesktops'
$vd = (Get-ItemProperty $vdKey -ErrorAction SilentlyContinue).CurrentVirtualDesktop
$vd = if ($vd) { ([guid][byte[]]$vd).ToString('B').ToUpper() }
$applied = (Get-Content "$fz\applied-layouts.json" -Raw | ConvertFrom-Json).'applied-layouts'
$entry = @($applied | Where-Object { $_.device.'virtual-desktop' -eq $vd })[0]
if (-not $entry) { $entry = @($applied)[0] }
$uuid = $entry.'applied-layout'.uuid
$layout = (Get-Content "$fz\custom-layouts.json" -Raw | ConvertFrom-Json).'custom-layouts' |
    Where-Object uuid -eq $uuid
if (-not $layout) { return }   # a built-in template: not supported (see top)

# Each zone's rectangle in screen coordinates
$W = $work.Right - $work.Left; $H = $work.Bottom - $work.Top
$zones = @()
if ($layout.type -eq 'grid') {
    $i = $layout.info
    $xs = @(0); foreach ($p in $i.'columns-percentage') { $xs += $xs[-1] + $p }
    $ys = @(0); foreach ($p in $i.'rows-percentage') { $ys += $ys[-1] + $p }
    $map = $i.'cell-child-map'
    $n = (($map | ForEach-Object { $_ }) | Measure-Object -Maximum).Maximum + 1
    for ($z = 0; $z -lt $n; $z++) {
        $l = $t = [int]::MaxValue; $r = $b = 0
        for ($row = 0; $row -lt $i.rows; $row++) {
            for ($col = 0; $col -lt $i.columns; $col++) {
                if ($map[$row][$col] -ne $z) { continue }
                $l = [math]::Min($l, $xs[$col]); $r = [math]::Max($r, $xs[$col + 1])
                $t = [math]::Min($t, $ys[$row]); $b = [math]::Max($b, $ys[$row + 1])
            }
        }
        $zones += [pscustomobject]@{
            Left = $work.Left + $W * $l / 10000; Right = $work.Left + $W * $r / 10000
            Top = $work.Top + $H * $t / 10000; Bottom = $work.Top + $H * $b / 10000 }
    }
} elseif ($layout.type -eq 'canvas') {
    $i = $layout.info
    $sx = $W / $i.'ref-width'; $sy = $H / $i.'ref-height'
    foreach ($z in $i.zones) {
        $zones += [pscustomobject]@{
            Left = $work.Left + $z.X * $sx; Right = $work.Left + ($z.X + $z.width) * $sx
            Top = $work.Top + $z.Y * $sy; Bottom = $work.Top + ($z.Y + $z.height) * $sy }
    }
}
function Get-ZoneIndex([IntPtr]$h) {
    $r = New-Object Win32.Zone+RECT
    [void][Win32.Zone]::GetWindowRect($h, [ref]$r)
    $cx = ($r.Left + $r.Right) / 2; $cy = ($r.Top + $r.Bottom) / 2
    for ($z = 0; $z -lt $zones.Count; $z++) {
        $zr = $zones[$z]
        if ($cx -ge $zr.Left -and $cx -lt $zr.Right -and $cy -ge $zr.Top -and $cy -lt $zr.Bottom) { return $z }
    }
    -1
}

if ($List) {
    "layout: $($layout.name) ($uuid)"
    for ($z = 0; $z -lt $zones.Count; $z++) {
        $zr = $zones[$z]
        "zone {0}: x {1:N0}-{2:N0}, y {3:N0}-{4:N0}" -f $z, $zr.Left, $zr.Right, $zr.Top, $zr.Bottom
    }
    foreach ($h in [Win32.Zone]::AppWindows()) {
        $name = (Get-Process -Id ([Win32.Zone]::Pid($h)) -ErrorAction SilentlyContinue).Name
        "  zone {0,2}: {1}" -f (Get-ZoneIndex $h), $name
    }
    return
}
if ($Zone -lt 0 -or $Zone -ge $zones.Count) { return }

# The topmost window whose centre is in that zone
$target = $null
foreach ($h in [Win32.Zone]::AppWindows()) {
    if ((Get-ZoneIndex $h) -eq $Zone) { $target = $h; break }
}
if (-not $target -or $target -eq $fg) { return }

# Windows only lets the foreground app hand over focus, so borrow its input
# queue; if that's refused, a tap of Alt counts as user input and unlocks it.
$me = [Win32.Zone]::GetCurrentThreadId()
$fgThread = [Win32.Zone]::GetWindowThreadProcessId($fg, [IntPtr]::Zero)
[void][Win32.Zone]::AttachThreadInput($me, $fgThread, $true)
$ok = [Win32.Zone]::SetForegroundWindow($target)
[void][Win32.Zone]::AttachThreadInput($me, $fgThread, $false)
if (-not $ok) {
    [Win32.Zone]::keybd_event(0x12, 0, 0, [IntPtr]::Zero)   # Alt down
    [Win32.Zone]::keybd_event(0x12, 0, 2, [IntPtr]::Zero)   # Alt up
    [void][Win32.Zone]::SetForegroundWindow($target)
}
