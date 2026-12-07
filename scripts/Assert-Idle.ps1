$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$release = Join-Path $root 'build_aot/bin/Release'
if (-not (Test-Path $release)) { return }
$prefix = (Resolve-Path $release).Path.TrimEnd('\') + '\'
foreach ($p in (Get-Process)) {
    $path = $null
    try { $path = $p.Path } catch {}
    if ($path -and $path.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) {
        throw "Close $($p.ProcessName) (PID $($p.Id)) before continuing."
    }
}
foreach ($file in (Get-ChildItem $release -File | Where-Object { $_.Extension -in @('.exe','.dll') })) {
    try { $stream = [IO.File]::Open($file.FullName,'Open','ReadWrite','None'); $stream.Dispose() }
    catch { throw "Cannot access $($file.FullName). Close the game or other process using it and retry. $($_.Exception.Message)" }
}
