# WIN-SHEL smoke: owner token handshake and brain verified (no tray loop).
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File smoke-owner.ps1
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

. (Join-Path $PSScriptRoot 'FreefallGui.ps1')

$env:FREEFALL_ROOT = if ($env:FREEFALL_ROOT) {
    $env:FREEFALL_ROOT
} else {
    Join-Path $env:USERPROFILE 'tools\Freefall\PFiles64\Freefall'
}

$root = Resolve-FreefallRoot
$client = Join-Path $root 'bin\freefall-windows.exe'
if (-not (Test-Path $client)) { throw "missing client at $client" }

$sw = [Diagnostics.Stopwatch]::StartNew()
$ok = Ensure-Brain -Root $root -ClientExe $client
$sw.Stop()
if (-not $ok) {
    Write-Error "Ensure-Brain failed"
    exit 1
}
if (-not $env:FREEFALL_OWNER_TOKEN) {
    Write-Error "FREEFALL_OWNER_TOKEN missing after Ensure-Brain"
    exit 1
}
$fake = Test-BrainReady -ClientExe $client
if ($fake -ne 0) {
    Write-Error "post-verify --fake exited $fake"
    exit 1
}
Write-Host ("smoke-owner ok ms={0} token_len={1}" -f $sw.ElapsedMilliseconds, $env:FREEFALL_OWNER_TOKEN.Length)
exit 0
