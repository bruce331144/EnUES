@echo off
cd /d "%~dp0"
net session >nul 2>&1
if %errorlevel%==0 goto :run
echo Requesting administrator privileges...
powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
exit /b
:run
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0EnUES_Coexist.ps1"
echo.
pause
