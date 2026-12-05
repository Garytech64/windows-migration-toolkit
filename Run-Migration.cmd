@echo off

echo =====================================
echo MSP PC Replacement Toolkit Launcher
echo =====================================

powershell.exe -ExecutionPolicy Bypass -File "%~dp0Start-Migration.ps1"

pause