# Save which apps sit in which komorebi container/stack on which workspace, and
# relaunch them there.
#   session.ps1 save      write session.json from the current layout (shows a toast)
#   session.ps1 restore   launch any missing apps into their saved containers
#
# Workspace rules match by exe, so they can't put one alacritty on 1 and another
# on 2. Instead, restore focuses each workspace and launches the apps into it,
# container by container in saved order. The first window of a container is
# launched as a new tile; the rest are launched with the workspace switched to
# "append" behaviour, so komorebi stacks them onto that tile.
# Restore skips windows that are already open, so it's safe to run more than
# once (an already-open window stays where it is rather than being moved).
# Floating windows and split sizes are not restored.
param([ValidateSet('save', 'restore')][string]$Action = 'restore')

$file = Join-Path $PSScriptRoot 'session.json'

# Browsers reuse their running process, so they need a flag to open a window.
$launchArgs = @{
    'chrome.exe'  = '--new-window'
    'msedge.exe'  = '--new-window'
    'firefox.exe' = '-new-window'
    'brave.exe'   = '--new-window'
}

Add-Type -Namespace Win32 -Name User32 -MemberDefinition @'
[DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
'@

# pwsh 7 can't load WinRT types, so hand the toast to Windows PowerShell, using
# its registered AppUserModelID so Windows accepts the notification.
function Show-Toast([string]$title, [string]$text) {
    $t = [Security.SecurityElement]::Escape($title) -replace "'", "''"
    $b = [Security.SecurityElement]::Escape($text) -replace "'", "''"
    $script = @"
`$ProgressPreference = 'SilentlyContinue'
[void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
[void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
`$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
`$xml.LoadXml('<toast><visual><binding template="ToastGeneric"><text>$t</text><text>$b</text></binding></visual></toast>')
`$app = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier(`$app).Show([Windows.UI.Notifications.ToastNotification]::new(`$xml))
"@
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($script))
    powershell.exe -NoProfile -NonInteractive -EncodedCommand $encoded 2>$null | Out-Null
}

function Get-KomorebiState {
    $json = komorebic state 2>$null
    if ($LASTEXITCODE -ne 0 -or -not $json) { return $null }
    $json | ConvertFrom-Json -Depth 80
}

# Tiled containers (plus the monocle one) of a workspace, in layout order.
function Get-Containers($workspace) {
    @($workspace.containers.elements) + @($workspace.monocle_container) | Where-Object { $_ }
}

# Every tiled or monocle window, tagged with its monitor and workspace index.
function Get-ManagedWindows($state) {
    $mi = 0
    foreach ($m in $state.monitors.elements) {
        $wi = 0
        foreach ($w in $m.workspaces.elements) {
            foreach ($c in Get-Containers $w) {
                foreach ($win in $c.windows.elements) {
                    [pscustomobject]@{ Monitor = $mi; Workspace = $wi; Exe = $win.exe; Hwnd = $win.hwnd }
                }
            }
            $wi++
        }
        $mi++
    }
}

function Get-ExePath([long]$hwnd) {
    $procId = [uint32]0
    [void][Win32.User32]::GetWindowThreadProcessId([IntPtr]$hwnd, [ref]$procId)
    (Get-Process -Id $procId -ErrorAction SilentlyContinue).Path
}

