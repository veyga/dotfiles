# Stop things from opening on sign-in/unlock: Edge's autostart, and the lock
# screen widgets / Spotlight overlay that open Edge when clicked.
#
# Run from an admin shell (HKLM policies need admin):
#   & "$HOME\dotfiles\windows\scripts\registry\startup-and-unlock.ps1"
# If the admin shell runs as a different account, add
#   -UserHive "Registry::HKEY_USERS\<your SID>"

param([string]$UserHive = 'HKCU:')
. "$PSScriptRoot\common.ps1"

$cv = "$UserHive\Software\Microsoft\Windows\CurrentVersion"

# Edge policies: no startup boost, no running in the background after closing.
# Policies also stop Edge from re-adding itself to the Run key below.
$edge = 'HKLM:\SOFTWARE\Policies\Microsoft\Edge'
Set-RegValue $edge StartupBoostEnabled 0
Set-RegValue $edge BackgroundModeEnabled 0

# Edge's per-user autostart entry ("Open Edge on Windows startup"). Edge
# re-adds that Run value (seen 2026-12: back, launching on every sign-in), so
# deleting it isn't enough. Also mark it disabled, like Task Manager's Startup
# apps toggle (03 = disabled): Windows skips it even when Edge rewrites the
# Run value, as long as the name is the same. The name ends in a per-profile
# hash: the one seen on this machine, plus any in the Run key now.
$names = @('MicrosoftEdgeAutoLaunch_19A0A5D68E648AB4E819CDBCFEA90B00')
$run = Get-ItemProperty "$cv\Run" -ErrorAction SilentlyContinue
if ($run) { $names += @($run.PSObject.Properties.Name) -like 'MicrosoftEdgeAutoLaunch_*' }
foreach ($name in $names | Sort-Object -Unique) {
    Remove-RegValue "$cv\Run" $name
    Set-RegValue "$cv\Explorer\StartupApproved\Run" $name ([byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0)) Binary
}

# Lock screen widgets (weather card): clicking the lock screen to dismiss it
# hits the card, which opens MSN in Edge after unlocking. This was the actual
# culprit (Edge launched with source=Windows.Widgets&ocid=widgetonlockscreen).
# Same as Settings > Personalization > Lock screen > widgets: None.
Set-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Dsh' DisableWidgetsOnLockScreen 1

# Windows Spotlight lock screen: the "learn about this picture" / tips overlay
# opens Edge when clicked while unlocking. Turn off the overlay and its content.
$cdm = "$cv\ContentDeliveryManager"
Set-RegValue $cdm RotatingLockScreenOverlayEnabled 0
Set-RegValue $cdm 'SubscribedContent-338387Enabled' 0
