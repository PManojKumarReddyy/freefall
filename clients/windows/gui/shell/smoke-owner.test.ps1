# WIN-SHEL smoke: owner token handshake, brain verified, owned brain stopped (rerunnable).
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File smoke-owner.test.ps1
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
    Stop-OwnedBrain
    exit 1
}
Stop-OwnedBrain
Start-Sleep -Milliseconds 500
$after = Test-BrainReady -ClientExe $client
if ($after -eq 0 -or $after -eq 3) {
    Write-Error "Stop-OwnedBrain left a brain answering --fake with exit $after"
    exit 1
}
Write-Host ("smoke-owner ok ms={0} token_len={1} brain_stopped={2}" -f $sw.ElapsedMilliseconds, $env:FREEFALL_OWNER_TOKEN.Length, $after)
exit 0
