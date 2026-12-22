# Toggle the focused window between maximized and its normal size (for
# FancyZones, normal = back in its zone). Like komorebi's toggle-monocle.
#
# Bound to Win+Shift+F by PowerToys Keyboard Manager ("Run program"), as:
#   conhost.exe --headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File <this file>
# --headless keeps a console window from appearing (or opening in Windows
# Terminal) and taking focus away from the window this is meant to act on.
# Windows PowerShell rather than pwsh because it starts faster.
#
# The work is done by a DLL that compile-toggle-maximize.ps1 (keep it next to
# this file) builds; the first run builds it if it's missing.
$dll = "$env:LOCALAPPDATA\dotfiles\toggle-maximize.dll"
if (-not [IO.File]::Exists($dll)) { & "$PSScriptRoot\compile-toggle-maximize.ps1" | Out-Null }

# LoadFrom, not Add-Type -Path: loading that cmdlet alone takes ~150 ms
[void][Reflection.Assembly]::LoadFrom($dll)
[ToggleMax]::Run()
