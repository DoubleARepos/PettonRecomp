$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$release = Join-Path $root 'build_aot/bin/Release'
foreach ($name in @('PettonRecomp.exe','SDL3.dll','avcodec-61.dll','avutil-59.dll','swresample-5.dll')) {
    $path = Join-Path $release $name
    if (-not (Test-Path -LiteralPath $path -PathType Leaf) -or (Get-Item -LiteralPath $path).Length -eq 0) { throw "Missing or empty runtime file: $path. Run PettonSetup.exe --prepare first." }
}
