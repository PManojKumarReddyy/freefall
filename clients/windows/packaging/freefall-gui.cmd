@echo off
rem Installed Freefall GUI shell (WIN-PKG). No admin.
setlocal EnableExtensions
set "ROOT=%~dp0"
set "SCRIPT=%ROOT%gui\shell\FreefallGui.ps1"
if not exist "%SCRIPT%" set "SCRIPT=%ROOT%clients\windows\gui\shell\FreefallGui.ps1"
if not defined FREEFALL_ROOT set "FREEFALL_ROOT=%ROOT%"
if not exist "%SCRIPT%" (
  echo Freefall GUI script missing: %SCRIPT%
  exit /b 1
)
powershell -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
exit /b %ERRORLEVEL%
