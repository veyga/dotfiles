# Hide the Recycle Bin icon from the desktop (same as unticking it in
# Settings > Personalization > Themes > Desktop icon settings). It's still
# openable via shell:RecycleBinFolder in Explorer / Win+R.
#
# No admin needed. Restart Explorer or press F5 on the desktop afterwards:
#   & "$HOME\dotfiles\windows\scripts\registry\no-recycle-bin-desktop.ps1"

param([string]$UserHive = 'HKCU:')
. "$PSScriptRoot\common.ps1"

$icons = "$UserHive\Software\Microsoft\Windows\CurrentVersion\Explorer\HideDesktopIcons"
foreach ($view in 'NewStartPanel', 'ClassicStartMenu') {
    Set-RegValue "$icons\$view" '{645FF040-5081-101B-9F08-00AA002F954E}' 1
}
