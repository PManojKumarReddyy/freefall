# WIN-DRIVE confirmation pill (Cancel / Now). No admin.
# Args: summary text. Exit 0 = Now (approve), 1 = Cancel (deny).
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$SummaryParts
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$summary = ($SummaryParts -join ' ').Trim()
if (-not $summary) { $summary = 'Allow this Freefall action?' }

$form = New-Object System.Windows.Forms.Form
$form.Text = "Freefall confirm"
$form.Width = 420
$form.Height = 160
$form.StartPosition = 'CenterScreen'
$form.FormBorderStyle = 'FixedDialog'
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.TopMost = $true

$lbl = New-Object System.Windows.Forms.Label
$lbl.Text = $summary
$lbl.Dock = 'Top'
$lbl.Height = 70
$lbl.Padding = New-Object System.Windows.Forms.Padding(12)

$now = New-Object System.Windows.Forms.Button
$now.Text = "Now"
$now.Width = 90
$now.Height = 30
$now.Top = 80
$now.Left = 200
$now.DialogResult = [System.Windows.Forms.DialogResult]::Yes

$cancel = New-Object System.Windows.Forms.Button
$cancel.Text = "Cancel"
$cancel.Width = 90
$cancel.Height = 30
$cancel.Top = 80
$cancel.Left = 300
$cancel.DialogResult = [System.Windows.Forms.DialogResult]::No

$form.Controls.Add($lbl)
$form.Controls.Add($now)
$form.Controls.Add($cancel)
$form.AcceptButton = $now
$form.CancelButton = $cancel

$result = $form.ShowDialog()
if ($result -eq [System.Windows.Forms.DialogResult]::Yes) {
    exit 0
}
exit 1
