[CmdletBinding()]
param([string]$SDL3Dir, [int]$Jobs = 2, [switch]$Regenerate)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
# Resolve SDL3 before configuring either build pass.
& "$PSScriptRoot/Assert-Idle.ps1"
Write-Host 'progress 0.25 Resolving SDL3 and build dependencies'
$sdl = & "$PSScriptRoot/Resolve-SDL3.ps1" -SDL3Dir $SDL3Dir
$SDL3Dir = $sdl.ConfigDir
& "$PSScriptRoot/Check-Dependencies.ps1" -SDL3Dir $SDL3Dir
function Invoke-Configuration {
    $log = @(& cmake @config 2>&1 | ForEach-Object { "$_" })
    $code = $LASTEXITCODE
    $log | ForEach-Object { Write-Host $_ }
    if ($code -ne 0) { throw 'CMake configuration failed.' }
    if (-not ($log -match 'LocoRoco1Native: Vulkan renderer enabled') -or ($log -match 'LocoRoco1Native: renderer disabled')) { throw 'Required Vulkan renderer was not enabled.' }
}
Push-Location $root
try {
    $expected = 'EB5ECD03299C529C4F1B3C8784612641BA9A49749AB3470CC1E57E714FF7B6B1'
    if (-not (Test-Path game/EBOOT.ELF -PathType Leaf)) { throw 'Prepare game/EBOOT.ELF first.' }
    if ((Get-FileHash game/EBOOT.ELF -Algorithm SHA256).Hash -ne $expected) { throw 'Unsupported decrypted EBOOT hash.' }
    if (-not (Test-Path game/disc.iso -PathType Leaf)) { throw 'Place your own matching disc ISO at game/disc.iso first.' }
    Write-Host 'progress 0.35 Preparing PortableKit'
    & "$PSScriptRoot/Setup-PortableKit.ps1"
    $config = @('-S', '.', '-B', 'build_aot', '-G', 'Visual Studio 17 2022', '-A', 'x64', '-DPETTONRECOMP_COMPAT=ON', '-DPORTABLEKIT_RENDERER=ON', '-DPORTABLEKIT_FFMPEG=bundled', '-DPSPRECOMP_MSVC_MP_JOBS=1')
    if ($SDL3Dir) { $config += "-DSDL3_DIR=$SDL3Dir" }
    Invoke-Configuration
    & cmake --build build_aot --config Release --target psp_recomp --parallel $Jobs
    if ($LASTEXITCODE -ne 0) { throw 'Recompiler build failed.' }
    $recomp = @(Get-ChildItem build_aot -Recurse -File -Filter psp_recomp.exe | Where-Object { $_.DirectoryName -match '[\\/]Release$' })
    if ($recomp.Count -ne 1) { throw 'Expected exactly one Release psp_recomp.exe in build_aot.' }
    Write-Host 'progress 0.45 Preparing AOT corpus'
    # Generate into a fresh temporary directory; preserve previous corpus on failure.
    $stamp = Join-Path $root 'generated/.pettonrecomp-complete'
    if ($Regenerate -or -not (Test-Path $stamp)) {
        $temp = Join-Path $root 'generated_new'
        if (Test-Path $temp) { throw 'generated_new already exists; inspect/remove it before retrying.' }
        & $recomp[0].FullName game/EBOOT.ELF --auto $temp 0x08804000 0x4000 --code 0x089B3948-0x089B4C90
        if ($LASTEXITCODE -ne 0) { throw 'AOT generation failed.' }
        $units = @(Get-ChildItem $temp -Filter 'generated_unit_*.cpp' -File)
        if ($units.Count -ne 89) { throw "Expected 89 AOT units, got $($units.Count)." }
        if (-not (Select-String -Path (Join-Path $temp 'generated_unit_0107.cpp') -SimpleMatch '0x089B3948u' -Quiet)) { throw 'Extra code entry missing.' }
        if (Test-Path generated) {
            $backup = 'backup_generated_' + (Get-Date -Format 'yyyyMMdd_HHmmss')
            Move-Item generated $backup
        }
        Move-Item $temp generated
        Set-Content -LiteralPath $stamp -Value $expected
    }
    Invoke-Configuration
    Write-Host 'progress 0.60 Compiling native game'
    & cmake --build build_aot --config Release --target LocoRoco1Native --parallel $Jobs
    if ($LASTEXITCODE -ne 0) { throw 'Game build failed.' }
    Write-Host 'progress 0.95 Deploying runtime libraries'
    # PortableKit's bundled FFmpeg is staged in bin, but the Visual Studio
    # generator puts the Release executable in bin/Release.
    $bin = Join-Path $root 'build_aot/bin'
    $release = Join-Path $bin 'Release'
    foreach ($dll in @('avcodec-61.dll', 'avutil-59.dll', 'swresample-5.dll')) {
        $source = Join-Path $bin $dll
        if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
            throw "Bundled FFmpeg runtime missing: $source"
        }
        Copy-Item -LiteralPath $source -Destination $release -Force
        Write-Host "Deployed $dll"
    }
    Get-ChildItem -LiteralPath $bin -File -Filter 'FFmpeg*.txt' |
        ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $release -Force }
    Copy-Item -LiteralPath $sdl.RuntimeDll -Destination (Join-Path $release 'SDL3.dll') -Force
    Write-Host 'Deployed SDL3.dll'
    & "$PSScriptRoot/Assert-Runtime.ps1"
    Write-Host "Release output: $release"
} finally { Pop-Location }
