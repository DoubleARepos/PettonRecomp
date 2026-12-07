
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$exe = Join-Path $root 'build_aot/bin/Release/PettonRecomp.exe'

& "$PSScriptRoot/Assert-Runtime.ps1"
& "$PSScriptRoot/Assert-Idle.ps1"

$game = Join-Path $root 'game'
$env:PSPRECOMP_NO_INTERPRETER = '1'

# RecompLauncher persistent data integration
if (-not [string]::IsNullOrWhiteSpace(
    $env:RECOMPLAUNCHER_DATA
)) {
    $dataDir = $env:RECOMPLAUNCHER_DATA
    $ms0Dir = Join-Path $dataDir "ms0"

    New-Item -ItemType Directory `
        -Path $dataDir -Force | Out-Null

    New-Item -ItemType Directory `
        -Path $ms0Dir -Force | Out-Null

    $env:LOCOROCO1_DATA_DIR = $dataDir
    $env:LOCOROCO1_MS0_DIR = $ms0Dir

    Write-Host "[OK] Managed data directory: $dataDir"
    Write-Host "[OK] Managed Memory Stick: $ms0Dir"
}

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
