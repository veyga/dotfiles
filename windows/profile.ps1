# profile.ps1 - PowerShell profile with bash-style `set -o vi`
# Load it from $PROFILE with:  . "$HOME\dotfiles\windows\profile.ps1"

if (-not (Get-Module -ListAvailable PSReadLine)) { return }
Import-Module PSReadLine

# --- vi mode -----------------------------------------------------------------
Set-PSReadLineOption -EditMode Vi

# Block cursor in normal mode, bar cursor in insert mode
# (escape codes work in Windows Terminal and inside psmux)
Set-PSReadLineOption -ViModeIndicator Script -ViModeChangeHandler {
    param($mode)
    if ($mode -eq 'Command') { Write-Host -NoNewline "`e[2 q" }
    else                     { Write-Host -NoNewline "`e[6 q" }
}

# --- bash-like keys in insert mode ------------------------------------------------
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+r' -Function ReverseSearchHistory
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+l' -Function ClearScreen
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+a' -Function BeginningOfLine
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+e' -Function EndOfLine
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+w' -Function BackwardDeleteWord
Set-PSReadLineKeyHandler -ViMode Insert -Chord 'Ctrl+u' -Function BackwardDeleteLine

# Up/Down search history for lines starting with what you've typed
Set-PSReadLineKeyHandler -ViMode Insert -Key UpArrow   -Function HistorySearchBackward
Set-PSReadLineKeyHandler -ViMode Insert -Key DownArrow -Function HistorySearchForward

# Tab completion like bash: complete as far as possible, then list options
Set-PSReadLineKeyHandler -ViMode Insert -Key Tab -Function Complete

# Optional: type "jk" quickly to leave insert mode
# Set-PSReadLineKeyHandler -ViMode Insert -Chord 'j,k' -Function ViCommandMode


fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression
