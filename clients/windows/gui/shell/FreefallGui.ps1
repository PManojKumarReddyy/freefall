# Freefall Windows GUI shell (WIN-SHEL).
# Per-user tray using WinForms NotifyIcon. No admin. No VS Build Tools.
# Starts the bundled brain with an owner token, then runs freefall-windows.exe.
#
# Usage (from an extracted MSI tree or this packaging folder):
#   powershell -NoProfile -ExecutionPolicy Bypass -File FreefallGui.ps1
# Optional env:
#   FREEFALL_ROOT  - tree that contains bin\freefall-windows.exe and freefall-brain.cmd
#   FREEFALL_PROVIDER, OPENAI_COMPATIBLE_API_KEY, FREEFALL_STT as for the brain

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Process started by this shell (cmd wrapper). Null when we attached to an existing brain.
$script:OwnedBrainProcess = $null
$script:BrainWatch = $null

function Resolve-FreefallRoot {
    if ($env:FREEFALL_ROOT -and (Test-Path (Join-Path $env:FREEFALL_ROOT 'bin\freefall-windows.exe'))) {
        return (Resolve-Path $env:FREEFALL_ROOT).Path
    }
    $here = $PSScriptRoot
    $candidates = @(
        $here,
        (Join-Path $here '..\..\..\packaging'),
        (Join-Path $env:USERPROFILE 'tools\Freefall\PFiles64\Freefall'),
        (Split-Path $here -Parent)
    )
    foreach ($c in $candidates) {
        if (-not $c) { continue }
        $exe = Join-Path $c 'bin\freefall-windows.exe'
        if (Test-Path $exe) { return (Resolve-Path $c).Path }
    }
    # Dev layout: packaging next to scripts when copied into MSI-shaped tree
    $pack = Join-Path $here '..\..\packaging'
    if (Test-Path (Join-Path $pack 'freefall-brain.cmd')) {
        return (Resolve-Path $pack).Path
    }
    throw "FREEFALL_ROOT not set and freefall-windows.exe not found near $here. Extract the MSI with msiexec /a ... TARGETDIR=%USERPROFILE%\tools\Freefall (no admin)."
}

function New-OwnerToken {
    param([string]$PythonExe)
    & $PythonExe -I -B -c "import secrets; print(secrets.token_hex(32))"
}

function Test-BrainReady {
    param([string]$ClientExe)
    $p = Start-Process -FilePath $ClientExe -ArgumentList '--fake' -PassThru -WindowStyle Hidden -Wait
    return $p.ExitCode
}

function Stop-OwnedBrain {
    if ($null -eq $script:OwnedBrainProcess) { return }
    try {
        if (-not $script:OwnedBrainProcess.HasExited) {
            # /T covers freefall-brain.cmd and the python -m freefall.cli serve child.
            Start-Process -FilePath "$env:SystemRoot\System32\taskkill.exe" -ArgumentList @(
                '/F', '/T', '/PID', "$($script:OwnedBrainProcess.Id)"
            ) -Wait -WindowStyle Hidden | Out-Null
        }
    } catch {
        # Best-effort teardown; port check below is the gate.
    }
    try { $script:OwnedBrainProcess.Dispose() } catch { }
    $script:OwnedBrainProcess = $null
}

