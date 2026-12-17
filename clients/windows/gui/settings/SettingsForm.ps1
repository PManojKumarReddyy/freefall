# WIN-SET settings surface. No admin. Keys go to Credential Manager, never logs.
param(
    [string]$ConfigPath = ""
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

if (-not $ConfigPath) {
    $ConfigPath = Join-Path $env:USERPROFILE '.freefall\windows-settings.json'
}

function Read-Settings {
    if (Test-Path $ConfigPath) {
        return Get-Content -Raw $ConfigPath | ConvertFrom-Json
    }
    return [pscustomobject]@{
        provider = 'demo'
        stt = ''
        live = $false
        overlays = $true
        opencode_base_url = ''
        app_notes = @{}
    }
}

function Write-Settings($obj) {
    $dir = Split-Path $ConfigPath -Parent
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    ($obj | ConvertTo-Json -Depth 6) | Set-Content -Path $ConfigPath -Encoding utf8
}

function Set-ProviderSecret([string]$Target, [string]$Secret) {
    if (-not $Secret) { return }
    # cmdkey stores a generic credential; never Write-Host the secret.
    cmdkey /generic:$Target /user:freefall /pass:$Secret | Out-Null
}

$cfg = Read-Settings
$before = ($cfg | ConvertTo-Json -Depth 6)

$form = New-Object System.Windows.Forms.Form
$form.Text = "Freefall settings"
$form.Width = 520
$form.Height = 420
$form.StartPosition = 'CenterScreen'

$y = 12
function Add-LabeledText([string]$label, [string]$value, [int]$top) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $label
    $l.Left = 12
    $l.Top = $top
    $l.Width = 160
    $t = New-Object System.Windows.Forms.TextBox
    $t.Left = 180
    $t.Top = $top
    $t.Width = 300
    $t.Text = $value
    $form.Controls.Add($l)
    $form.Controls.Add($t)
    return $t
}

$provider = Add-LabeledText "Provider (demo|openai-compatible)" $cfg.provider $y
$y += 32
$keyBox = Add-LabeledText "API key (Credential Manager)" "" $y
$keyBox.UseSystemPasswordChar = $true
$y += 32
$baseUrl = Add-LabeledText "OpenCode / base URL" ([string]$cfg.opencode_base_url) $y
$y += 32
$stt = Add-LabeledText "STT engine (optional)" ([string]$cfg.stt) $y
$y += 36

$live = New-Object System.Windows.Forms.CheckBox
$live.Text = "Live voice enabled (placeholder until WIN-LIVE)"
$live.Left = 12
$live.Top = $y
$live.Width = 400
$live.Checked = [bool]$cfg.live
$form.Controls.Add($live)
$y += 28

$ovl = New-Object System.Windows.Forms.CheckBox
$ovl.Text = "Overlays enabled (placeholder until WIN-OVL)"
$ovl.Left = 12
$ovl.Top = $y
$ovl.Width = 400
$ovl.Checked = [bool]$cfg.overlays
$form.Controls.Add($ovl)
$y += 36

$notes = Add-LabeledText "App note for notepad" $(if ($cfg.app_notes.notepad) { [string]$cfg.app_notes.notepad } else { '' }) $y
$y += 40

$save = New-Object System.Windows.Forms.Button
$save.Text = "Save"
$save.Left = 280
$save.Top = $y
$save.Width = 90
$save.DialogResult = [System.Windows.Forms.DialogResult]::OK

$cancel = New-Object System.Windows.Forms.Button
$cancel.Text = "Cancel"
$cancel.Left = 380
$cancel.Top = $y
$cancel.Width = 90
$cancel.DialogResult = [System.Windows.Forms.DialogResult]::Cancel

$form.Controls.Add($save)
$form.Controls.Add($cancel)
$form.AcceptButton = $save
$form.CancelButton = $cancel

$result = $form.ShowDialog()
if ($result -ne [System.Windows.Forms.DialogResult]::OK) {
    # Cancel leaves prior values: rewrite unchanged file only if missing.
    if (-not (Test-Path $ConfigPath)) { Write-Settings $cfg }
    Write-Host "settings: cancelled"
    exit 0
}

$cfg.provider = $provider.Text.Trim()
$cfg.opencode_base_url = $baseUrl.Text.Trim()
$cfg.stt = $stt.Text.Trim()
$cfg.live = $live.Checked
$cfg.overlays = $ovl.Checked
if (-not $cfg.app_notes) { $cfg | Add-Member -NotePropertyName app_notes -NotePropertyValue (@{}) -Force }
$notesMap = @{}
if ($cfg.app_notes -is [hashtable]) { $notesMap = $cfg.app_notes }
elseif ($cfg.app_notes.PSObject) {
    $cfg.app_notes.PSObject.Properties | ForEach-Object { $notesMap[$_.Name] = $_.Value }
}
$notesMap['notepad'] = $notes.Text
$cfg.app_notes = $notesMap

Write-Settings $cfg
if ($keyBox.Text) {
    Set-ProviderSecret -Target "Freefall/Provider/$($cfg.provider)" -Secret $keyBox.Text
    if ($cfg.provider -eq 'openai-compatible') {
        # Also expose for current process / brain without printing.
        $env:OPENAI_COMPATIBLE_API_KEY = $keyBox.Text
    }
}
Write-Host "settings: saved provider=$($cfg.provider)"
exit 0
