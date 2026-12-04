# Turn off Explorer's Win+<key> shortcuts, and stop Win+L from locking the
# screen (this disables locking entirely; keys.ahk's Ctrl+Alt+L locks instead).
#
# These are in HKCU, but under Policies, which ordinary users can't write to,
# so run it from an admin shell, then sign out and back in:
#   & "$HOME\dotfiles\windows\scripts\registry\free-win-key.ps1"
# If the admin shell runs as a different account, point it at your own hive
# (setup.ps1 does this):
#   -UserHive "Registry::HKEY_USERS\<your SID>"

param([string]$UserHive = 'HKCU:')
. "$PSScriptRoot\common.ps1"

$policies = "$UserHive\Software\Microsoft\Windows\CurrentVersion\Policies"
Set-RegValue "$policies\Explorer" NoWinKeys 1
Set-RegValue "$policies\System" DisableLockWorkstation 1
