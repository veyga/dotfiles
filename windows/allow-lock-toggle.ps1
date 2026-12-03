# Lets the current (non-elevated) user toggle DisableLockWorkstation, so the
# Ctrl+Alt+L hotkey in keys.ahk can briefly re-enable locking, lock, and
# disable it again (keeping Win+L free).
#
# Run once from a normal shell; it elevates itself:
#   & "$HOME\dotfiles\windows\allow-lock-toggle.ps1"

param([string]$Sid)

if (-not $Sid) {
    # Not elevated yet: capture our own SID, then relaunch elevated with it.
    $Sid = ([Security.Principal.WindowsIdentity]::GetCurrent()).User.Value
    Start-Process pwsh -Verb RunAs -Wait -ArgumentList '-NoProfile', '-File', "`"$PSCommandPath`"", '-Sid', $Sid
    try {
        Set-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Policies\System `
            -Name DisableLockWorkstation -Value 1 -Type DWord -ErrorAction Stop
        Write-Host 'OK: DisableLockWorkstation is now writable without admin.'
    } catch {
        Write-Host "FAILED: still not writable ($_)"
    }
    return
}

# Elevated part
try {
    $path = "Registry::HKEY_USERS\$Sid\Software\Microsoft\Windows\CurrentVersion\Policies\System"
    if (-not (Test-Path $path)) { New-Item -Path $path -Force | Out-Null }
    $acl  = Get-Acl $path
    $who  = New-Object System.Security.Principal.SecurityIdentifier($Sid)
    $rule = New-Object System.Security.AccessControl.RegistryAccessRule($who, 'QueryValues,SetValue', 'Allow')
    $acl.AddAccessRule($rule)
    Set-Acl -Path $path -AclObject $acl
    Write-Host 'Permission added.'
} catch {
    Write-Host "Error: $_"
    Read-Host 'Press Enter to close'
}
