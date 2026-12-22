# Start focus-border.ps1 (pink border on the focused window) now and at every
# login, through a shortcut in the Startup folder. Uses the focus-border.ps1
# next to this file, so keep the two together; re-run this if they move.
#   powershell -ExecutionPolicy Bypass -File init-focus-border.ps1
$ErrorActionPreference = 'Stop'

$script = Join-Path $PSScriptRoot 'focus-border.ps1'
if (-not (Test-Path $script)) { throw "Not found: $script" }

$path = Join-Path ([Environment]::GetFolderPath('Startup')) 'focus-border.lnk'
$lnk = (New-Object -ComObject WScript.Shell).CreateShortcut($path)
$lnk.TargetPath = "$env:WINDIR\System32\conhost.exe"
$lnk.Arguments = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$script`""
$lnk.Save()
"shortcut $path"

Invoke-Item $path   # a second copy exits by itself

# The first start compiles, so give it a few seconds
foreach ($i in 1..10) {
    Start-Sleep 1
    $running = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe'" |
        Where-Object CommandLine -Match '-File .*\\focus-border\.ps1'
    if ($running -and $i -ge 3) { 'running  focus-border.ps1'; return }
}
Write-Warning "focus-border.ps1 isn't running. To see why: powershell -NoProfile -ExecutionPolicy Bypass -File `"$script`""
