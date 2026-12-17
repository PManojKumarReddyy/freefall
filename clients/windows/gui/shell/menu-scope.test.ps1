# Regression for WIN-SHEL B1: FreefallGui Add-MenuItem must capture $action via GetNewClosure.
# Asserts the product source, then exercises the same click pattern under StrictMode.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$gui = Join-Path $PSScriptRoot 'FreefallGui.ps1'
$src = Get-Content -Raw $gui
if ($src -notmatch 'add_Click\(\{\s*&\s*\$action\s*\}\.GetNewClosure\(\)\)') {
    Write-Error 'FreefallGui.ps1 Add-MenuItem is missing .GetNewClosure() on the click handler'
    exit 1
}

Add-Type -AssemblyName System.Windows.Forms
$script:ran = @()
$menu = New-Object System.Windows.Forms.ContextMenuStrip

function Add-MenuItem([string]$text, [scriptblock]$action) {
    $item = New-Object System.Windows.Forms.ToolStripMenuItem $text
    $item.add_Click({ & $action }.GetNewClosure()) | Out-Null
    [void]$menu.Items.Add($item)
}

Add-MenuItem 'Dry-run task...' { $script:ran += 'dry-run' }
Add-MenuItem 'Quit Freefall shell' { $script:ran += 'quit' }

foreach ($item in @($menu.Items)) {
    if ($item -isnot [System.Windows.Forms.ToolStripMenuItem]) { continue }
    try {
        $item.PerformClick()
    } catch {
        Write-Error ("click '{0}': {1}" -f $item.Text, $_.Exception.Message)
        exit 1
    }
}

$joined = ($script:ran -join ',')
if ($joined -ne 'dry-run,quit') {
    Write-Error "expected dry-run,quit got $joined"
    exit 1
}
Write-Host "menu-scope ok actions=$joined"
exit 0
