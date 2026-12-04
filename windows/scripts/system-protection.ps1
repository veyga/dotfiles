# Turns on System Protection (System Restore) for C:, caps its disk space at
# 5%, and makes a restore point. setup.ps1 runs this in its admin block,
# before the registry changes, so the restore point is taken before them.
#
# Needs an admin shell:
#   & "$HOME\dotfiles\windows\scripts\system-protection.ps1"
#
# Safe to re-run. Windows makes at most one restore point a day this way; on
# a re-run within 24h, Checkpoint-Computer only prints a warning.
#
# Check or change it by hand: Win+R, SystemPropertiesProtection.

$ErrorActionPreference = 'Stop'

Enable-ComputerRestore -Drive 'C:\'
vssadmin resize shadowstorage /on=C: /for=C: /maxsize=5% | Out-Null
if ($LASTEXITCODE -ne 0) { throw "vssadmin resize shadowstorage failed (exit $LASTEXITCODE)" }
Checkpoint-Computer -Description 'dotfiles setup' -RestorePointType MODIFY_SETTINGS
'System Protection on for C: (max 5% of the drive)'
