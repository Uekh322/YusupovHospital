@echo off
powershell.exe -NoLogo -NoProfile -File "%~dp0database\Open-HospitalBD.ps1"
if errorlevel 1 pause
