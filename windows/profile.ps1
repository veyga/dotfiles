# profile.ps1 - PowerShell profile with bash-style `set -o vi`
# Load it from $PROFILE with:  . "$HOME\dotfiles\windows\profile.ps1"

# --- start new shells in $HOME ------------------------------------------------
Set-Location $HOME

# --- prompt (port of the bash PS1) -------------------------------------------
#   ╭─ ~/some/dir
#   ╰─
function prompt {
    $path = $PWD.ProviderPath
    if ($path -eq $HOME) {
        $path = '~'
    } elseif ($path.StartsWith("$HOME\", [StringComparison]::OrdinalIgnoreCase)) {
        $path = '~' + $path.Substring($HOME.Length)
    }
    # `e[6 q = bar cursor: each new line starts in vi insert mode, but the
    # ViModeChangeHandler only fires on a change, so set it here too.
    "`e[6 q`n`e[01;95m╭─ $path`n╰─`e[0m "
}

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

# Tab completion: show a menu of options; Tab/Shift+Tab (or arrows) cycle, Enter accepts
Set-PSReadLineKeyHandler -ViMode Insert -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -ViMode Insert -Key Shift+Tab -Function MenuComplete

# Optional: type "jk" quickly to leave insert mode
# Set-PSReadLineKeyHandler -ViMode Insert -Chord 'j,k' -Function ViCommandMode


# Inside psmux/tmux, advertise tmux to programs like nvim (fallback in case
# psmux doesn't apply `default-terminal` from .psmux.conf)
if ($env:TMUX -and $env:TERM -notlike 'tmux*' -and $env:TERM -notlike 'screen*') {
    $env:TERM = 'tmux-256color'
}

# uv-managed Python (`uv python install`) and tools (`uv tool install`).
# Scoop's uv sets UV_PYTHON_BIN_DIR / UV_TOOL_BIN_DIR (under scoop\persist\uv);
# otherwise uv uses ~\.local\bin. Each is skipped if the folder doesn't exist yet.
foreach ($uvBin in @($env:UV_PYTHON_BIN_DIR, $env:UV_TOOL_BIN_DIR, "$HOME\.local\bin")) {
    if ($uvBin -and (Test-Path $uvBin) -and (($env:PATH -split ';') -notcontains $uvBin)) {
        $env:PATH = "$uvBin;$env:PATH"
    }
}

# zvm-managed zig: nvim-treesitter uses it as the C compiler for parsers
$zvmBin = "$HOME\.zvm\bin"
if ((Test-Path $zvmBin) -and (($env:PATH -split ';') -notcontains $zvmBin)) {
    $env:PATH = "$zvmBin;$env:PATH"
}

fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression

# Like scripts/kittyfont: `alacrittyfont 14` sets this machine's Alacritty font
# size. alacritty.toml imports the (git-ignored) file and live-reloads it.
function alacrittyfont {
    param([Parameter(Mandatory)][double]$Size)
    $file = "$HOME\dotfiles\windows\alacritty-device-specific.toml"
    # Always write a float ("14.0"): font.size is a float in Alacritty's config.
    $value = $Size.ToString('0.0##', [Globalization.CultureInfo]::InvariantCulture)
    Set-Content -Path $file -Value "[font]`nsize = $value"
}
