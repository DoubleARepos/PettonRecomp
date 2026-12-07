[CmdletBinding()]
param([string]$SDL3Dir, [switch]$ForceDownload)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
function Find-Package([string]$dir) {
    if (-not $dir -or -not (Test-Path -LiteralPath $dir -PathType Container)) { return }
    $dir = (Resolve-Path -LiteralPath $dir).Path
    if (-not ((Test-Path "$dir/SDL3Config.cmake") -or (Test-Path "$dir/sdl3-config.cmake"))) { return }
    $parent = Split-Path -Parent $dir
    $prefix = Split-Path -Parent $parent
    foreach ($dll in @("$prefix/bin/SDL3.dll", "$parent/lib/x64/SDL3.dll", "$dir/../lib/x64/SDL3.dll")) {
        if (Test-Path -LiteralPath $dll -PathType Leaf) {
            $bytes = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath $dll).Path)
            if ($bytes.Length -lt 64) { continue }
            $pe = [BitConverter]::ToInt32($bytes,60)
            if ($pe -lt 0 -or $pe -gt ($bytes.Length - 6)) { continue }
            if ([BitConverter]::ToUInt32($bytes,$pe) -ne 0x4550 -or [BitConverter]::ToUInt16($bytes,($pe+4)) -ne 0x8664) { continue }
            return [pscustomobject]@{ ConfigDir=$dir; RuntimeDll=(Resolve-Path -LiteralPath $dll).Path }
        }
    }
}
if (-not $ForceDownload) {
    foreach ($explicit in @($SDL3Dir,$env:SDL3_DIR)) {
        if ($explicit) {
            $result = Find-Package $explicit
            if (-not $result) { throw "Invalid SDL3 package or missing x64 DLL: $explicit" }
            return $result
        }
    }
    $roots = @($env:VCPKG_ROOT)
    $vcpkg = Get-Command vcpkg.exe -ErrorAction SilentlyContinue
    if ($vcpkg) { $roots += (Split-Path -Parent $vcpkg.Source) }
    foreach ($v in $roots) {
        if ($v) { $result = Find-Package (Join-Path $v 'installed/x64-windows/share/sdl3'); if ($result) { return $result } }
    }
}
$version = '3.4.22'
$asset = "SDL3-devel-$version-VC.zip"
$cache = Join-Path $root 'dependencies'
$archive = Join-Path $cache $asset
$hash = '8E2ABF2C6A0D91593B1CC9AF6DA5368F916DA7FC8DEFAE1BB1921247BA30954B'
New-Item -ItemType Directory -Path $cache -Force | Out-Null
$verified = (Test-Path -LiteralPath $archive -PathType Leaf) -and ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -eq $hash)
if ($ForceDownload -or -not $verified) {
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $temp = "$archive.$([Guid]::NewGuid().ToString('N')).partial"
    try {
        Write-Host "Downloading SDL3 $version..."
        Invoke-WebRequest -UseBasicParsing -Uri "https://github.com/libsdl-org/SDL/releases/download/release-$version/$asset" -OutFile $temp
        if ((Get-FileHash -LiteralPath $temp -Algorithm SHA256).Hash -ne $hash) { throw 'SDL3 archive SHA-256 mismatch.' }
        Copy-Item -LiteralPath $temp -Destination $archive -Force
    } finally {
        Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue
    }
}
if ((Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash -ne $hash) { throw 'Cached SDL3 archive SHA-256 mismatch.' }
Write-Host '[OK] SDL3 archive SHA-256'
# Only reuse completed extractions produced by this resolver.
if (-not $ForceDownload) {
    foreach ($candidate in (Get-ChildItem -LiteralPath $cache -Directory -Filter "SDL3-$version-*")) {
        $marker = Join-Path $candidate.FullName '.petton-sdl3-complete'
        if (-not (Test-Path -LiteralPath $marker -PathType Leaf)) { continue }
        if ((Get-Content -LiteralPath $marker -Raw).Trim() -ne $hash) { continue }
        $result = Find-Package (Join-Path $candidate.FullName "SDL3-$version/cmake")
        if ($result) {
            Write-Host '[OK] Reusing cached SDL3 development package.'
            return $result
        }
    }
}
# Extract the verified archive into a unique local directory.
$stage = Join-Path $cache (
    "SDL3-$version-" + [Guid]::NewGuid().ToString("N")
)

try {
    Write-Host "Extracting SDL3 $version..."

    Expand-Archive `
        -LiteralPath $archive `
        -DestinationPath $stage `
        -ErrorAction Stop

    $found = @(
        Get-ChildItem $stage -Recurse -File |
            Where-Object {
                $_.Name -in @(
                    'SDL3Config.cmake',
                    'sdl3-config.cmake'
                )
            } |
            ForEach-Object {
                Find-Package $_.DirectoryName
            }
    )

    if ($found.Count -ne 1) {
        throw 'Unexpected SDL3 development archive layout.'
    }

    Set-Content -LiteralPath (Join-Path $stage '.petton-sdl3-complete') -Value $hash -Encoding ASCII

    Write-Host "[OK] SDL3 development package validated." `
        -ForegroundColor Green

    return $found[0]
}
catch {
    Write-Warning "SDL3 extraction or validation failed."

    Remove-Item -LiteralPath $stage `
        -Recurse -Force -ErrorAction SilentlyContinue

    throw
}