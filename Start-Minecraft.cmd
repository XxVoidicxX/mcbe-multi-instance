@echo off
rem Double-click: opens one extra Minecraft window.
rem With flags, passes them through, e.g.  Start-Minecraft.cmd -Count 2   or   Start-Minecraft.cmd -Edition preview
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Start-Minecraft.ps1" %*
if errorlevel 1 pause
