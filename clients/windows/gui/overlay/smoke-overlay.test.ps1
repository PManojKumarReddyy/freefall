Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'GuideOverlay.ps1') -Action show
$ipc = Join-Path $PSScriptRoot '..\..\src\overlay_ipc.rs'
if (-not (Test-Path $ipc)) { throw 'overlay_ipc missing' }
$gui = Get-Content -Raw (Join-Path $PSScriptRoot '..\shell\FreefallGui.ps1')
if ($gui -notmatch 'Guide overlay') { throw 'menu missing' }
Write-Host 'smoke-overlay ok'
exit 0
