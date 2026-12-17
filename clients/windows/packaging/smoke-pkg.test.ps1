Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$wxs = Get-Content -Raw (Join-Path $PSScriptRoot 'Freefall.wxs')
if ($wxs -notmatch 'freefall-gui\.cmd') { throw 'wxs still points at freefall.cmd' }
$check = Get-Content -Raw (Join-Path $PSScriptRoot 'check-msi.ps1')
if ($check -notmatch 'freefall-gui\.cmd') { throw 'check-msi not updated' }
if (-not (Test-Path (Join-Path $PSScriptRoot 'freefall-gui.cmd'))) { throw 'packaging freefall-gui.cmd missing' }
Write-Host 'smoke-pkg ok'
exit 0
