# Hard-link every FancyZones .json file into <root>\powertoys\FancyZones, so the
# dotfiles hold an always up-to-date copy. Files already linked are left alone.
#   link-fancyzones.ps1                      into ~\mydotfiles
#   link-fancyzones.ps1 -Root D:\mydotfiles
#
# PowerToys' copy always wins and is never touched, so PowerToys can stay open.
# If <root> already has a different copy, that one is kept as <file>.bak.
# Re-run if a link breaks (git replaces files rather than editing them).
#
# applied-layouts.json, app-zone-history.json, editor-parameters.json and
# last-used-virtual-desktop.json describe this computer's monitors, desktops
# and apps: good as a backup, but don't link them into another computer.
param([string]$Root = "$HOME\mydotfiles")
$ErrorActionPreference = 'Stop'

$live = "$env:LOCALAPPDATA\Microsoft\PowerToys\FancyZones"
$dest = Join-Path $Root 'powertoys\FancyZones'
if (-not (Test-Path $live)) { throw "Not found: $live" }
if (-not (Test-Path $Root)) { throw "Not found: $Root" }
New-Item -ItemType Directory -Force $dest | Out-Null
$dest = (Resolve-Path $dest).ProviderPath

foreach ($f in Get-ChildItem $live -Filter *.json) {
    $copy = Join-Path $dest $f.Name
    if ($f.LinkType -eq 'SymbolicLink') { Write-Warning "skipped  $($f.Name) (a symbolic link)"; continue }

    # fsutil prints every name the file has, without the drive letter
    $names = @(fsutil hardlink list $f.FullName)
    if ($LASTEXITCODE -ne 0) { throw "fsutil failed on $($f.FullName): $names" }
    if ($names -contains $copy.Substring(2)) { "ok       $($f.Name)"; continue }

    $note = ''
    if (Test-Path $copy) {
        if ((Get-FileHash $copy).Hash -eq (Get-FileHash $f.FullName).Hash) { Remove-Item $copy }
        else { Move-Item $copy "$copy.bak" -Force; $note = " (old copy kept as $($f.Name).bak)" }
    }
    New-Item -ItemType HardLink -Path $copy -Target $f.FullName | Out-Null
    "linked   $($f.Name)$note"
}
