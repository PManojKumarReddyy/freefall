# WIN-DRIVE disclosure dialog (Mac Disclosure.Consent parity). No admin.
# Exit 0 = Accept, 1 = Decline. Writes %USERPROFILE%\.freefall\win-drive-consent.json
# when accepted (binds disclosure version + optional owner token).
param(
    [string]$DisclosureText = "",
    [string]$OwnerToken = "",
    [string]$DisclosureVersion = "freefall-0.3.0-win-drive-1"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

if (-not $DisclosureText) {
    $DisclosureText = @"
Freefall will share your screen (or a Private app window) with the AI services configured for this brain until the run ends. Windows draws a yellow border around what is shared. Press Esc twice to stop. Esc twice may not reach Freefall while an administrator window has focus.
"@
}

$form = New-Object System.Windows.Forms.Form
$form.Text = "Freefall disclosure"
$form.Width = 520
$form.Height = 320
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false

$box = New-Object System.Windows.Forms.TextBox
$box.Multiline = $true
$box.ReadOnly = $true
$box.ScrollBars = 'Vertical'
$box.Dock = 'Top'
$box.Height = 200
$box.Text = $DisclosureText

$accept = New-Object System.Windows.Forms.Button
$accept.Text = "Accept"
$accept.Width = 100
$accept.Height = 32
$accept.Top = 220
$accept.Left = 280
$accept.DialogResult = [System.Windows.Forms.DialogResult]::OK

$decline = New-Object System.Windows.Forms.Button
$decline.Text = "Decline"
$decline.Width = 100
$decline.Height = 32
$decline.Top = 220
$decline.Left = 390
$decline.DialogResult = [System.Windows.Forms.DialogResult]::Cancel

$form.Controls.Add($box)
$form.Controls.Add($accept)
$form.Controls.Add($decline)
$form.AcceptButton = $accept
$form.CancelButton = $decline

$result = $form.ShowDialog()
if ($result -ne [System.Windows.Forms.DialogResult]::OK) {
    exit 1
}

$dir = Join-Path $env:USERPROFILE '.freefall'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
$record = @{
    disclosure_version = $DisclosureVersion
    accepted_at = (Get-Date).ToUniversalTime().ToString('o')
    owner_token_prefix = if ($OwnerToken.Length -ge 8) { $OwnerToken.Substring(0, 8) } else { '' }
}
$path = Join-Path $dir 'win-drive-consent.json'
($record | ConvertTo-Json -Compress) | Set-Content -Path $path -Encoding utf8
Write-Host "consent: accepted ($DisclosureVersion)"
exit 0
