@echo off
setlocal
title TESLA 55S906BUS - System MEMC Audit
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0collect_system_memc_audit.ps1" %*
if errorlevel 1 (
  echo.
  echo Аудит не завершён. Проверь сообщение выше.
  pause
)
