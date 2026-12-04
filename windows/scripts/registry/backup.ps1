# Export every registry key that setup.ps1 changes, so it can be put back.
# setup.ps1 runs this before touching the registry, and stops if it fails.
# No admin needed (it only reads). Each run makes a new folder:
#   & "$HOME\dotfiles\windows\scripts\registry\backup.ps1"
#   -> $HOME\registry-backups\<date>_<time>\
#
# The folder's README.txt has the commands to restore each key. A restore
# deletes the key, then imports the export: importing alone only puts the old
# values back, it doesn't remove values added since. Keys that didn't exist
# yet are restored by just deleting them. HKLM keys need an admin shell.
#
# Add a key here when a script in this folder starts writing to a new one.

param([string]$Root = "$HOME\registry-backups")

$cv = 'HKCU\Software\Microsoft\Windows\CurrentVersion'
$keys = @(
    "$cv\Policies\Explorer"                 # free-win-key
    "$cv\Policies\System"                   # free-win-key, allow-lock-toggle.ps1
    "$cv\Run"                               # no-onedrive, startup-and-unlock, setup.ps1
    "$cv\Explorer\StartupApproved\Run"      # startup-and-unlock, setup.ps1
    "$cv\Explorer\HideDesktopIcons"         # no-recycle-bin-desktop
    "$cv\ContentDeliveryManager"            # startup-and-unlock
    'HKLM\SOFTWARE\Policies\Microsoft\Edge'               # startup-and-unlock
    'HKLM\SOFTWARE\Policies\Microsoft\Dsh'                # startup-and-unlock
    'HKLM\SOFTWARE\Policies\Microsoft\Windows\OneDrive'   # no-onedrive
)

$dir = Join-Path $Root (Get-Date -Format 'yyyy-MM-dd_HHmmss')
New-Item -ItemType Directory -Force $dir | Out-Null

$readme = foreach ($key in $keys) {
    if (Test-Path "Registry::$key") {
        $file = Join-Path $dir (($key -replace '\\', '_') + '.reg')
        reg export $key $file /y | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "reg export $key failed (exit $LASTEXITCODE)" }
        "$key`r`n    reg delete `"$key`" /f; reg import `"$file`""
    } else {
        "$key (didn't exist)`r`n    reg delete `"$key`" /f"
    }
}
$header = "Registry backup from $(Get-Date). To restore a key, run its line (admin shell for HKLM):"
Set-Content (Join-Path $dir 'README.txt') (@($header, '') + $readme)
"backed up to $dir"
