$vim  = (Get-Command vim -CommandType Application).Source   # full path to vim.exe
$exts = '.txt','.json','.md','.log','.yaml','.yml','.toml','.ini','.cfg','.csv','.xml'

# 1. Register a "vimfile" type that opens files with vim
$cmdKey = 'HKCU:\Software\Classes\vimfile\shell\open\command'
New-Item $cmdKey -Force | Out-Null
Set-ItemProperty $cmdKey -Name '(default)' -Value "`"$vim`" `"%1`""

foreach ($ext in $exts) {
    # 2. Map the extension to vimfile (per user, no admin needed)
    New-Item "HKCU:\Software\Classes\$ext" -Force | Out-Null
    Set-ItemProperty "HKCU:\Software\Classes\$ext" -Name '(default)' -Value 'vimfile'

    # 3. Remove the existing per-user choice (e.g. Notepad), which overrides step 2
    # $uc = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext\UserChoice"
    # if (Test-Path $uc) { Remove-Item $uc -Force -ErrorAction Continue }

    # 3. Remove the existing per-user choice (e.g. Notepad), which overrides step 2
    $fe = "HKCU\Software\Microsoft\Windows\CurrentVersion\Explorer\FileExts\$ext"
    foreach ($name in 'UserChoice', 'UserChoiceLatest') {   # newer Windows 11 builds also use UserChoiceLatest
        if (Test-Path "Registry::$fe\$name") {
            reg delete "$fe\$name" /f | Out-Null
            if ($LASTEXITCODE -ne 0) { Write-Warning "Couldn't remove $name for $ext" }
        }
    }
}
