# Fails unless FREEFALL_CONFIRM_UI set_var is wrapped in unsafe (edition 2024).
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$src = Get-Content -Raw (Join-Path $PSScriptRoot 'src\runner.rs')
if ($src -notmatch 'unsafe\s*\{\s*std::env::set_var\("FREEFALL_CONFIRM_UI"') {
    Write-Host 'RED: set_var missing unsafe block'
    exit 1
}
Write-Host 'GREEN: set_var uses unsafe block'
exit 0
