@echo off
REM Quick launcher for Install-ScheduledTask.ps1
REM Right-click and select "Run as Administrator"

echo ================================================
echo Plex MPV Auto-Updater - Scheduled Task Installer
echo ================================================
echo.
echo This will install a scheduled task to automatically
echo update your Plex MPV library weekly.
echo.
echo Make sure you are running this as Administrator!
echo.
pause

PowerShell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-ScheduledTask.ps1"

echo.
pause
