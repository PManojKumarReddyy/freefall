# WIN-OVL guide overlay (Win32 layered window via WinForms TopMost transparent form).
param([ValidateSet('show','hide')][string]$Action = 'show',[string]$Label = 'Freefall guide')
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$marker = Join-Path $env:TEMP 'freefall-overlay.pid'
if ($Action -eq 'hide') {
  if (Test-Path $marker) {
    $pid = [int](Get-Content $marker)
    Stop-Process -Id $pid -Force -ErrorAction SilentlyContinue
    Remove-Item $marker -Force -ErrorAction SilentlyContinue
  }
  Write-Host 'overlay: hidden'
  exit 0
}
$form = New-Object System.Windows.Forms.Form
$form.Text = 'Freefall overlay'
$form.FormBorderStyle = 'None'
$form.TopMost = $true
$form.ShowInTaskbar = $false
$form.BackColor = [Drawing.Color]::Yellow
$form.Opacity = 0.35
$form.Bounds = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$lbl = New-Object System.Windows.Forms.Label
$lbl.Text = $Label
$lbl.Dock = 'Top'
$lbl.Height = 40
$form.Controls.Add($lbl)
$form.Add_Shown({ $form.Activate(); [IO.File]::WriteAllText($marker, $PID) })
# Non-blocking: show briefly then auto-close for smoke; tray can re-show.
$form.Show()
Start-Sleep -Milliseconds 400
$form.Close()
Write-Host 'overlay: visible then cleared'
exit 0
