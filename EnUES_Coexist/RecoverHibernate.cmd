@echo off
rem Double-click to restore hibernation (runs elevated EnUES_Recover task silently)
schtasks /run /tn EnUES_Recover >nul 2>&1
exit /b
