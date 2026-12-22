# Compile the DLL toggle-maximize.ps1 uses, so that it doesn't have to compile
# anything on each keypress. toggle-maximize.ps1 runs this by itself if the DLL
# is missing; run it by hand after changing the C# below.
#   powershell -ExecutionPolicy Bypass -File compile-toggle-maximize.ps1
#
# Uses the C# compiler that comes with Windows (.NET Framework), so the DLL
# loads in Windows PowerShell whichever PowerShell runs this.
$ErrorActionPreference = 'Stop'

$dir = "$env:LOCALAPPDATA\dotfiles"
$dll = "$dir\toggle-maximize.dll"
$cs = "$dir\toggle-maximize.cs"
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"

New-Item -ItemType Directory -Force $dir | Out-Null
@'
using System;
using System.Runtime.InteropServices;
public static class ToggleMax {
    [DllImport("user32.dll")] static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] static extern bool IsZoomed(IntPtr h);
    [DllImport("user32.dll")] static extern bool ShowWindow(IntPtr h, int cmd);
    public static void Run() {
        IntPtr h = GetForegroundWindow();
        if (h != IntPtr.Zero) ShowWindow(h, IsZoomed(h) ? 9 : 3);   // 9 restore, 3 maximize
    }
}
'@ | Set-Content $cs

& $csc /nologo /target:library "/out:$dll" $cs
if ($LASTEXITCODE -ne 0) { throw "csc failed (exit $LASTEXITCODE)" }
"compiled $dll"
