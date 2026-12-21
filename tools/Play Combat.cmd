@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0play_combat.ps1" %*
if errorlevel 1 (
    echo Please keep this window open for the log location above.
    pause
    exit /b 1
)
