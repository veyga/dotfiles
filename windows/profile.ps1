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

# PATH entries this profile adds on top of the registry PATH. A function so
# Update-SessionEnv can re-add them after rebuilding PATH from the registry.
#  - uv-managed Python (`uv python install`) and tools (`uv tool install`).
#    Scoop's uv sets UV_PYTHON_BIN_DIR / UV_TOOL_BIN_DIR (under scoop\persist\uv);
#    otherwise uv uses ~\.local\bin.
#  - zvm-managed zig: nvim-treesitter uses it as the C compiler for parsers.
# Each is skipped if the folder doesn't exist yet.
function Add-ProfilePaths {
    foreach ($dir in @($env:UV_PYTHON_BIN_DIR, $env:UV_TOOL_BIN_DIR, "$HOME\.local\bin", "$HOME\.zvm\bin")) {
        if ($dir -and (Test-Path $dir) -and (($env:PATH -split ';') -notcontains $dir)) {
            $env:PATH = "$dir;$env:PATH"
        }
    }
}
Add-ProfilePaths

fnm env --use-on-cd --shell powershell | Out-String | Invoke-Expression

# --- pick up environment changes from installers ------------------------------
# Installers (scoop's env_add_path / env_set, setx, ...) write the registry.
# A running shell never re-reads it, and a tmux/psmux server hands every new
# pane the environment the server started with. Update-SessionEnv reloads the
# registry into this shell and, inside tmux, into tmux's global environment,
# so new panes and windows get it too without killing the server.
function Update-SessionEnv {
    $machine = [Environment]::GetEnvironmentVariables('Machine')
    $user    = [Environment]::GetEnvironmentVariables('User')
    $vars = @{}
    foreach ($k in $machine.Keys) { $vars[$k] = $machine[$k] }
    foreach ($k in $user.Keys)    { $vars[$k] = $user[$k] }   # user wins
    $vars['Path'] = (@($machine['Path'], $user['Path']) | Where-Object { $_ }) -join ';'
    # Machine USERNAME is "SYSTEM"; pwsh builds its own PSModulePath per session.
    $vars.Remove('USERNAME')
    $vars.Remove('PSModulePath')

    # This shell: registry values, then this profile's PATH additions again.
    # fnm's per-shell dir is kept: it is this shell's active node version.
    $fnmDirs = @($env:PATH -split ';' | Where-Object { $_ -like '*\fnm_multishells\*' })
    foreach ($k in $vars.Keys) { Set-Item "env:$k" $vars[$k] }
    $env:PATH = (@($fnmDirs) + @($vars['Path'])) -join ';'
    Add-ProfilePaths

    # tmux: only the registry values (new panes run this profile themselves),
    # and only the ones that changed, as each set-environment is a process.
    if ($env:TMUX -and (Get-Command tmux -ErrorAction SilentlyContinue)) {
        $tmuxEnv = @{}
        foreach ($line in tmux show-environment -g) {
            $i = $line.IndexOf('=')
            if ($i -gt 0) { $tmuxEnv[$line.Substring(0, $i)] = $line.Substring($i + 1) }
        }
        foreach ($k in $vars.Keys) {
            if ($tmuxEnv[$k] -cne $vars[$k]) { tmux set-environment -g $k $vars[$k] }
        }
    }
}
# update existing sessions
# . $PROFILE; refreshenv
Set-Alias refreshenv Update-SessionEnv

# Refresh automatically after scoop commands that can change the environment.
$scoopScript = (Get-Command scoop -CommandType ExternalScript -ErrorAction SilentlyContinue).Source
if ($scoopScript) {
    function scoop {
        & $scoopScript @args
        $status = $LASTEXITCODE
        if ($args[0] -in 'install', 'uninstall', 'update', 'reset') { Update-SessionEnv }
        $global:LASTEXITCODE = $status
    }
}

# winget has no "no desktop shortcut" option, so after an install or upgrade
# delete any .lnk that appeared on the desktop (yours or the all-users one,
# where machine-wide installers put theirs).
$wingetExe = (Get-Command winget -CommandType Application -ErrorAction SilentlyContinue).Source
if ($wingetExe) {
    function winget {
        $desktops = @([Environment]::GetFolderPath('Desktop'),
                      [Environment]::GetFolderPath('CommonDesktopDirectory'))
        $before = @(Get-ChildItem $desktops -Filter *.lnk -ErrorAction SilentlyContinue).FullName
        & $wingetExe @args
        $status = $LASTEXITCODE
        if ($args[0] -in 'install', 'add', 'upgrade', 'update') {
            Get-ChildItem $desktops -Filter *.lnk -ErrorAction SilentlyContinue |
                Where-Object FullName -notin $before |
                ForEach-Object {
                    try { Remove-Item $_.FullName -ErrorAction Stop; "Removed desktop shortcut: $($_.Name)" }
                    catch { Write-Warning "Couldn't remove $($_.FullName): $($_.Exception.Message)" }
                }
        }
        $global:LASTEXITCODE = $status
    }
}

# Like scripts/kittyfont: `alacrittyfont 14` sets this machine's Alacritty font
# size. alacritty.toml imports the (git-ignored) file and live-reloads it.
function alacrittyfont {
    param([Parameter(Mandatory)][double]$Size)
    $file = "$HOME\dotfiles\windows\alacritty-device-specific.toml"
    # Always write a float ("14.0"): font.size is a float in Alacritty's config.
    $value = $Size.ToString('0.0##', [Globalization.CultureInfo]::InvariantCulture)
    Set-Content -Path $file -Value "[font]`nsize = $value"
}
