[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $root 'build_aot/bin/Release/LocoRoco1Native.exe'
if (-not (Test-Path $exe -PathType Leaf)) { throw 'Build PettonRecomp first.' }
$game = Join-Path $root 'game'
$env:PSPRECOMP_NO_INTERPRETER = '1'
Push-Location $root
try { & $exe $game; if ($LASTEXITCODE -ne 0) { throw "Game exited with code $LASTEXITCODE" } } finally { Pop-Location }
