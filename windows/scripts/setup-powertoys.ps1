# Hard-link PowerToys' config files to the copies in ~\dotfiles\windows\powertoys,
# so the dotfiles and %LOCALAPPDATA%\Microsoft\PowerToys are the same files.
# Run from PowerShell 7. Hard links need no admin or developer mode (unlike
# symlinks), but both sides must be on the same drive (C:).
#
#   setup-powertoys.ps1           link; where the two copies differ, the
#                                 dotfiles one wins (PowerToys' is kept as .bak)
#   setup-powertoys.ps1 -KeepLive link; where they differ, PowerToys' copy wins
#                                 (copied into the dotfiles first)
#
# Safe to re-run. Do re-run it after a git pull/checkout that changed these
# files, and now and then anyway: a hard link silently breaks when either side
# is replaced by a new file rather than written in place (git does that; some
# app saves do too). The output says which files were already linked.
# A file only in PowerToys is moved into the dotfiles; one only in the dotfiles
# is linked into PowerToys. PowerToys is stopped while this runs, then restarted.
#
# Not linked, on purpose: FancyZones' applied-layouts.json (which layout each
# monitor + virtual desktop uses; it names this machine's monitor, so pick the
# layout once in the FancyZones editor instead) and app-zone-history.json
# (which zone each app was last in: changes all the time).
#
# Keyboard Manager\default.json runs scripts from this dotfiles folder by full
# path (C:\Users\andre\...). With a different home folder, fix those paths in
# Keyboard Manager's editor, or in the file.
param([switch]$KeepLive)

$pt = "$env:LOCALAPPDATA\Microsoft\PowerToys"
$dot = "$HOME\dotfiles\windows\powertoys"
$files = @(
    'settings.json'                  # which modules are turned on
    'Keyboard Manager\default.json'  # remaps: zone focus, maximize toggle, desktops
    'FancyZones\settings.json'       # window switching, override snap, last known zone
    'FancyZones\custom-layouts.json' # the layouts drawn in the editor
    'FancyZones\layout-hotkeys.json' # Win+Ctrl+Alt+<n> layout shortcuts
)

# Whether $a and $b are hard links to the same file
function Test-SameFile([string]$a, [string]$b) {
    $names = fsutil hardlink list $a 2>$null
    if ($LASTEXITCODE -ne 0) { return $false }
    $b = (Resolve-Path $b).Path.Substring(2)   # fsutil prints paths without the drive
    [bool]($names | Where-Object { $_ -eq $b })
}

$exe = Get-Process PowerToys -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Path
if (-not $exe) { $exe = "$HOME\scoop\apps\powertoys\current\PowerToys.exe" }
Get-Process PowerToys* -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 2

foreach ($f in $files) {
    $live = Join-Path $pt $f
    $repo = Join-Path $dot $f
    New-Item -ItemType Directory -Force (Split-Path $repo), (Split-Path $live) | Out-Null
    $item = Get-Item $live -ErrorAction SilentlyContinue

    # A symlink (from an older version of this script): its target is the
    # dotfiles copy, so just remove the link itself.
    if ($item -and $item.LinkType -eq 'SymbolicLink') { Remove-Item $live; $item = $null }

    if (-not (Test-Path $repo)) {
        if (-not $item) { Write-Warning "skipped  $f (not in PowerToys or the dotfiles)"; continue }
        Move-Item $live $repo
        $item = $null
        $msg = "saved    $f (moved into the dotfiles)"
    } elseif ($item -and (Test-SameFile $live $repo)) {
        "ok       $f"; continue
    } elseif ($item -and (Get-FileHash $live).Hash -eq (Get-FileHash $repo).Hash) {
        Remove-Item $live
        $msg = "relinked $f (same contents)"
    } elseif ($item -and $KeepLive) {
        Copy-Item $live $repo -Force
        Remove-Item $live
        $msg = "relinked $f (kept PowerToys' copy)"
    } elseif ($item) {
        Move-Item $live "$live.bak" -Force
        $msg = "relinked $f (kept the dotfiles copy; PowerToys' is $f.bak)"
    } else {
        $msg = "linked   $f"
    }
    New-Item -ItemType HardLink -Path $live -Target $repo | Out-Null
    $msg
}

if (Test-Path $exe) { Start-Process $exe }
