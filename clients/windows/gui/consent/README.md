# Windows drive consent (WIN-DRIVE)

WinForms dialogs used when the tray shell starts `--mode drive`.

- `ConsentDialog.ps1` — disclosure Accept/Decline; writes `%USERPROFILE%\.freefall\win-drive-consent.json`
- `ConfirmPill.ps1` — Cancel/Now for `confirm.request` (via `FREEFALL_CONFIRM_UI`)

Headless `freefall-windows --mode drive` without `--consent-ui` still refuses.
No admin rights required.
