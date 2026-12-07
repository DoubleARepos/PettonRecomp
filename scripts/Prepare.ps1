
[CmdletBinding()]
param(
    [string]$IsoPath,
    [string]$SDL3Dir,
    [int]$Jobs = 2,
    [switch]$Regenerate
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$gameDir = Join-Path $root "game"



& "$PSScriptRoot/Assert-Idle.ps1"

$marker = Join-Path $root '.petton-prepared'
if (Test-Path -LiteralPath $marker) { Remove-Item -LiteralPath $marker -Force }
Write-Host 'progress 0.05 Validating original game ISO'
# Prepare the game from the supplied ISO.
if ($IsoPath) {
    & "$PSScriptRoot\Prepare-Game.ps1" -IsoPath $IsoPath
}
elseif (Test-Path "$gameDir\disc.iso") {
    & "$PSScriptRoot\Prepare-Game.ps1" `
        -IsoPath "$gameDir\disc.iso"
}
else {
    throw "No LocoRoco ISO supplied. Please provide a compatible ISO."
}

Write-Host 'progress 0.20 Game files prepared'
# Compile PettonRecomp locally.
& "$PSScriptRoot\Build.ps1" `
    -SDL3Dir $SDL3Dir `
    -Jobs $Jobs `
    -Regenerate:$Regenerate

& "$PSScriptRoot/Assert-Runtime.ps1"

Set-Content -LiteralPath $marker -Value 'prepared' -Encoding ASCII
Write-Host 'progress 1 Installation complete'
Write-Host ""
Write-Host "PettonRecomp preparation completed successfully." `
    -ForegroundColor Green
