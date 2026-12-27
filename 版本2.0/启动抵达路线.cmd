@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dpn0.ps1" %*
set "launchExit=%errorlevel%"
if not "%launchExit%"=="0" (
    echo.
    echo Launch failed. Please copy the error above.
    pause
)
exit /b %launchExit%
