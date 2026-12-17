Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$ptt = Join-Path $PSScriptRoot 'ptt\PttHold.ps1'
$audio = Join-Path $PSScriptRoot '..\..\src\audio\mod.rs'
if (-not (Test-Path $ptt)) { throw "missing ptt" }
if (-not (Test-Path $audio)) { throw "missing audio mod" }
$t = Get-Content -Raw $audio
if ($t -notmatch 'pcm_from_wav') { throw 'pcm_from_wav missing' }
if ($t -notmatch 'is_silence') { throw 'is_silence missing' }
$gui = Get-Content -Raw (Join-Path $PSScriptRoot '..\shell\FreefallGui.ps1')
if ($gui -notmatch 'Push to talk') { throw 'PTT menu missing' }
if ($gui -notmatch '--stt') { throw 'stt wiring missing' }
Write-Host 'smoke-voice ok'
exit 0
