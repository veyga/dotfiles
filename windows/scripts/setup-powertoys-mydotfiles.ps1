# PowerToys setup for the "mydotfiles" layout: hard-links PowerToys' config
# files to the copies in <root>\powertoys, after merging an existing Keyboard
# Manager config into the remaps. Same idea as setup-powertoys.ps1 (dotfiles
# layout), for a machine laid out like this:
#   <root>\ps1\                              scripts the remaps run:
#                                            toggle-maximize.ps1, focus-zone.ps1,
#                                            move-to-desktop.ps1; and
#                                            focus-border.ps1 (pink border, which
#                                            this also starts, now and at login)
#   <root>\powertoys\                        PowerToys config (as in
#                                            dotfiles\windows\powertoys)
#   <root>\powertoys-keyboard-manager.json   an existing Keyboard Manager config,
#                                            merged in (not changed)
# Needs jq on PATH. Run from PowerShell 7; no admin or developer mode needed.
#
#   setup-powertoys-mydotfiles.ps1                 merge, link, restart PowerToys
#   setup-powertoys-mydotfiles.ps1 -PreferNew      on a clash, the new remap wins
#   setup-powertoys-mydotfiles.ps1 -MergeOnly      print the merged remaps only;
#                                                  change nothing
#   setup-powertoys-mydotfiles.ps1 -Root D:\mydotfiles
#
# The merge: every remap from both files. Two remaps clash when they're for the
# same keys (and, for app-specific ones, the same app); then the one from
# powertoys-keyboard-manager.json wins, unless -PreferNew. Clashes are listed.
# Script paths in the new remaps (...\dotfiles\windows\scripts\x.ps1) are
# rewritten to <root>\ps1\x.ps1. The result is written to
# <root>\powertoys\Keyboard Manager\default.json, which is then linked in.
# Re-running is safe: the merge gives the same result again.
#
# Linking, for each file below:
#   - only in PowerToys: moved into <root>\powertoys, then linked
#   - only in <root>\powertoys: linked into PowerToys
#   - in both, different: <root>\powertoys wins; PowerToys' copy is kept as .bak
#     (-KeepLive: PowerToys' copy wins instead)
# Hard links break when either side is replaced by a new file (git does that),
# so re-run after updating these files.
param(
    [string]$Root = "$HOME\mydotfiles",
    [switch]$PreferNew,
    [switch]$KeepLive,
    [switch]$MergeOnly
)
$ErrorActionPreference = 'Stop'

$pt = "$env:LOCALAPPDATA\Microsoft\PowerToys"
$dot = Join-Path $Root 'powertoys'
$scripts = Join-Path $Root 'ps1'
$oldKm = Join-Path $Root 'powertoys-keyboard-manager.json'
$newKm = Join-Path $dot 'Keyboard Manager\default.json'
$files = @(
    'settings.json'                  # which modules are turned on
    'Keyboard Manager\default.json'  # remaps (merged below)
    'FancyZones\settings.json'       # window switching, override snap, last known zone
    'FancyZones\custom-layouts.json' # the layouts drawn in the editor
    'FancyZones\layout-hotkeys.json' # Win+Ctrl+Alt+<n> layout shortcuts
)
if (-not (Get-Command jq -ErrorAction SilentlyContinue)) { throw 'jq is not on PATH' }

