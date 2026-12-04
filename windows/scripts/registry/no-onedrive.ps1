# Block OneDrive: no sync, no folder backup, no reinstall nagging.
# Uninstall it first:  winget uninstall Microsoft.OneDrive
#
# Run from an admin shell (HKLM policies need admin):
#   & "$HOME\dotfiles\windows\scripts\registry\no-onedrive.ps1"
# If the admin shell runs as a different account, add
#   -UserHive "Registry::HKEY_USERS\<your SID>"

param([string]$UserHive = 'HKCU:')
. "$PSScriptRoot\common.ps1"

Set-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive' DisableFileSyncNGSC 1

# Remove its startup entry in case it's still there.
Remove-RegValue "$UserHive\Software\Microsoft\Windows\CurrentVersion\Run" OneDrive
