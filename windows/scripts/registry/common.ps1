# Helpers for the registry scripts in this folder; they dot-source it.

# Set a value, creating its key if missing. (New-Item -Force on a key that
# already exists replaces it, dropping its values, so it's only used here on
# keys that don't exist.)
function Set-RegValue([string]$key, [string]$name, $value, [string]$type = 'DWord') {
    if (-not (Test-Path $key)) { New-Item $key -Force | Out-Null }
    New-ItemProperty $key -Name $name -Value $value -PropertyType $type -Force | Out-Null
    "set $key\$name = $value"
}

# Delete a value if it's there.
function Remove-RegValue([string]$key, [string]$name) {
    if ($null -ne (Get-ItemProperty $key -Name $name -ErrorAction SilentlyContinue)) {
        Remove-ItemProperty $key -Name $name
        "removed $key\$name"
    }
}