# --- merge -------------------------------------------------------------------
# Paths as jq strings sees them; jq writes UTF-8, so read it as UTF-8.
$utf8 = [Text.UTF8Encoding]::new($false)
$tmp = Join-Path ([IO.Path]::GetTempPath()) "powertoys-merge-$PID"
New-Item -ItemType Directory -Force $tmp | Out-Null
$filter = Join-Path $tmp 'merge.jq'
# The filter goes in a file: quotes in jq arguments don't survive PowerShell's
# passing of arguments to native programs reliably.
[IO.File]::WriteAllText($filter, @'
# . is the new config; $old[0] the existing one.
def key: [.originalKeys, (.targetApp // "")] | tostring;
def fixpath:
  if has("runProgramArgs")
  then .runProgramArgs |= gsub("[^\"]*\\\\dotfiles\\\\windows\\\\scripts\\\\"; $scripts)
  else . end;
# all of $win, plus whatever in $lose isn't for the same keys
def union($win; $lose):
  ($win | map(key)) as $ks | $win + [$lose[] | select(key | IN($ks[]) | not)];

($old[0] // {}) as $o
| . as $n
| [["remapKeys", "inProcess"], ["remapKeysToText", "inProcess"],
   ["remapShortcuts", "global"], ["remapShortcuts", "appSpecific"],
   ["remapShortcutsToText", "global"], ["remapShortcutsToText", "appSpecific"]]
| reduce .[] as $p ({merged: $n, clashes: []};
    ((($n | getpath($p)) // []) | map(fixpath)) as $new
    | (($o | getpath($p)) // []) as $old
    | .merged |= setpath($p; if $preferNew == "true" then union($new; $old) else union($old; $new) end)
    | .clashes += [$new[] as $a | $old[] | select(key == ($a | key) and . != $a)
                   | {section: ($p | join(".")), keys: .originalKeys, app: (.targetApp // null)}])
'@, $utf8)

# jq needs a file for each side, so stand in an empty config for a missing one
$empty = Join-Path $tmp 'empty.json'
[IO.File]::WriteAllText($empty, '{}', $utf8)
$newIn = if (Test-Path $newKm) { $newKm } else { Write-Warning "no $newKm; using only $oldKm"; $empty }
$oldIn = if (Test-Path $oldKm) { $oldKm } else { Write-Warning "no $oldKm; nothing to merge in"; $empty }

$prevEncoding = [Console]::OutputEncoding
[Console]::OutputEncoding = $utf8
try {
    $scriptsPrefix = "$scripts\"
    $out = jq --slurpfile old $oldIn --arg preferNew ($PreferNew ? 'true' : 'false') `
        --arg scripts $scriptsPrefix -f $filter $newIn 2>&1
    $code = $LASTEXITCODE
    $errors = @($out | Where-Object { $_ -is [Management.Automation.ErrorRecord] })
    $result = @($out | Where-Object { $_ -isnot [Management.Automation.ErrorRecord] })
    if ($code -ne 0) {
        $jq = Get-Command jq
        throw ("jq failed (exit $code)`n  jq: $($jq.Source) ($($jq.CommandType)), " +
            "version: $(jq --version 2>&1)`n  inputs: $newIn, $oldIn`n  jq said:`n    " +
            (($errors | ForEach-Object { "$_" }) -join "`n    "))
    }
    $resultFile = Join-Path $tmp 'result.json'
    [IO.File]::WriteAllText($resultFile, ($result -join "`n"), $utf8)
    $merged = (jq --indent 2 .merged $resultFile) -join "`n"
    $clashes = (jq -c '.clashes[]' $resultFile)
} finally {
    [Console]::OutputEncoding = $prevEncoding
}

$winner = $PreferNew ? 'the new remap' : 'powertoys-keyboard-manager.json'
foreach ($c in $clashes) {
    $c = $c | ConvertFrom-Json
    Write-Warning ("clash in {0}: keys {1}{2}; kept {3}" -f $c.section, $c.keys, ($c.app ? " for $($c.app)" : ''), $winner)
}

# Every script a remap runs from <root>\ps1 should be there
$m = $merged | ConvertFrom-Json
foreach ($e in @($m.remapShortcuts.global) + @($m.remapShortcuts.appSpecific)) {
    if ($e.runProgramArgs -match '-File "([^"]+)"' -and -not (Test-Path $Matches[1])) {
        Write-Warning "keys $($e.originalKeys) run $($Matches[1]), which doesn't exist"
    }
}

if ($MergeOnly) { $merged; Remove-Item $tmp -Recurse -Force; return }

# --- link ----------------------------------------------------------------------
# Whether $a and $b are hard links to the same file
function Test-SameFile([string]$a, [string]$b) {
    $names = fsutil hardlink list $a 2>$null
    if ($LASTEXITCODE -ne 0) { return $false }
    $b = (Resolve-Path $b).Path.Substring(2)   # fsutil prints paths without the drive
    [bool]($names | Where-Object { $_ -eq $b })
}

$exe = Get-Process PowerToys -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Path
if (-not $exe) { $exe = "$HOME\scoop\apps\powertoys\current\PowerToys.exe" }
Get-Process PowerToys* -ErrorAction SilentlyContinue | Stop-Process -Force
Start-Sleep 2

# Written in place, so a hard link it already has stays intact
New-Item -ItemType Directory -Force (Split-Path $newKm) | Out-Null
[IO.File]::WriteAllText($newKm, "$merged`n", $utf8)
"merged   Keyboard Manager\default.json ($(@($m.remapShortcuts.global).Count) shortcut remaps)"

foreach ($f in $files) {
    $live = Join-Path $pt $f
    $repo = Join-Path $dot $f
    New-Item -ItemType Directory -Force (Split-Path $repo), (Split-Path $live) | Out-Null
    $item = Get-Item $live -ErrorAction SilentlyContinue
    if ($item -and $item.LinkType -eq 'SymbolicLink') { Remove-Item $live; $item = $null }

    if (-not (Test-Path $repo)) {
        if (-not $item) { Write-Warning "skipped  $f (not in PowerToys or $dot)"; continue }
        Move-Item $live $repo
        $item = $null
        $msg = "saved    $f (moved into $dot)"
    } elseif ($item -and (Test-SameFile $live $repo)) {
        "ok       $f"; continue
    } elseif ($item -and (Get-FileHash $live).Hash -eq (Get-FileHash $repo).Hash) {
        Remove-Item $live
        $msg = "relinked $f (same contents)"
    } elseif ($item -and $KeepLive -and $f -ne 'Keyboard Manager\default.json') {
        Copy-Item $live $repo -Force
        Remove-Item $live
        $msg = "relinked $f (kept PowerToys' copy)"
    } elseif ($item) {
        Move-Item $live "$live.bak" -Force
        $msg = "relinked $f (kept $dot's copy; PowerToys' is $f.bak)"
    } else {
        $msg = "linked   $f"
    }
    New-Item -ItemType HardLink -Path $live -Target $repo | Out-Null
    $msg
}

Remove-Item $tmp -Recurse -Force
if (Test-Path $exe) { Start-Process $exe }

# --- pink focus border (not PowerToys, but part of the same setup) -----------
# <root>\ps1\focus-border.ps1, started now and at every login
$border = Join-Path $scripts 'focus-border.ps1'
if (Test-Path $border) {
    $borderArgs = "--headless powershell.exe -NoProfile -ExecutionPolicy Bypass -File `"$border`""
    $lnk = (New-Object -ComObject WScript.Shell).CreateShortcut(
        "$([Environment]::GetFolderPath('Startup'))\focus-border.lnk")
    $lnk.TargetPath = "$env:WINDIR\System32\conhost.exe"
    $lnk.Arguments = $borderArgs
    $lnk.Save()
    Start-Process "$env:WINDIR\System32\conhost.exe" $borderArgs   # a second copy exits by itself
    'border   focus-border.ps1 started, and at login'
} else {
    Write-Warning "no $border, so no pink border (copy it from dotfiles\windows\scripts)"
}

'Next: pick the zone layout for this monitor in the FancyZones editor (Win+Shift+`).'
