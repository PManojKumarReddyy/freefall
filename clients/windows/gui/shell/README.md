# Freefall Windows GUI shell (WIN-SHEL)

Per-user tray shell for the official Windows client. **No admin rights.**

## What it does

- Finds `freefall-windows.exe` under `FREEFALL_ROOT` or `%USERPROFILE%\tools\Freefall\PFiles64\Freefall`
- Starts the bundled brain with a fresh `FREEFALL_OWNER_TOKEN` when needed
- Shows a system-tray icon (WinForms `NotifyIcon`)
- Runs **dry-run** or **background --private** tasks from tray menus

It does not yet ship drive-mode consent UI, push-to-talk, Live voice, or overlays. Those are later PRs in the Mac-parity plan.

## No-admin install

Extract the MSI without elevation:

```powershell
gh release download --repo walidboulanouar/freefall --pattern Freefall-windows-x64.msi
msiexec /a .\Freefall-windows-x64.msi /qn TARGETDIR="$env:USERPROFILE\tools\Freefall"
```

Then:

```powershell
$env:FREEFALL_ROOT = "$env:USERPROFILE\tools\Freefall\PFiles64\Freefall"
# optional planner key already in User env OPENAI_COMPATIBLE_API_KEY
powershell -NoProfile -ExecutionPolicy Bypass -File clients\windows\gui\shell\FreefallGui.ps1
```

Or from packaging after copy:

```bat
clients\windows\packaging\launcher\freefall-gui.cmd
```

## Why PowerShell tray

MSVC / WinUI / Windows App SDK are not required. Windows PowerShell 5.1 already ships WinForms. That keeps the no-admin deal breaker intact on developer laptops.
