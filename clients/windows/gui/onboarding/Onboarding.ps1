# WIN-SET first-run onboarding. Demo provider path. No admin.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$marker = Join-Path $env:USERPROFILE '.freefall\windows-onboarded.json'
$config = Join-Path $env:USERPROFILE '.freefall\windows-settings.json'

if (Test-Path $marker) {
    Write-Host "onboarding: already complete"
    exit 0
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "Freefall setup"
$form.Width = 480
$form.Height = 280
$form.StartPosition = 'CenterScreen'

$lbl = New-Object System.Windows.Forms.Label
$lbl.Text = "Welcome. Choose Demo to try Freefall without an API key, or OpenAI-compatible (OpenCode) to paste a key later in Settings."
$lbl.Left = 12
$lbl.Top = 12
$lbl.Width = 440
$lbl.Height = 80
$form.Controls.Add($lbl)

$demo = New-Object System.Windows.Forms.RadioButton
$demo.Text = "Demo provider"
$demo.Left = 24
$demo.Top = 100
$demo.Width = 200
$demo.Checked = $true
$form.Controls.Add($demo)

$oai = New-Object System.Windows.Forms.RadioButton
$oai.Text = "OpenAI-compatible / OpenCode"
$oai.Left = 24
$oai.Top = 130
$oai.Width = 280
$form.Controls.Add($oai)

$ok = New-Object System.Windows.Forms.Button
$ok.Text = "Continue"
$ok.Left = 260
$ok.Top = 190
$ok.Width = 90
$ok.DialogResult = [System.Windows.Forms.DialogResult]::OK
$form.Controls.Add($ok)

$cancel = New-Object System.Windows.Forms.Button
$cancel.Text = "Cancel"
$cancel.Left = 360
$cancel.Top = 190
$cancel.Width = 90
$cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel
$form.Controls.Add($cancel)

if ($form.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) {
    Write-Host "onboarding: cancelled"
    exit 1
}

$provider = if ($oai.Checked) { 'openai-compatible' } else { 'demo' }
$dir = Join-Path $env:USERPROFILE '.freefall'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$settings = @{
    provider = $provider
    stt = ''
    live = $false
    overlays = $true
    opencode_base_url = ''
    app_notes = @{ notepad = '' }
}
($settings | ConvertTo-Json -Depth 5) | Set-Content -Path $config -Encoding utf8
@{ completed_at = (Get-Date).ToUniversalTime().ToString('o'); provider = $provider } |
    ConvertTo-Json | Set-Content -Path $marker -Encoding utf8
Write-Host "onboarding: complete provider=$provider"
exit 0
