# setup-filetypes-vim.ps1
# Makes vim the default program for common text file types (per user, no admin needed).
# Safe to re-run.

$ErrorActionPreference = 'Stop. $PROFILE'

$vim  = (Get-Command vim -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $vim) { throw "vim not found on PATH. Install it (winget install vim.vim) and add its folder to PATH." }

$exts = '.txt','.json','.md','.log','.yaml','.yml','.toml','.ini','.cfg','.csv','.xml'

# Removes the hash-protected UserChoice key (and UserChoiceLatest on newer Windows 11)
# so Windows falls back to the HKCU\Software\Classes mapping below.
function Remove-UserChoice([string]$ext) {
    foreach ($name in 'UserChoice', 'UserChoiceLatest') {
        $sub = "Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext\$name"
        if (-not (Test-Path "HKCU:\$sub")) { continue }

        try {
            # Take out the Deny rule that blocks deletion (we own the key, so we can change its permissions)
            $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($sub,
                [Microsoft.Win32.RegistryKeyPermissionCheck]::ReadWriteSubTree,
                [System.Security.AccessControl.RegistryRights]::ChangePermissions -bor
                [System.Security.AccessControl.RegistryRights]::ReadPermissions)
            if ($key) {
                $acl = $key.GetAccessControl()
                $acl.Access | Where-Object AccessControlType -eq 'Deny' |
                    ForEach-Object { [void]$acl.RemoveAccessRule($_) }
                $key.SetAccessControl($acl)
                $key.Close()
            }
        } catch {
            Write-Warning "Couldn't change permissions on $name for ${ext}: $($_.Exception.Message)"
        }

        reg delete "HKCU\$sub" /f 2>$null | Out-Null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Removed $name for $ext"
        } else {
            Write-Warning "Still blocked: $name for $ext (likely the UCPD driver; see SetUserFTA or disabling UCPD)"
        }
    }
}

# 1. Register a "vimfile" type that opens files with vim
$cmdKey = 'HKCU:\Software\Classes\vimfile\shell\open\command'
New-Item $cmdKey -Force | Out-Null
Set-ItemProperty $cmdKey -Name '(default)' -Value "`"$vim`" `"%1`""

foreach ($ext in $exts) {
    # 2. Map the extension to vimfile
    New-Item "HKCU:\Software\Classes\$ext" -Force | Out-Null
    Set-ItemProperty "HKCU:\Software\Classes\$ext" -Name '(default)' -Value 'vimfile'

    # 3. Remove the existing per-user choice (e.g. Notepad), which overrides step 2
    Remove-UserChoice $ext
}

# 4. Open console programs (like vim) in Windows Terminal instead of the old console window
$k = 'HKCU:\Console\%%Startup'
New-Item $k -Force | Out-Null
Set-ItemProperty $k -Name DelegationConsole  -Value '{2EACA947-7F5F-4CFA-BA87-8F7FBEEFBE69}'
Set-ItemProperty $k -Name DelegationTerminal -Value '{E12CFF52-A866-4C77-9A90-F570A7AA2C6B}'

# 5. Report what's left
Write-Host "`nRemaining protected choices:"
$left = $exts | Where-Object {
    $fe = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$_"
    (Test-Path "$fe\UserChoice") -or (Test-Path "$fe\UserChoiceLatest")
}
if ($left) { $left | ForEach-Object { "  $_" } } else { "  none" }

# Restart Explorer so it picks up the changes
Stop-Process -Name explorer -Force
