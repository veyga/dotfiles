# Toggle the focused window between maximized and its normal size (for
# FancyZones, normal = back in its zone). Like komorebi's toggle-monocle.
#
# Bound to Win+Shift+F by PowerToys Keyboard Manager ("Run program"), as:
#   conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File <this file>
# --headless keeps a console window from appearing (or opening in Windows
# Terminal) and taking focus away from the window this is meant to act on.
# Windows PowerShell rather than pwsh because it starts faster.

$src = @'
[DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
[DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
'@

# Compiling is the slow part, so do it once and keep the DLL (as in
# focus-zone.ps1). Its name has a hash of the source, so edits recompile.
$sha = [Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($src))
$dll = "$env:LOCALAPPDATA\dotfiles\toggle-maximize-$(([BitConverter]::ToString($sha) -replace '-').Substring(0, 12)).dll"
if (-not [IO.File]::Exists($dll)) {
    New-Item -ItemType Directory -Force (Split-Path $dll) | Out-Null
    Add-Type -Namespace Win32 -Name Window -MemberDefinition $src -OutputAssembly $dll
}
# LoadFrom, not Add-Type -Path: loading that cmdlet alone takes ~150 ms
[void][Reflection.Assembly]::LoadFrom($dll)

$hwnd = [Win32.Window]::GetForegroundWindow()
if ($hwnd -eq [IntPtr]::Zero) { return }

$SW_MAXIMIZE = 3; $SW_RESTORE = 9
$cmd = if ([Win32.Window]::IsZoomed($hwnd)) { $SW_RESTORE } else { $SW_MAXIMIZE }
[void][Win32.Window]::ShowWindow($hwnd, $cmd)
