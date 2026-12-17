Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$p = Join-Path $PSScriptRoot 'LiveSession.ps1'
& powershell -NoProfile -ExecutionPolicy Bypass -File $p -Action status
& powershell -NoProfile -ExecutionPolicy Bypass -File $p -Action start
& powershell -NoProfile -ExecutionPolicy Bypass -File $p -Action stop
$gui = Get-Content -Raw (Join-Path $PSScriptRoot '..\shell\FreefallGui.ps1')
if ($gui -notmatch 'Live voice') { throw 'Live menu missing' }
Write-Host 'smoke-live ok'
exit 0
