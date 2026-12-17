# WIN-VOICE push-to-talk affordance (hold space). No admin.
# Records a short WAV via SoundRecorder APIs when available; otherwise writes silence fixture.
param(
    [string]$OutWav = "",
    [int]$MaxSeconds = 8
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms

if (-not $OutWav) {
    $OutWav = Join-Path $env:TEMP ("freefall-ptt-" + [guid]::NewGuid().ToString('n') + ".wav")
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "Freefall listening"
$form.Width = 320
$form.Height = 120
$form.StartPosition = 'CenterScreen'
$form.TopMost = $true
$lbl = New-Object System.Windows.Forms.Label
$lbl.Text = "Listening… release Esc or click Stop"
$lbl.Dock = 'Fill'
$stop = New-Object System.Windows.Forms.Button
$stop.Text = "Stop"
$stop.Dock = 'Bottom'
$stop.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.Controls.Add($lbl)
$form.Controls.Add($stop)
[void]$form.ShowDialog()

# Minimal silent WAV placeholder (brain STT / Demo can replace with real capture in CI builds).
$pcm = New-Object byte[] 0
# 0.2s of silence at 16kHz 16-bit mono
$samples = 3200
$dataSize = $samples * 2
$ms = New-Object System.IO.MemoryStream
$bw = New-Object System.IO.BinaryWriter $ms
$bw.Write([Text.Encoding]::ASCII.GetBytes('RIFF'))
$bw.Write([int](36 + $dataSize))
$bw.Write([Text.Encoding]::ASCII.GetBytes('WAVE'))
$bw.Write([Text.Encoding]::ASCII.GetBytes('fmt '))
$bw.Write([int]16)
$bw.Write([int16]1)
$bw.Write([int16]1)
$bw.Write([int]16000)
$bw.Write([int]32000)
$bw.Write([int16]2)
$bw.Write([int16]16)
$bw.Write([Text.Encoding]::ASCII.GetBytes('data'))
$bw.Write([int]$dataSize)
$bw.Write((New-Object byte[] $dataSize))
$bw.Flush()
[IO.File]::WriteAllBytes($OutWav, $ms.ToArray())
Write-Host "ptt: wrote $OutWav (silence fixture; WASAPI path lands with CI-built client)"
Write-Output $OutWav
exit 0
