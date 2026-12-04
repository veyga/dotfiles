# i3-style stack handling for whkd.
#   stack.ps1 select     toggle "whole stack selected" (like i3's focus parent);
#                        the stack border turns yellow while selected
#   stack.ps1 move <n>   move to workspace <n> (0-based) and follow. Moves only
#                        the focused window, or the whole stack if selected.
#                        A single window joins the stack that was focused on
#                        the destination workspace instead of making a new tile.
#   stack.ps1 shift <dir> move left/right/up/down. From a stack, only the focused
#                        window moves, joining the neighbouring tile's stack;
#                        a single window, or the whole stack if selected, moves
#                        as a tile.
param([string]$Action, [string]$Target)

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

# Stack the focused (single-window) tile into the container $targetId, once
# workspace $Workspace has more than $before containers and is laid out.
function Join-Container([int]$Workspace, [int]$before, $targetId) {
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

switch ($Action) {
    'select' { Set-StackSelected (-not (Test-Path $flag)) }
    'shift' {
        $m = Get-Monitor
        $ws = $m.workspaces.elements[$m.workspaces.focused]
        $count = $ws.containers.elements[$ws.containers.focused].windows.elements.Count
        if (Test-Path $flag) {
            Set-StackSelected $false
            komorebic move $Target
            return
        }
        if ($count -le 1) { komorebic move $Target; return }

        # the nearest tile in that direction (komorebic stack <dir> from a stack
        # pulls the neighbour in, so unstack first and then join it)
        $me = Get-Center $ws.latest_layout[$ws.containers.focused]
        $best = $null; $bestDist = [double]::MaxValue
        for ($i = 0; $i -lt $ws.containers.elements.Count; $i++) {
            if ($i -eq $ws.containers.focused) { continue }
            $c = Get-Center $ws.latest_layout[$i]
            $dx = $c.X - $me.X; $dy = $c.Y - $me.Y
            $ok = switch ($Target) {
                'left'  { $dx -lt 0 -and [math]::Abs($dx) -ge [math]::Abs($dy) }
                'right' { $dx -gt 0 -and [math]::Abs($dx) -ge [math]::Abs($dy) }
                'up'    { $dy -lt 0 -and [math]::Abs($dy) -gt [math]::Abs($dx) }
                'down'  { $dy -gt 0 -and [math]::Abs($dy) -gt [math]::Abs($dx) }
            }
            $d = $dx * $dx + $dy * $dy
            if ($ok -and $d -lt $bestDist) { $best = $i; $bestDist = $d }
        }

        komorebic unstack
        if ($null -eq $best) { return }   # nothing there: leave it as its own tile
        Join-Container $m.workspaces.focused $ws.containers.elements.Count $ws.containers.elements[$best].id
    }
    'move' {
        $Workspace = [int]$Target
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
        Join-Container $Workspace $dst.containers.elements.Count $targetId
    }
}
