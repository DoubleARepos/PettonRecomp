
[CmdletBinding()]
param(
    [string]$SDL3Dir
)

$ErrorActionPreference = 'Stop'
$missing = @()

function Test-Dependency {
    param(
        [string]$Name,
        [bool]$Available,
        [string]$Details
    )

    if ($Available) {
        Write-Host "[OK] $Name" -ForegroundColor Green
    }
    else {
        Write-Host "[MISSING] $Name" -ForegroundColor Red
        Write-Host "          $Details"
        $script:missing += $Name
    }
}

Write-Host ""
Write-Host "========================================"
Write-Host " PettonRecomp Dependency Check"
Write-Host "========================================"
Write-Host ""

# Restore persistent paths in this process only; preserve inherited paths first.
function Add-ToolPath {
    param([string]$Directory)
    if ($Directory -and (Test-Path -LiteralPath $Directory -PathType Container)) {
        if (($env:Path -split ';') -notcontains $Directory) {
            $env:Path = "$Directory;$env:Path"
        }
    }
}
$paths = @($env:Path, [Environment]::GetEnvironmentVariable('Path','Machine'),
    [Environment]::GetEnvironmentVariable('Path','User'))
$env:Path = (($paths -join ';') -split ';' | ForEach-Object {
    [Environment]::ExpandEnvironmentVariables($_.Trim())
} | Where-Object { $_ } | Select-Object -Unique) -join ';'

# Visual Studio 2022 C++ tools
$vswhere = Join-Path ${env:ProgramFiles(x86)} `
    "Microsoft Visual Studio\Installer\vswhere.exe"

$vsPath = $null

if (Test-Path $vswhere) {
    $vsPath = & $vswhere `
        -latest `
        -products '*' `
        -version '[17.0,18.0)' `
        -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 `
        -property installationPath
}

Test-Dependency `
    -Name "Visual Studio 2022 C++ Build Tools" `
    -Available ([bool]$vsPath) `
    -Details "https://visualstudio.microsoft.com/downloads/"

# CMake: prefer PATH, then standalone and VS-bundled installations.
if (-not (Get-Command cmake.exe -ErrorAction SilentlyContinue)) {
    $cmakeCandidates = @()
    if ($env:ProgramFiles) {
        $cmakeCandidates += Join-Path $env:ProgramFiles 'CMake\bin'
    }
    if ($vsPath) {
        $cmakeCandidates += Join-Path $vsPath 'Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin'
    }
    foreach ($dir in $cmakeCandidates) {
        if (Test-Path -LiteralPath (Join-Path $dir 'cmake.exe') -PathType Leaf) {
            Add-ToolPath $dir
            break
        }
    }
}
$cmake = Get-Command cmake.exe -ErrorAction SilentlyContinue
Test-Dependency -Name 'CMake' -Available ([bool]$cmake) -Details 'Install CMake or the Visual Studio CMake tools component.'
if ($cmake) { Write-Host "          $($cmake.Source)" }

# Vulkan SDK: validate actual SDK files, not just the environment variable.
$vulkanOK = $false
$vulkanCandidates = @($env:VULKAN_SDK,
    [Environment]::GetEnvironmentVariable('VULKAN_SDK','User'),
    [Environment]::GetEnvironmentVariable('VULKAN_SDK','Machine'))
foreach ($candidate in $vulkanCandidates) {
    if (-not $candidate) { continue }
    $candidate = [Environment]::ExpandEnvironmentVariables($candidate)
    if ((Test-Path -LiteralPath (Join-Path $candidate 'Include\vulkan\vulkan.h') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $candidate 'Lib\vulkan-1.lib') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $candidate 'Bin\glslangValidator.exe') -PathType Leaf)) {
        $env:VULKAN_SDK = $candidate
        Add-ToolPath (Join-Path $candidate 'Bin')
        $vulkanOK = $true
        break
    }
}
Test-Dependency -Name 'Vulkan SDK' -Available $vulkanOK -Details 'Install the Vulkan SDK or configure VULKAN_SDK.'
if ($vulkanOK) { Write-Host "          $env:VULKAN_SDK" }

# Git
Test-Dependency `
    -Name "Git" `
    -Available ([bool](Get-Command git.exe -ErrorAction SilentlyContinue)) `
    -Details "https://git-scm.com/download/win"

# Python 3
$pythonOK = $false

if (Get-Command python.exe -ErrorAction SilentlyContinue) {
    $version = & python.exe --version 2>&1
    $pythonOK = ($LASTEXITCODE -eq 0 -and
                 "$version" -match '^Python 3\.')
}

Test-Dependency `
    -Name "Python 3" `
    -Available $pythonOK `
    -Details "https://www.python.org/downloads/"

# SDL3
if (-not $SDL3Dir -and $env:SDL3_DIR) {
    $SDL3Dir = $env:SDL3_DIR
}

if ($SDL3Dir) {
    $sdlOK = (
        (Test-Path (Join-Path $SDL3Dir "SDL3Config.cmake")) -or
        (Test-Path (Join-Path $SDL3Dir "sdl3-config.cmake"))
    )

    Test-Dependency `
        -Name "SDL3 development package" `
        -Available $sdlOK `
        -Details "SDL3_DIR must point to its CMake configuration directory."
}
else {
    Test-Dependency -Name "SDL3 development package" -Available $false -Details "Run Resolve-SDL3.ps1 first."
}

# FFmpeg
Write-Host "[BUNDLED] FFmpeg" -ForegroundColor Cyan

Write-Host ""

if ($missing.Count -gt 0) {
    Write-Host "Missing required dependencies:" -ForegroundColor Red

    foreach ($item in $missing) {
        Write-Host " - $item"
    }

    throw "Dependency check failed. Install the missing tools and retry."
}

Write-Host "Dependency preflight passed." -ForegroundColor Green
Write-Host ""