function Ensure-Brain {
    param(
        [string]$Root,
        [string]$ClientExe
    )
    $code = Test-BrainReady -ClientExe $ClientExe
    if ($code -eq 0) {
        if (-not $env:FREEFALL_OWNER_TOKEN) {
            [System.Windows.Forms.MessageBox]::Show(
                "A Freefall brain is already running without this shell's owner token. Close the other Freefall brain window, then start again.",
                "Freefall",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Warning
            ) | Out-Null
            return $false
        }
        Write-Host "brain verified"
        return $true
    }
    if ($code -eq 3) {
        [System.Windows.Forms.MessageBox]::Show(
            "Another Freefall owns the brain on this port. Close its brain window, then start again.",
            "Freefall",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Warning
        ) | Out-Null
        return $false
    }
    if ($code -ne 1) {
        [System.Windows.Forms.MessageBox]::Show(
            "freefall-windows --fake exited with code $code. Fix the client before starting the shell.",
            "Freefall",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
        return $false
    }

    $brainCmd = Join-Path $Root 'freefall-brain.cmd'
    $py = Join-Path $Root 'brain\python\python.exe'
    if (-not (Test-Path $brainCmd) -or -not (Test-Path $py)) {
        [System.Windows.Forms.MessageBox]::Show(
            "Brain files missing under $Root. Re-extract the MSI (msiexec /a, no admin).",
            "Freefall",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
        return $false
    }

    $token = New-OwnerToken -PythonExe $py
    if (-not $token) { return $false }
    $env:FREEFALL_OWNER_TOKEN = $token
    $env:FREEFALL_OWNER_BRAIN = 'ws://127.0.0.1:8765/v1/session'

    $sttArgs = @()
    # Settings may name STT; env FREEFALL_STT wins. Without a named STT, --only-named-hosted keeps PTT off.
    $sttName = $env:FREEFALL_STT
    if (-not $sttName) {
        $settingsPath = Join-Path $env:USERPROFILE '.freefall\windows-settings.json'
        if (Test-Path $settingsPath) {
            try {
                $sttName = (Get-Content -Raw $settingsPath | ConvertFrom-Json).stt
            } catch { $sttName = $null }
        }
    }
    if ($sttName) {
        $sttArgs += @('--stt', [string]$sttName)
    }
    $argLine = '--only-named-hosted'
    if ($sttArgs.Count -gt 0) {
        $argLine = ($sttArgs + '--only-named-hosted') -join ' '
    }
    Stop-OwnedBrain
    $script:OwnedBrainProcess = Start-Process -FilePath $brainCmd -ArgumentList $argLine -WorkingDirectory $Root -WindowStyle Minimized -PassThru

    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep -Seconds 1
        $c = Test-BrainReady -ClientExe $ClientExe
        if ($c -eq 0) {
            Write-Host "brain verified"
            return $true
        }
        if ($c -eq 3) {
            Stop-OwnedBrain
            return $false
        }
    }
    Stop-OwnedBrain
    [System.Windows.Forms.MessageBox]::Show(
        "The brain did not answer within a minute. Check the Freefall brain window.",
        "Freefall",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Error
    ) | Out-Null
    return $false
}

function Invoke-FreefallTask {
    param(
        [string]$ClientExe,
        [string]$Text,
        [ValidateSet('dry-run', 'background', 'guide', 'drive')]
        [string]$Mode = 'dry-run',
        [string]$PrivateApp = '',
        [string]$ConsentUi = ''
    )
    if (-not $Text) { return }
    $args = @('--yes', '--mode', $Mode, '--text', $Text)
    if ($Mode -eq 'background') {
        if (-not $PrivateApp) {
            [System.Windows.Forms.MessageBox]::Show(
                "Background mode needs a private app name (for example notepad).",
                "Freefall",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information
            ) | Out-Null
            return
        }
        $args += @('--private', $PrivateApp)
    }
    if ($Mode -eq 'drive') {
        if (-not $ConsentUi) {
            [System.Windows.Forms.MessageBox]::Show(
                "Drive mode needs the consent UI helper path.",
                "Freefall",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information
            ) | Out-Null
            return
        }
        $args += @('--consent-ui', $ConsentUi)
    }
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $ClientExe
    # .NET Framework / Windows PowerShell 5.1: Arguments string only (no ArgumentList).
    $escaped = ($args | ForEach-Object {
        if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ }
    }) -join ' '
    $psi.Arguments = $escaped
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.CreateNoWindow = $true
    if ($env:FREEFALL_OWNER_TOKEN) {
        $psi.EnvironmentVariables['FREEFALL_OWNER_TOKEN'] = $env:FREEFALL_OWNER_TOKEN
        $psi.EnvironmentVariables['FREEFALL_OWNER_BRAIN'] = $env:FREEFALL_OWNER_BRAIN
    }
    if ($env:OPENAI_COMPATIBLE_API_KEY) {
        $psi.EnvironmentVariables['OPENAI_COMPATIBLE_API_KEY'] = $env:OPENAI_COMPATIBLE_API_KEY
    }
    if ($env:FREEFALL_PROVIDER) {
        $psi.EnvironmentVariables['FREEFALL_PROVIDER'] = $env:FREEFALL_PROVIDER
    }
    $p = New-Object System.Diagnostics.Process
    $p.StartInfo = $psi
    [void]$p.Start()
    $out = $p.StandardOutput.ReadToEnd()
    $err = $p.StandardError.ReadToEnd()
    $p.WaitForExit()
    $msg = "exit=$($p.ExitCode)`r`n$out`r`n$err"
    if ($msg.Length -gt 3000) { $msg = $msg.Substring(0, 3000) + "`r`n..." }
    [System.Windows.Forms.MessageBox]::Show(
        $msg,
        "Freefall task",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information
    ) | Out-Null
}

