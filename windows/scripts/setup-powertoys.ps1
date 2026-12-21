# Link PowerToys' config files to the copies in ~\dotfiles\windows\powertoys.
# Run from PowerShell 7. Symlinks need developer mode (or admin); see
# admin_help in setup.txt for what to do without either.
#
# For each file below:
#   - not in the dotfiles yet: the current file is moved into the dotfiles
#     (that's how they got there in the first place)
#   - in the dotfiles: the current file is backed up as <name>.bak, replaced
#     with a link to the dotfiles copy
# PowerToys is stopped while this runs, and started again afterwards.
#
# Not linked, on purpose: FancyZones' applied-layouts.json (which layout each
# monitor + virtual desktop uses; it names this machine's monitor, so pick the
# layout once in the FancyZones editor instead) and app-zone-history.json
# (which zone each app was last in: changes all the time).
#
# Keyboard Manager\default.json runs scripts from this dotfiles folder by full
# path (C:\Users\andre\...). With a different home folder, fix those paths in
# Keyboard Manager's editor, or in the file.
$pt = "$env:LOCALAPPDATA\Microsoft\PowerToys"
$dot = "$HOME\dotfiles\windows\powertoys"
$files = @(
    'settings.json'                  # which modules are turned on
    'Keyboard Manager\default.json'  # remaps: zone focus, maximize toggle, desktops
    'FancyZones\settings.json'       # window switching, override snap, last known zone
    'FancyZones\custom-layouts.json' # the layouts drawn in the editor
    'FancyZones\layout-hotkeys.json' # Win+Ctrl+Alt+<n> layout shortcuts
)

$exe = Get-Process PowerToys -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Path
if (-not $exe) { $exe = "$HOME\scoop\apps\powertoys\current\PowerToys.exe" }
Get-Process PowerToys* -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 2

foreach ($f in $files) {
    $live = Join-Path $pt $f
    $repo = Join-Path $dot $f
    $item = Get-Item $live -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType -eq 'SymbolicLink' -and $item.Target -eq $repo) { "ok       $f"; continue }

    New-Item -ItemType Directory -Force (Split-Path $repo), (Split-Path $live) | Out-Null
    if (-not (Test-Path $repo)) {
        if (-not $item) { Write-Warning "skipped  $f (not in PowerToys or the dotfiles)"; continue }
        Move-Item $live $repo
        "saved    $f"
    } elseif ($item) {
        Move-Item $live "$live.bak" -Force
        "replaced $f (old one is $f.bak)"
    }
    New-Item -ItemType SymbolicLink -Path $live -Target $repo | Out-Null
}

if (Test-Path $exe) { Start-Process $exe }
