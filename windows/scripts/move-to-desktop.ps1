# Move the focused window to virtual desktop <n> (1-based, as in Task View),
# staying on the current desktop. Does nothing if desktop <n> doesn't exist.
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
param([Parameter(Mandatory)][int]$Desktop, [long]$Window = 0)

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
}
[ComImport, Guid("A3175F2D-239C-4BD2-8AA0-EEBA8B0B138E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface IVirtualDesktopManagerInternal23H2 {
    int GetCount();
    void MoveViewToDesktop(IApplicationView view, IVirtualDesktop desktop);
    bool CanViewMoveDesktops(IApplicationView view);
    IVirtualDesktop GetCurrentDesktop();
    void GetDesktops(out IObjectArray desktops);
}

public static class Desktops {
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();

    static readonly Guid CLSID_ImmersiveShell = new Guid("C2F03A33-21F5-47FA-B4BB-156362A2F239");
    static readonly Guid SID_VirtualDesktopManagerInternal = new Guid("C5E0CDCA-7B6E-41B2-9FC4-D93975CC467B");

    public static IntPtr Foreground() { return GetForegroundWindow(); }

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
            m.MoveViewToDesktop(view, d);
            return null;
        } catch (Exception e24) {
            try {
                iid = typeof(IVirtualDesktopManagerInternal23H2).GUID;
                var m = (IVirtualDesktopManagerInternal23H2)shell.QueryService(ref sid, ref iid);
                m.GetDesktops(out all);
                if ((d = At(all, index)) == null) return "no desktop " + (index + 1);
                m.MoveViewToDesktop(view, d);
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
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($src))
$dll = "$env:LOCALAPPDATA\dotfiles\move-to-desktop-$(([BitConverter]::ToString($sha) -replace '-').Substring(0, 12)).dll"
if (-not (Test-Path $dll)) {
    New-Item -ItemType Directory -Force (Split-Path $dll) | Out-Null
    Add-Type -TypeDefinition $src -OutputAssembly $dll
}
Add-Type -Path $dll

$hwnd = if ($Window) { [IntPtr]$Window } else { [Dotfiles.Desktops]::Foreground() }
$err = [Dotfiles.Desktops]::Move($hwnd, $Desktop - 1)
if ($err) { Write-Error "move-to-desktop: $err" }
