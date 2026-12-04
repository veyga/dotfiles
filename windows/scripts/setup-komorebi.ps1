# One-time komorebi + whkd setup. Run from PowerShell 7 (no admin needed).
# # Expects:
# #   ~\dotfiles\windows\komorebi\komorebi.json
# #   ~\dotfiles\windows\whkd\whkdrc
#
$dot = "$HOME\dotfiles\windows"

# komorebi and whkd live in Scoop's "extras" bucket
scoop bucket add extras
scoop install komorebi whkd

# Point komorebi and whkd straight at the dotfiles folders (no symlinks needed)
[Environment]::SetEnvironmentVariable("KOMOREBI_CONFIG_HOME", "$dot\komorebi", "User")
[Environment]::SetEnvironmentVariable("WHKD_CONFIG_HOME", "$dot\whkd", "User")
$env:KOMOREBI_CONFIG_HOME = "$dot\komorebi"
$env:WHKD_CONFIG_HOME     = "$dot\whkd"

# Community rules for apps that misbehave when tiled (writes applications.json)
komorebic fetch-app-specific-configuration

# At login, keep the bar's Bluetooth icon in step with the connection state.
# It also writes komorebi.bar.json (gitignored) from komorebi.bar.base.json,
# so start it now, before the bar, and wait for the file to appear.
# Windows PowerShell, not pwsh: it reads the radio's state through WinRT.
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut(
    "$([Environment]::GetFolderPath('Startup'))\komorebi-bluetooth.lnk")
$lnk.TargetPath = "$env:WINDIR\System32\WindowsPowerShell\v1.0\powershell.exe"
$lnk.Arguments = "-NoProfile -WindowStyle Hidden -File `"$dot\komorebi\bluetooth.ps1`""
$lnk.WindowStyle = 7   # minimized
$lnk.Save()
Start-Process $lnk.TargetPath $lnk.Arguments -WindowStyle Hidden
while (-not (Test-Path "$dot\komorebi\komorebi.bar.json")) { Start-Sleep 1 }

# Start at login, and start now
komorebic enable-autostart --whkd --bar
komorebic start --whkd --bar

# At login, relaunch the apps saved with win + ctrl + s into their workspaces
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut(
    "$([Environment]::GetFolderPath('Startup'))\komorebi-session.lnk")
$lnk.TargetPath = (Get-Command pwsh).Source
$lnk.Arguments = "-NoProfile -WindowStyle Hidden -File `"$dot\komorebi\session.ps1`" restore"
$lnk.WindowStyle = 7   # minimized
$lnk.Save()
