# Sets the Dell keyboard backlight timeout (a BIOS setting) to 1 minute, on
# battery and on AC. The default is 10s. Uses Dell's BIOS WMI interface, so no
# BIOS screen needed. Skips with a message on non-Dell machines (or ones
# without that interface), and warns rather than fails if the BIOS has an
# admin password set (SetAttribute would need it).
#
# setup.ps1 runs this in its admin block. Needs an admin shell on its own:
#   & "$HOME\dotfiles\windows\scripts\dell-keyboard-backlight.ps1"
#
# Allowed values: 5s, 10s, 15s, 30s, 1m, 5m, 15m, Never. If the light still
# goes off early after this, reboot once.

param([string]$Timeout = '1m')

$ns = 'root\dcim\sysman\biosattributes'
$interface = Get-CimInstance -Namespace $ns -ClassName BIOSAttributeInterface -ErrorAction SilentlyContinue
if (-not $interface) {
    'Skipped keyboard backlight timeout: no Dell BIOS WMI interface on this machine.'
    return
}

foreach ($name in 'KbdBacklightTimeoutAc', 'KbdBacklightTimeoutBatt') {
    $result = Invoke-CimMethod -InputObject $interface -MethodName SetAttribute -Arguments @{
        SecType        = [uint32]0   # 0 = no BIOS password
        SecHndCount    = [uint32]0
        SecHandle      = [byte[]]@()
        AttributeName  = $name
        AttributeValue = $Timeout
    }
    if ($result.Status -eq 0) {
        "$name = $Timeout"
    } else {
        Write-Warning "$name not set (status $($result.Status)). A BIOS admin password set? Change it in BIOS setup (F2) instead."
    }
}
