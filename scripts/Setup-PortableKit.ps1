[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$kit = Join-Path $root 'PortableKit'
$pin = '33800c4060c53f3233e08f8ab2cc4590a0872063'
$patch = Join-Path $root 'patches/portablekit-compat.patch'
function Invoke-GitChecked {
    & git @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed ($LASTEXITCODE): $args" }
}
if (-not (Test-Path -LiteralPath $kit)) {
    Invoke-GitChecked clone --no-checkout https://github.com/TeamGDB/PortableKit.git $kit
    Invoke-GitChecked -C $kit checkout --detach $pin
}
$head = (& git -C $kit rev-parse HEAD)
if ($LASTEXITCODE -ne 0 -or $head -ne $pin) { throw 'PortableKit checkout is not at the pinned revision; use a fresh release workspace.' }
Invoke-GitChecked -C $kit submodule update --init --recursive
# A failed reverse check is expected for a fresh checkout. In Windows
# PowerShell, redirected native stderr can become a terminating error under Stop.
function Test-CompatibilityPatchApplied {
    $ErrorActionPreference = 'Continue'
    $PSNativeCommandUseErrorActionPreference = $false
    & git -C $kit apply --reverse --check $patch 2>$null | Out-Null
    return ($LASTEXITCODE -eq 0)
}
if (Test-CompatibilityPatchApplied) { Write-Host 'Compatibility patch already applied.'; return }
Invoke-GitChecked -C $kit apply --check $patch
Invoke-GitChecked -C $kit apply $patch
Write-Host 'Pinned PortableKit prepared.'
