@echo off
rem Per-user Freefall GUI shell (WIN-SHEL). No admin.
rem Prefers FREEFALL_ROOT, else the MSI extract under %USERPROFILE%\tools\Freefall,
rem else this packaging tree when bin\freefall-windows.exe is present.
setlocal EnableExtensions
set "SCRIPT=%~dp0..\..\gui\shell\FreefallGui.ps1"
if not defined FREEFALL_ROOT (
  if exist "%USERPROFILE%\tools\Freefall\PFiles64\Freefall\bin\freefall-windows.exe" (
    set "FREEFALL_ROOT=%USERPROFILE%\tools\Freefall\PFiles64\Freefall"
  )
)
if not exist "%SCRIPT%" (
  echo Freefall GUI script missing:
  echo   %SCRIPT%
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
exit /b %ERRORLEVEL%
