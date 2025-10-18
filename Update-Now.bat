@echo off
REM Quick launcher for Update-PlexMpv.ps1
REM Right-click and select "Run as Administrator"

echo ================================================
echo Plex MPV Auto-Updater
echo ================================================
echo.
echo This will update your Plex libmpv-2.dll to the latest version.
echo.
echo Make sure you are running this as Administrator!
echo.
pause

PowerShell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Update-PlexMpv.ps1"

echo.
echo ================================================
echo Update complete!
echo ================================================
echo.
echo Press any key to close this window...
pause >nul