# Paths are saved with the home folder as "~" so session.json isn't tied to one
# user name; restore expands it again.
function ConvertTo-HomeAlias([string]$path) {
    $homeDir = $HOME.TrimEnd('\')
    if ($path.StartsWith("$homeDir\", [StringComparison]::OrdinalIgnoreCase)) {
        return '~' + $path.Substring($homeDir.Length)
    }
    $path
}

function Expand-HomeAlias([string]$path) {
    if ($path -eq '~' -or $path.StartsWith('~\') -or $path.StartsWith('~/')) {
        return $HOME.TrimEnd('\') + $path.Substring(1)
    }
    $path
}

function Save-Session {
    $state = Get-KomorebiState
    if (-not $state) { Show-Toast 'komorebi session' 'Not saved: komorebi is not running'; throw 'komorebi is not running' }

    $workspaces = [Collections.Generic.List[object]]::new()
    $mi = 0
    foreach ($m in $state.monitors.elements) {
        $wi = 0
        foreach ($w in $m.workspaces.elements) {
            $containers = foreach ($c in Get-Containers $w) {
                $windows = foreach ($win in $c.windows.elements) {
                    $path = Get-ExePath $win.hwnd
                    if (-not $path) { Write-Warning "skipping $($win.exe): can't find its path"; continue }
                    [ordered]@{ exe = $win.exe; path = ConvertTo-HomeAlias $path }
                }
                if ($windows) {
                    [ordered]@{ focused = [int]$c.windows.focused; windows = @($windows) }
                }
            }
            if ($containers) {
                $workspaces.Add([ordered]@{ monitor = $mi; workspace = $wi; containers = @($containers) })
            }
            $wi++
        }
        $mi++
    }

    # LF endings, to match the rest of the repo (Set-Content would write CRLF).
    $json = (ConvertTo-Json @($workspaces) -Depth 10) -replace "`r`n", "`n"
    [IO.File]::WriteAllText($file, "$json`n")

    $nWindows = 0; $nContainers = 0
    foreach ($ws in $workspaces) {
        foreach ($c in $ws.containers) {
            $nContainers++; $nWindows += $c.windows.Count
            "$($ws.monitor)/$($ws.workspace)  [$(($c.windows | ForEach-Object exe) -join ', ')]"
        }
    }
    $summary = "$nWindows windows in $nContainers containers on $($workspaces.Count) workspaces"
    "saved $summary to $file"
    Show-Toast 'komorebi session saved' $summary
}

# The focused workspace's new-window behaviour: Create (new tile) or Append (stack).
function Get-ContainerBehaviour {
    $state = Get-KomorebiState
    $m = $state.monitors.elements[$state.monitors.focused]
    $w = $m.workspaces.elements[$m.workspaces.focused]
    if ($w.window_container_behaviour) { $w.window_container_behaviour } else { $state.new_window_behaviour }
}

function Set-ContainerBehaviour([string]$behaviour) {
    if ((Get-ContainerBehaviour) -ne $behaviour) {
        komorebic toggle-workspace-window-container-behaviour | Out-Null
    }
}

# Launch an app and wait for komorebi to manage its new window, so the next
# launch happens with that window focused.
function Start-App($app) {
    $before = @(Get-ManagedWindows (Get-KomorebiState) | ForEach-Object Hwnd)
    $argList = $launchArgs[$app.exe]
    $path = Expand-HomeAlias $app.path
    if ($argList) { Start-Process $path -ArgumentList $argList }
    else { Start-Process $path }

    $deadline = (Get-Date).AddSeconds(20)
    do {
        Start-Sleep -Milliseconds 300
        $new = @(Get-ManagedWindows (Get-KomorebiState) | Where-Object {
            $_.Exe -eq $app.exe -and $_.Hwnd -notin $before
        })
    } until ($new.Count -or (Get-Date) -gt $deadline)
    if (-not $new.Count) { Write-Warning "$($app.exe) opened no window in 20s"; return $false }
    $true
}

function Restore-Session {
    if (-not (Test-Path $file)) { throw "no saved session: run '$PSCommandPath save' first" }
    $workspaces = Get-Content $file -Raw | ConvertFrom-Json
    if (@($workspaces)[0].PSObject.Properties.Name -notcontains 'containers') {
        throw "session.json is in the old format: save it again with win + ctrl + s"
    }

    # At login this runs alongside komorebi's own autostart, so wait for it.
    $deadline = (Get-Date).AddSeconds(60)
    while (-not ($state = Get-KomorebiState)) {
        if ((Get-Date) -gt $deadline) { throw 'komorebi did not start' }
        Start-Sleep -Milliseconds 500
    }

    foreach ($ws in $workspaces) {
        komorebic focus-monitor-workspace $ws.monitor $ws.workspace | Out-Null
        $original = Get-ContainerBehaviour

        # Windows already open here (e.g. browser session restore) count toward
        # the saved ones, so they aren't opened twice.
        $existing = [Collections.Generic.List[object]]::new()
        Get-ManagedWindows (Get-KomorebiState) |
            Where-Object { $_.Monitor -eq $ws.monitor -and $_.Workspace -eq $ws.workspace } |
            ForEach-Object { $existing.Add($_) }

        try {
            foreach ($c in $ws.containers) {
                # Only stack onto the first window if we launched it, since only
                # then do we know it's the focused container.
                $stackable = $false
                for ($i = 0; $i -lt $c.windows.Count; $i++) {
                    $app = $c.windows[$i]
                    $match = $existing | Where-Object Exe -eq $app.exe | Select-Object -First 1
                    if ($match) { [void]$existing.Remove($match); continue }

                    Set-ContainerBehaviour ($(if ($i -gt 0 -and $stackable) { 'Append' } else { 'Create' }))
                    $launched = Start-App $app
                    if ($i -eq 0) { $stackable = $launched }
                }
                if ($stackable -and $c.windows.Count -gt 1) {
                    komorebic focus-stack-window $c.focused | Out-Null
                }
            }
        }
        finally {
            Set-ContainerBehaviour $original
        }
    }

    komorebic focus-monitor-workspace 0 0 | Out-Null
}

if ($Action -eq 'save') { Save-Session } else { Restore-Session }
