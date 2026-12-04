# i3-style stack handling for whkd.
#   stack.ps1 select     toggle "whole stack selected" (like i3's focus parent);
#                        the stack border turns yellow while selected
#   stack.ps1 move <n>   move to workspace <n> (0-based) and follow. Moves only
#                        the focused window, or the whole stack if selected.
#                        A single window joins the stack that was focused on
#                        the destination workspace instead of making a new tile.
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

function Get-Monitor {
    $s = komorebic state | ConvertFrom-Json -Depth 60
    $s.monitors.elements[$s.monitors.focused]
}

function Get-Center($r) { [pscustomobject]@{ X = $r.left + $r.right / 2; Y = $r.top + $r.bottom / 2 } }

switch ($Action) {
    'select' { Set-StackSelected (-not (Test-Path $flag)) }
    'move' {
        $m = Get-Monitor
        if ($m.workspaces.focused -eq $Workspace) { return }
        $src = $m.workspaces.elements[$m.workspaces.focused]
        $dst = $m.workspaces.elements[$Workspace]

        $wholeStack = Test-Path $flag
        if ($wholeStack) {
            Set-StackSelected $false
        } elseif ($src.containers.elements[$src.containers.focused].windows.elements.Count -gt 1) {
            komorebic unstack
        }

        # the stack to join: whatever was focused on the destination workspace
        $targetId = $null
        if (-not $wholeStack -and $dst -and $dst.containers.elements.Count -gt 0) {
            $targetId = $dst.containers.elements[$dst.containers.focused].id
        }

        komorebic move-to-workspace $Workspace
        if (-not $targetId) { return }

        # wait for komorebi to finish the move and lay out the new tile
        $before = $dst.containers.elements.Count
        for ($i = 0; $i -lt 20; $i++) {
            $m = Get-Monitor
            $w = $m.workspaces.elements[$m.workspaces.focused]
            if ($m.workspaces.focused -eq $Workspace -and
                $w.containers.elements.Count -gt $before -and
                $w.latest_layout.Count -eq $w.containers.elements.Count) { break }
            Start-Sleep -Milliseconds 50
        }

        $ids = @($w.containers.elements.id)
        $t = [array]::IndexOf($ids, $targetId)
        if ($t -lt 0) { return }
        $me = Get-Center $w.latest_layout[$w.containers.focused]
        $to = Get-Center $w.latest_layout[$t]
        $dx = $to.X - $me.X; $dy = $to.Y - $me.Y
        $dir = [math]::Abs($dx) -ge [math]::Abs($dy) ? ($dx -gt 0 ? 'right' : 'left') : ($dy -gt 0 ? 'down' : 'up')
        komorebic stack $dir
    }
}
