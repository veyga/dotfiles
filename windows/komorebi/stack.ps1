# i3-style stack handling for whkd.
#   stack.ps1 select     toggle "whole stack selected" (like i3's focus parent);
#                        the stack border turns yellow while selected
#   stack.ps1 move <n>   move to workspace <n> (0-based) and follow. Moves only
#                        the focused window, or the whole stack if selected.
param([string]$Action, [int]$Workspace)

$flag = Join-Path $env:TEMP 'komorebi-stack-selected'
$normal = 0xde, 0x1f, 0xcf     # matches border_colours.stack in komorebi.json
$selected = 0xe5, 0xc0, 0x7b

function Set-StackSelected([bool]$on) {
    if ($on) { New-Item -ItemType File $flag -Force | Out-Null }
    else { Remove-Item $flag -ErrorAction SilentlyContinue }
    $c = $on ? $selected : $normal
    komorebic border-colour -w stack @c
    komorebic border-colour -w single @c
}

function Get-FocusedStackSize {
    $s = komorebic state | ConvertFrom-Json -Depth 50
    $m = $s.monitors.elements[$s.monitors.focused]
    $w = $m.workspaces.elements[$m.workspaces.focused]
    if ($w.containers.elements.Count -eq 0) { return 0 }
    $w.containers.elements[$w.containers.focused].windows.elements.Count
}

switch ($Action) {
    'select' { Set-StackSelected (-not (Test-Path $flag)) }
    'move' {
        if (Test-Path $flag) {
            Set-StackSelected $false
        } elseif ((Get-FocusedStackSize) -gt 1) {
            komorebic unstack
        }
        komorebic move-to-workspace $Workspace
    }
}
