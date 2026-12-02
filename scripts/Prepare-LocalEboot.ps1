[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Source,
    [string]$ProjectRoot
)
$ErrorActionPreference = 'Stop'
if ([string]::IsNullOrWhiteSpace($ProjectRoot)) {
    $scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
    $ProjectRoot = Split-Path -Parent $scriptDirectory
}
if (-not (Test-Path -LiteralPath $ProjectRoot -PathType Container)) {
    throw "Project root is not a directory: $ProjectRoot"
}
$expected = 'EB5ECD03299C529C4F1B3C8784612641BA9A49749AB3470CC1E57E714FF7B6B1'
if (-not (Test-Path -LiteralPath $Source -PathType Leaf)) {
    throw "Decrypted EBOOT not found: $Source"
}
$actual = (Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash
if ($actual -ne $expected) {
    throw "EBOOT hash mismatch ($actual). Profile is for $expected; source was NOT copied."
}
$folder = Join-Path $ProjectRoot 'game'
New-Item -ItemType Directory -Path $folder -Force | Out-Null
$target = Join-Path $folder 'EBOOT.ELF'
if (Test-Path -LiteralPath $target) {
    $old = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash
    if ($old -ne $expected) { throw "Different EBOOT.ELF already exists at $target; not overwriting." }
    Write-Host "Existing verified EBOOT.ELF: $target"
} else {
    Copy-Item -LiteralPath $Source -Destination $target
    Write-Host "Verified decrypted EBOOT copied to: $target"
}
$disc = Join-Path $folder 'disc.iso'
if (Test-Path -LiteralPath $disc -PathType Leaf) {
    Write-Host "Found disc image: $disc"
} else {
    Write-Warning 'No game\disc.iso exists. Interpreter can start the executable, but disc0: will be unavailable, so gameplay cannot load assets.'
    Write-Host "If you have an original uncompressed North American disc ISO, place it here: $disc"
}
