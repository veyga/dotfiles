# Compile stack-focus.cs (next to this file) into stack-focus.exe, also next to
# this file. Run once per machine, and again after changing stack-focus.cs.
#   powershell -ExecutionPolicy Bypass -File compile-stack-focus.ps1
# Uses the C# compiler that comes with Windows, so there's nothing to install.
$ErrorActionPreference = 'Stop'

$cs = Join-Path $PSScriptRoot 'stack-focus.cs'
$exe = Join-Path $PSScriptRoot 'stack-focus.exe'
$csc = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $cs)) { throw "Not found: $cs" }

# winexe: no console window appears (and takes focus) when a shortcut runs it
& $csc /nologo /target:winexe /optimize "/out:$exe" $cs
if ($LASTEXITCODE -ne 0) { throw "csc failed (exit $LASTEXITCODE)" }
"compiled $exe"
