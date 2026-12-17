# WIN-DRIVE unit smoke without rebuilding freefall-windows.exe (no MSVC locally).
# Checks consent helpers exist and FreefallGui wires drive mode.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$consent = Join-Path $PSScriptRoot 'ConsentDialog.ps1'
$pill = Join-Path $PSScriptRoot 'ConfirmPill.ps1'
$gui = Join-Path $PSScriptRoot '..\shell\FreefallGui.ps1'
foreach ($p in @($consent, $pill, $gui)) {
    if (-not (Test-Path $p)) { throw "missing $p" }
}

$guiText = Get-Content -Raw $gui
if ($guiText -notmatch "Drive task") { throw "FreefallGui missing Drive task menu" }
if ($guiText -notmatch "--consent-ui") { throw "FreefallGui missing --consent-ui wiring" }
if ($guiText -notmatch "ConsentDialog") { throw "FreefallGui missing ConsentDialog launch" }

# Core source must allow drive with --consent-ui (CI builds the binary).
$runner = Join-Path $PSScriptRoot '..\..\..\core\src\runner.rs'
$runnerText = Get-Content -Raw $runner
if ($runnerText -notmatch 'consent_ui') { throw "runner.rs missing consent_ui" }
if ($runnerText -notmatch 'AskUi') {
    $safety = Join-Path $PSScriptRoot '..\..\..\core\src\safety.rs'
    $st = Get-Content -Raw $safety
    if ($st -notmatch 'AskUi') { throw "ConfirmPolicy::AskUi missing" }
}

Write-Host "smoke-drive-args ok (helpers + wiring)"
exit 0
