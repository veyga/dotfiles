# One-time GlazeWM + Zebar setup, replacing komorebi + whkd. Run from
# PowerShell 7 (no admin needed).
# Expects:
#   ~\dotfiles\windows\glazewm\config.yaml
#
# Switching back to komorebi: delete the GlazeWM.lnk this puts in the Startup
# folder, run `glazewm command wm-exit`, then run setup-komorebi.ps1 again (it
# re-creates komorebi's autostart and startup shortcuts).
$dot = "$HOME\dotfiles\windows"
$startup = [Environment]::GetFolderPath('Startup')

# GlazeWM and Zebar live in Scoop's "extras" bucket
scoop bucket add extras
scoop install glazewm zebar

# Point GlazeWM straight at the dotfiles config (no symlink needed)
[Environment]::SetEnvironmentVariable('GLAZEWM_CONFIG_PATH', "$dot\glazewm\config.yaml", 'User')
$env:GLAZEWM_CONFIG_PATH = "$dot\glazewm\config.yaml"

# --- turn komorebi off ------------------------------------------------------
# Its config and scripts stay in the dotfiles; only autostart is removed.
if (Get-Command komorebic -ErrorAction SilentlyContinue) {
    komorebic disable-autostart          # removes Startup\komorebi.lnk
    komorebic stop --whkd --bar          # restores every window it was managing
}
# The bar's Bluetooth updater and the session restore only make sense with
# komorebi running (setup-komorebi.ps1 re-creates both shortcuts).
Remove-Item "$startup\komorebi-bluetooth.lnk", "$startup\komorebi-session.lnk" -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
    Where-Object CommandLine -Match 'komorebi\\bluetooth\.ps1' |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force }

# --- start GlazeWM at login, and start it now --------------------------------
# The window manager is the top-level glazewm.exe (cli\glazewm.exe, which scoop
# shims as `glazewm`, is only the command-line client). Through scoop's
# "current" folder so it keeps working after `scoop update glazewm`.
$exe = "$(scoop prefix glazewm)\glazewm.exe"
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut("$startup\GlazeWM.lnk")
$lnk.TargetPath = $exe
$lnk.Arguments = 'start'
$lnk.Save()
Start-Process $exe 'start'   # starts Zebar too (startup_commands in config.yaml)
