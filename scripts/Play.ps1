[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $root 'build_aot/bin/Release/LocoRoco1Native.exe'
if (-not (Test-Path $exe -PathType Leaf)) { throw 'Build PettonRecomp first.' }
$game = Join-Path $root 'game'
$env:PSPRECOMP_NO_INTERPRETER = '1'
Push-Location $root
try {
    $process = Start-Process -FilePath $exe `
        -ArgumentList ('"{0}"' -f $game) `
        -Wait -PassThru

    if ($process.ExitCode -ne 0) {
        throw "Game exited with code $($process.ExitCode)"
    }
} finally {
    Pop-Location
}
