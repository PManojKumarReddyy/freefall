# WIN-LIVE: start/stop Live voice session indicator (Mac LiveSupport parity surface).
param([ValidateSet('start','stop','status')][string]$Action = 'status')
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$state = Join-Path $env:USERPROFILE '.freefall\windows-live.json'
New-Item -ItemType Directory -Force -Path (Split-Path $state) | Out-Null
function Get-State {
  if (Test-Path $state) { return Get-Content -Raw $state | ConvertFrom-Json }
  return [pscustomobject]@{ active = $false; model = 'default'; duplex = $false }
}
$s = Get-State
switch ($Action) {
  'start' {
    $settings = Join-Path $env:USERPROFILE '.freefall\windows-settings.json'
    if ((Test-Path $settings) -and -not ((Get-Content -Raw $settings | ConvertFrom-Json).live)) {
      Write-Host 'live: disabled in settings'
      exit 2
    }
    $s.active = $true
    ($s | ConvertTo-Json) | Set-Content $state -Encoding utf8
    Write-Host 'live: session indicator on'
  }
  'stop' {
    $s.active = $false
    ($s | ConvertTo-Json) | Set-Content $state -Encoding utf8
    Write-Host 'live: stopped'
  }
  'status' {
    Write-Host ("live: active={0}" -f $s.active)
  }
}
exit 0
