# Lets the current (non-elevated) user toggle DisableLockWorkstation, so the
# Ctrl+Alt+L hotkey in keys.ahk can briefly re-enable locking, lock, and
# disable it again (keeping Win+L free).
#
# Run once from a normal shell; it elevates itself:
#   & "$HOME\dotfiles\windows\scripts\allow-lock-toggle.ps1"

param([string]$Sid)

# Write DisableLockWorkstation = 1 asking only for the rights granted below.
# Set-ItemProperty can't be used for this check: it asks for more access than
# that, so it fails even when keys.ahk can write the value.
function Test-LockToggleWritable {
    try {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey(
            'Software\Microsoft\Windows\CurrentVersion\Policies\System',
            [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
            [Security.AccessControl.RegistryRights]'QueryValues, SetValue')
        if (-not $key) { return $false }
        $key.SetValue('DisableLockWorkstation', 1, [Microsoft.Win32.RegistryValueKind]::DWord)
        $key.Close()
        $true
    } catch { $false }
}

if (-not $Sid) {
    if (Test-LockToggleWritable) {
        Write-Host 'OK: DisableLockWorkstation is already writable without admin.'
        return
    }
    # Not elevated yet: capture our own SID, then relaunch elevated with it.
    $Sid = ([Security.Principal.WindowsIdentity]::GetCurrent()).User.Value
    Start-Process pwsh -Verb RunAs -Wait -ArgumentList '-NoProfile', '-File', "`"$PSCommandPath`"", '-Sid', $Sid
    if (Test-LockToggleWritable) {
        Write-Host 'OK: DisableLockWorkstation is now writable without admin.'
    } else {
        Write-Host 'FAILED: still not writable without admin.'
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
