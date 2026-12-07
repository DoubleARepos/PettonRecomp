
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$IsoPath
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$gameDir = Join-Path $root "game"

$expectedBoot = "EBDBFB481D6C19F911CCBDEC142B60F16717363BB32817392011BC863862EBCD"
$expectedEboot = "3ACCD4FD5BB263AD598147DC1BD4A4D5328E131FDA036CE46D39C4230788E5B5"
$expectedElf = "EB5ECD03299C529C4F1B3C8784612641BA9A49749AB3470CC1E57E714FF7B6B1"

function Get-ByteHash {
    param([byte[]]$Bytes)

    $sha = [System.Security.Cryptography.SHA256]::Create()

    try {
        return [BitConverter]::ToString(
            $sha.ComputeHash($Bytes)
        ).Replace("-", "")
    }
    finally {
        $sha.Dispose()
    }
}

Write-Host ""
Write-Host "========================================"
Write-Host " PettonRecomp Game Preparation"
Write-Host "========================================"
Write-Host ""

$IsoPath = (Resolve-Path -LiteralPath $IsoPath).Path

if ([IO.Path]::GetExtension($IsoPath) -ne ".iso") {
    throw "Please provide a LocoRoco ISO image."
}

$mountedByUs = $false

try {
    Write-Host "Opening ISO image..."

    $image = Get-DiskImage -ImagePath $IsoPath

    if (-not $image.Attached) {
        $image = Mount-DiskImage `
            -ImagePath $IsoPath `
            -Access ReadOnly `
            -PassThru

        $mountedByUs = $true
    }

    $volume = $image | Get-Volume |
        Where-Object { $_.DriveLetter } |
        Select-Object -First 1

    if (-not $volume) {
        throw "Could not access the mounted ISO."
    }

    $discRoot = "$($volume.DriveLetter):\"

    $bootPath = Join-Path $discRoot `
        "PSP_GAME\SYSDIR\BOOT.BIN"

    $ebootPath = Join-Path $discRoot `
        "PSP_GAME\SYSDIR\EBOOT.BIN"

    if (-not (Test-Path $bootPath) -or
        -not (Test-Path $ebootPath)) {
        throw "Required PSP executable files were not found."
    }

    $boot = [IO.File]::ReadAllBytes($bootPath)
    $encrypted = [IO.File]::ReadAllBytes($ebootPath)

    Write-Host "Validating original executable files..."

    if ((Get-ByteHash $boot) -ne $expectedBoot) {
        throw "Unsupported BOOT.BIN. Use LocoRoco UCUS-98662."
    }

    Write-Host "[OK] BOOT.BIN SHA-256" -ForegroundColor Green

    if ((Get-ByteHash $encrypted) -ne $expectedEboot) {
        throw "Unsupported EBOOT.BIN. Use LocoRoco UCUS-98662."
    }

    Write-Host "[OK] EBOOT.BIN SHA-256" -ForegroundColor Green

    if ($boot.Length -ne 2328820 -or
        $encrypted.Length -ne 2329168) {
        throw "Unexpected executable size."
    }

    Write-Host "Reconstructing EBOOT.ELF..."

    $candidate = [byte[]]($encrypted.Clone())

    [Array]::Copy(
        $boot,
        $candidate,
        $boot.Length
    )

    [byte[]]$marker = @(
        0xFF, 0xEE, 0xDD, 0xCC,
        0xBB, 0xAA, 0x99, 0x88,
        0x77, 0x66, 0x55, 0x44
    )

    [Array]::Copy(
        $marker, 0,
        $candidate, $boot.Length,
        $marker.Length
    )

    $actualHash = Get-ByteHash $candidate

    if ($actualHash -ne $expectedElf) {
        throw "Reconstructed ELF failed SHA-256 verification."
    }

    Write-Host "[OK] Reconstructed ELF SHA-256" `
        -ForegroundColor Green
}
finally {
    if ($mountedByUs) {
        Dismount-DiskImage -ImagePath $IsoPath |
            Out-Null
    }
}

New-Item -ItemType Directory `
    -Path $gameDir -Force | Out-Null

$elfDestination = Join-Path $gameDir "EBOOT.ELF"
$isoDestination = Join-Path $gameDir "disc.iso"

# Do not overwrite an incompatible existing ELF.
if (Test-Path $elfDestination) {
    $existingHash = (
        Get-FileHash $elfDestination -Algorithm SHA256
    ).Hash

    if ($existingHash -ne $expectedElf) {
        throw "An incompatible EBOOT.ELF already exists."
    }
}

# Preserve an existing ISO unless it matches the source.
if (Test-Path $isoDestination) {
    if ($IsoPath -ne $isoDestination) {
        $sourceHash = (
            Get-FileHash $IsoPath -Algorithm SHA256
        ).Hash

        $destinationHash = (
            Get-FileHash $isoDestination -Algorithm SHA256
        ).Hash

        if ($sourceHash -ne $destinationHash) {
            throw "A different disc.iso already exists."
        }
    }
}

if (-not (Test-Path $isoDestination)) {
    Write-Host "Copying ISO into game directory..."
    Copy-Item -LiteralPath $IsoPath `
        -Destination $isoDestination
}

if (-not (Test-Path $elfDestination)) {
    [IO.File]::WriteAllBytes(
        $elfDestination,
        $candidate
    )
}

Write-Host ""
Write-Host "[OK] game/disc.iso" -ForegroundColor Green
Write-Host "[OK] game/EBOOT.ELF" -ForegroundColor Green
Write-Host ""
Write-Host "Game preparation completed successfully." `
    -ForegroundColor Green
