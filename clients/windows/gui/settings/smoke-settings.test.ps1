# WIN-SET smoke: settings serialization without touching real Credential Manager.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$tmp = Join-Path $env:TEMP ("freefall-settings-smoke-" + [guid]::NewGuid().ToString('n'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$cfgPath = Join-Path $tmp 'windows-settings.json'
$obj = @{
    provider = 'demo'
    stt = ''
    live = $false
    overlays = $true
    opencode_base_url = 'http://127.0.0.1:4096/v1'
    app_notes = @{ notepad = 'prefer short replies' }
}
($obj | ConvertTo-Json -Depth 5) | Set-Content -Path $cfgPath -Encoding utf8
$round = Get-Content -Raw $cfgPath | ConvertFrom-Json
if ($round.provider -ne 'demo') { throw 'provider lost' }
if ($round.opencode_base_url -notmatch '4096') { throw 'base url lost' }
if ($round.app_notes.notepad -notmatch 'short') { throw 'app note lost' }

$onboard = Join-Path $PSScriptRoot '..\onboarding\Onboarding.ps1'
$settings = Join-Path $PSScriptRoot 'SettingsForm.ps1'
if (-not (Test-Path $onboard)) { throw "missing $onboard" }
if (-not (Test-Path $settings)) { throw "missing $settings" }
$gui = Get-Content -Raw (Join-Path $PSScriptRoot '..\shell\FreefallGui.ps1')
if ($gui -notmatch 'Settings') { throw 'FreefallGui missing Settings menu' }
if ($gui -notmatch 'Onboarding') { throw 'FreefallGui missing Onboarding hook' }

Remove-Item -Recurse -Force $tmp
Write-Host 'smoke-settings ok'
exit 0
