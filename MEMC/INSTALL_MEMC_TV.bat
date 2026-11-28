@echo off
setlocal
title MEMC - Install on TESLA 55S906BUS
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install_MEMC_TV.ps1" %*
if errorlevel 1 (
  echo.
  echo Установка не завершена. Прочитай сообщение выше.
  pause
)
