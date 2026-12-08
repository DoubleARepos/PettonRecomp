[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'launcher/main.cpp'
$exe = Join-Path $root 'PettonSetup.exe'
$obj = Join-Path $root 'launcher/main.obj'

if (-not (Get-Command cl.exe -ErrorAction SilentlyContinue)) {
    throw 'Run this script from the x64 Native Tools environment for VS 2022.'
}

if ($env:VSCMD_ARG_TGT_ARCH -ne 'x64') {
    throw 'The x64 compiler environment is required.'
}

Write-Host '[BUILD] Compiling PettonSetup.exe...'

& cl.exe `
    /nologo `
    /std:c++17 `
    /EHsc `
    /O2 `
    /MT `
    "/Fo$obj" `
    "/Fe:$exe" `
    $source `
    /link `
    /SUBSYSTEM:WINDOWS `
    /ENTRY:wmainCRTStartup `
    /MANIFEST:EMBED `
    "/MANIFESTUAC:level='asInvoker' uiAccess='false'" `
    /MACHINE:X64

if ($LASTEXITCODE -ne 0) {
    throw 'Launcher compilation failed.'
}

if (-not (Test-Path $exe -PathType Leaf)) {
    throw 'PettonSetup.exe was not produced.'
}

Remove-Item $obj -Force -ErrorAction SilentlyContinue

Write-Host '[OK] PettonSetup.exe compiled successfully.' `
    -ForegroundColor Green

Get-FileHash $exe -Algorithm SHA256