function Start-FreefallGuiShell {
    try {
        $root = Resolve-FreefallRoot
    } catch {
        [System.Windows.Forms.MessageBox]::Show(
            $_.Exception.Message,
            "Freefall",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Error
        ) | Out-Null
        return 1
    }

    $client = Join-Path $root 'bin\freefall-windows.exe'
    if (-not (Test-Path $client)) {
        $alt = Join-Path $root 'freefall-windows.exe'
        if (Test-Path $alt) { $client = $alt }
    }

    if (-not (Ensure-Brain -Root $root -ClientExe $client)) {
        return 1
    }

    $onboard = Join-Path $PSScriptRoot '..\onboarding\Onboarding.ps1'
    $onboardMarker = Join-Path $env:USERPROFILE '.freefall\windows-onboarded.json'
    if ((Test-Path $onboard) -and -not (Test-Path $onboardMarker)) {
        Start-Process -FilePath powershell.exe -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $onboard
        ) -Wait -WindowStyle Normal | Out-Null
    }

    $notify = New-Object System.Windows.Forms.NotifyIcon
    $notify.Text = "Freefall"
    $notify.Visible = $true
    $notify.Icon = [System.Drawing.SystemIcons]::Application

    $menu = New-Object System.Windows.Forms.ContextMenuStrip

    function Add-MenuItem([string]$text, [scriptblock]$action) {
        $item = New-Object System.Windows.Forms.ToolStripMenuItem $text
        # Capture $action now; without GetNewClosure StrictMode throws on every click.
        $item.add_Click({ & $action }.GetNewClosure()) | Out-Null
        [void]$menu.Items.Add($item)
    }

    Add-MenuItem "Dry-run task..." {
        $form = New-Object System.Windows.Forms.Form
        $form.Text = "Freefall dry-run"
        $form.Width = 480
        $form.Height = 160
        $form.StartPosition = 'CenterScreen'
        $box = New-Object System.Windows.Forms.TextBox
        $box.Dock = 'Top'
        $box.Height = 60
        $box.Multiline = $true
        $ok = New-Object System.Windows.Forms.Button
        $ok.Text = "Run"
        $ok.Dock = 'Bottom'
        $ok.add_Click({
            $form.Tag = $box.Text
            $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
            $form.Close()
        })
        $form.Controls.Add($ok)
        $form.Controls.Add($box)
        if ($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $form.Tag) {
            Invoke-FreefallTask -ClientExe $client -Text ([string]$form.Tag) -Mode 'dry-run'
        }
    }

    Add-MenuItem "Background task (one app)..." {
        $form = New-Object System.Windows.Forms.Form
        $form.Text = "Freefall background"
        $form.Width = 480
        $form.Height = 200
        $form.StartPosition = 'CenterScreen'
        $lbl = New-Object System.Windows.Forms.Label
        $lbl.Text = "Private app executable name (example notepad)"
        $lbl.Dock = 'Top'
        $app = New-Object System.Windows.Forms.TextBox
        $app.Text = "notepad"
        $app.Dock = 'Top'
        $box = New-Object System.Windows.Forms.TextBox
        $box.Dock = 'Top'
        $box.Height = 50
        $box.Multiline = $true
        $ok = New-Object System.Windows.Forms.Button
        $ok.Text = "Run (real clicks in that app)"
        $ok.Dock = 'Bottom'
        $ok.add_Click({
            $form.Tag = @{ text = $box.Text; app = $app.Text }
            $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
            $form.Close()
        })
        $form.Controls.Add($ok)
        $form.Controls.Add($box)
        $form.Controls.Add($app)
        $form.Controls.Add($lbl)
        if ($form.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $form.Tag) {
            $t = $form.Tag
            Invoke-FreefallTask -ClientExe $client -Text ([string]$t.text) -Mode 'background' -PrivateApp ([string]$t.app)
        }
    }

    $consentDir = Join-Path $PSScriptRoot '..\consent'
    $consentDlg = Join-Path $consentDir 'ConsentDialog.ps1'
    $confirmPill = Join-Path $consentDir 'ConfirmPill.ps1'

    Add-MenuItem "Drive task (full screen)..." {
        if (-not (Test-Path $consentDlg)) {
            [System.Windows.Forms.MessageBox]::Show(
                "Consent dialog missing at $consentDlg",
                "Freefall",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Error
            ) | Out-Null
            return
        }
        $form = New-Object System.Windows.Forms.Form
        $form.Text = "Freefall drive"
        $form.Width = 480
        $form.Height = 160
        $form.StartPosition = 'CenterScreen'
        $box = New-Object System.Windows.Forms.TextBox
        $box.Dock = 'Top'
        $box.Height = 60
        $box.Multiline = $true
        $ok = New-Object System.Windows.Forms.Button
        $ok.Text = "Continue to disclosure"
        $ok.Dock = 'Bottom'
        $ok.add_Click({
            $form.Tag = $box.Text
            $form.DialogResult = [System.Windows.Forms.DialogResult]::OK
            $form.Close()
        })
        $form.Controls.Add($ok)
        $form.Controls.Add($box)
        if ($form.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK -or -not $form.Tag) {
            return
        }
        $token = $env:FREEFALL_OWNER_TOKEN
        $p = Start-Process -FilePath powershell.exe -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $consentDlg,
            '-OwnerToken', "$(if ($token) { $token } else { '' })"
        ) -PassThru -Wait -WindowStyle Normal
        if ($p.ExitCode -ne 0) {
            [System.Windows.Forms.MessageBox]::Show(
                "Drive cancelled: disclosure declined.",
                "Freefall",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Information
            ) | Out-Null
            return
        }
        $env:FREEFALL_CONFIRM_UI = $confirmPill
        Invoke-FreefallTask -ClientExe $client -Text ([string]$form.Tag) -Mode 'drive' -ConsentUi $consentDlg
    }

    Add-MenuItem "Guide overlay show" {
        $ov = Join-Path $PSScriptRoot '..\overlay\GuideOverlay.ps1'
        Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',$ov,'-Action','show') -Wait
    }

    Add-MenuItem "Guide overlay hide" {
        $ov = Join-Path $PSScriptRoot '..\overlay\GuideOverlay.ps1'
        Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',$ov,'-Action','hide') -Wait
    }

    Add-MenuItem "Live voice start" {
        $live = Join-Path $PSScriptRoot '..\live\LiveSession.ps1'
        Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',$live,'-Action','start') -Wait
    }

    Add-MenuItem "Live voice stop" {
        $live = Join-Path $PSScriptRoot '..\live\LiveSession.ps1'
        Start-Process powershell -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',$live,'-Action','stop') -Wait
    }

    Add-MenuItem "Push to talk..." {
        $ptt = Join-Path $PSScriptRoot '..\voice\ptt\PttHold.ps1'
        if (-not (Test-Path $ptt)) {
            [System.Windows.Forms.MessageBox]::Show(
                "PTT helper missing at $ptt",
                "Freefall",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Error
            ) | Out-Null
            return
        }
        $wav = & powershell -NoProfile -ExecutionPolicy Bypass -File $ptt
        [System.Windows.Forms.MessageBox]::Show(
            "Recorded utterance saved.`r`n$wav`r`nWire to brain STT when FREEFALL_STT is set (named engine).",
            "Freefall PTT",
            [System.Windows.Forms.MessageBoxButtons]::OK,
            [System.Windows.Forms.MessageBoxIcon]::Information
        ) | Out-Null
    }

    Add-MenuItem "Settings..." {
        $settings = Join-Path $PSScriptRoot '..\settings\SettingsForm.ps1'
        if (-not (Test-Path $settings)) {
            [System.Windows.Forms.MessageBox]::Show(
                "Settings form missing at $settings",
                "Freefall",
                [System.Windows.Forms.MessageBoxButtons]::OK,
                [System.Windows.Forms.MessageBoxIcon]::Error
            ) | Out-Null
            return
        }
        Start-Process -FilePath powershell.exe -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $settings
        ) -Wait -WindowStyle Normal | Out-Null
    }

    Add-MenuItem "Open Freefall root folder" {
        Start-Process explorer.exe $root
    }

    [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator))

    Add-MenuItem "Quit Freefall shell" {
        if ($null -ne $script:BrainWatch) {
            $script:BrainWatch.Stop()
            $script:BrainWatch.Dispose()
            $script:BrainWatch = $null
        }
        Stop-OwnedBrain
        $notify.Visible = $false
        $notify.Dispose()
        [System.Windows.Forms.Application]::Exit()
    }

    $notify.ContextMenuStrip = $menu

    # Restart a dead owned brain; surface a foreign owner without blocking the tray.
    $script:BrainWatch = New-Object System.Windows.Forms.Timer
    $script:BrainWatch.Interval = 5000
    $script:BrainWatch.add_Tick({
        $code = Test-BrainReady -ClientExe $client
        if ($code -eq 0) { return }
        if ($code -eq 3) {
            $notify.ShowBalloonTip(
                5000,
                "Freefall",
                "Another Freefall owns the brain on this port. Tasks will fail until you close it.",
                [System.Windows.Forms.ToolTipIcon]::Warning
            )
            return
        }
        if ($code -ne 1) { return }
        $script:OwnedBrainProcess = $null
        if ($null -ne $script:BrainWatch) { $script:BrainWatch.Stop() }
        try {
            if (Ensure-Brain -Root $root -ClientExe $client) {
                $notify.ShowBalloonTip(
                    3000,
                    "Freefall",
                    "Brain was restarted after it stopped.",
                    [System.Windows.Forms.ToolTipIcon]::Info
                )
            } else {
                $notify.ShowBalloonTip(
                    5000,
                    "Freefall",
                    "Brain stopped and could not be restarted. Quit and start the shell again.",
                    [System.Windows.Forms.ToolTipIcon]::Error
                )
            }
        } finally {
            if ($null -ne $script:BrainWatch) { $script:BrainWatch.Start() }
        }
    }.GetNewClosure()) | Out-Null
    $script:BrainWatch.Start()

    $notify.ShowBalloonTip(
        3000,
        "Freefall",
        "Ready (no admin). Right-click the tray icon. Brain root: $root",
        [System.Windows.Forms.ToolTipIcon]::Info
    )

    [System.Windows.Forms.Application]::Run()
    if ($null -ne $script:BrainWatch) {
        $script:BrainWatch.Stop()
        $script:BrainWatch.Dispose()
        $script:BrainWatch = $null
    }
    Stop-OwnedBrain
    $notify.Visible = $false
    $notify.Dispose()
    return 0
}

# Run tray when executed as a script; allow smoke/tests to dot-source helpers only.
if ($MyInvocation.InvocationName -ne '.') {
    exit (Start-FreefallGuiShell)
}


