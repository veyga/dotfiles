# UNTESTED. An attempt to clean up setup.txt: this would replace its winget
# and registry commands (copilot/onedrive removal, winget installs, the .reg
# imports, the browser autostart block). Scoop installs, symlinks and Settings
# UI steps are still done by hand from setup.txt.
#
# Run from a normal (not admin) shell; it asks for admin once, for the parts
# that need it. Works in Windows PowerShell 5.1 too, since PowerShell 7 is one
# of the things it installs:
#   & "$HOME\dotfiles\windows\setup.ps1"
#
# Safe to re-run: installed packages are skipped, and the registry imports
# just set the same values again.

$ErrorActionPreference = 'Stop'
$dot = "$HOME\dotfiles\windows"

function Write-Step([string]$text) { Write-Host "`n== $text" -ForegroundColor Cyan }

# ---------------------------------------------------------------- winget

function Test-WingetPackage([string]$id) {
    winget list --exact --id $id --accept-source-agreements *> $null
    $LASTEXITCODE -eq 0
}

function Install-WingetPackage([string]$id) {
    if (Test-WingetPackage $id) { "already installed: $id"; return }
    winget install --exact --id $id --accept-package-agreements --accept-source-agreements
    if ($LASTEXITCODE -ne 0) { Write-Warning "winget install $id failed (exit $LASTEXITCODE)" }
}

function Uninstall-WingetPackage([string]$id) {
    if (-not (Test-WingetPackage $id)) { "not installed: $id"; return }
    winget uninstall --exact --id $id
    if ($LASTEXITCODE -ne 0) { Write-Warning "winget uninstall $id failed (exit $LASTEXITCODE)" }
}

Write-Step 'Remove Copilot'
Get-Process copilotapp, copilotapphost -ErrorAction SilentlyContinue | Stop-Process -Force
# Installed for all users, so this one shows its own UAC prompt.
Uninstall-WingetPackage 'ARP\Machine\X86\Microsoft Copilot'
Uninstall-WingetPackage 'Microsoft.365Copilot'
if (Test-WingetPackage 'ARP\Machine\X86\Microsoft Copilot') {
    # Fallback from setup.txt, without hard-coding the version folder.
    $setup = Get-ChildItem "${env:ProgramFiles(x86)}\Microsoft\Copilot\Application\*\Installer\copilot_setup.exe" -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($setup) {
        Start-Process $setup.FullName -Verb RunAs -Wait -ArgumentList '--uninstall', '--system-level', '--force-uninstall'
    }
}

Write-Step 'Remove OneDrive'
Uninstall-WingetPackage 'Microsoft.OneDrive'

Write-Step 'Install apps'
foreach ($id in 'Google.Chrome', 'GitHub.cli', 'Microsoft.PowerShell', 'Mozilla.Firefox.DeveloperEdition') {
    Install-WingetPackage $id
}

# ---------------------------------------------------------------- registry

Write-Step 'Registry: current user (no admin)'
reg import "$dot\no-recycle-bin-desktop.reg"

# Browsers add themselves to the Run key. Mark each disabled like Task
# Manager's Startup apps toggle, so it stays off even if the browser re-adds
# the entry. Re-run this script after installing a browser.
$run = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$approved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
if (-not (Test-Path $approved)) { New-Item $approved -Force | Out-Null }
(Get-ItemProperty $run).PSObject.Properties |
    Where-Object { $_.Name -notlike 'PS*' -and $_.Value -match 'firefox|chrome|msedge' } |
    ForEach-Object {
        Set-ItemProperty $approved -Name $_.Name -Type Binary -Value ([byte[]](3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))
        Remove-ItemProperty $run -Name $_.Name
        "disabled autostart: $($_.Name)"
    }

Write-Step 'Registry: admin (one UAC prompt)'
# These files write HKLM policies, or HKCU keys under Policies that a normal
# user can't write. The elevated shell may run as a different (admin)
# account, where HKEY_CURRENT_USER would be that account's, so point the HKCU
# parts at this user's SID instead (the workaround from setup.txt).
$sid = ([Security.Principal.WindowsIdentity]::GetCurrent()).User.Value
$tmp = Join-Path ([IO.Path]::GetTempPath()) 'dotfiles-setup'
New-Item -ItemType Directory -Force $tmp | Out-Null

$adminFiles = 'startup-and-unlock.reg', 'free-win-key.reg', 'no-onedrive.reg'
$imports = foreach ($name in $adminFiles) {
    $out = Join-Path $tmp $name
    (Get-Content "$dot\$name") -replace 'HKEY_CURRENT_USER', "HKEY_USERS\$sid" |
        Set-Content $out -Encoding Unicode
    "reg import '$out'"
}
$shell = (Get-Process -Id $PID).Path   # pwsh or powershell, whichever runs this
$command = ($imports -join '; ') + '; Start-Sleep 3'
Start-Process $shell -Verb RunAs -Wait -ArgumentList '-NoProfile', '-Command', $command

# Lets keys.ahk toggle DisableLockWorkstation without admin (Ctrl+Alt+L lock).
# It elevates itself (a second UAC prompt) unless that's already been done.
& "$dot\allow-lock-toggle.ps1"

Remove-Item $tmp -Recurse -Force

Write-Step 'Check'
reg query 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\Explorer' /v NoWinKeys
reg query 'HKCU\Software\Microsoft\Windows\CurrentVersion\Policies\System' /v DisableLockWorkstation

Write-Step 'Restart Explorer to apply'
Stop-Process -Name explorer -Force   # it restarts itself
"Done. Sign out and back in for the Win key change (free-win-key.reg)."
