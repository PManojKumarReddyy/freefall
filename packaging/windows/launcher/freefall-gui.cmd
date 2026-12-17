@echo off
rem Per-user Freefall GUI shell (WIN-SHEL). No admin.
rem Side-by-side entry under packaging/windows; script lives in clients/windows/gui/shell.
setlocal EnableExtensions
set "SCRIPT=%~dp0..\..\..\clients\windows\gui\shell\FreefallGui.ps1"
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
