@echo off
setlocal
title TESLA 55S906BUS - Automatic MEMC Diagnostic
echo ============================================================
echo TESLA 55S906BUS - one-click READ-ONLY MEMC diagnostic
echo ============================================================
echo.
echo Uses bundled diagnostic script; downloads it only if missing.
echo Downloads official Google Android Platform-Tools only if ADB is missing.
echo Does not change TV settings, Factory Menu, NVRAM or RAM Cleaner.
echo.
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; $p=Join-Path '%~dp0' 'AUTO_MEMC_DIAGNOSTIC.ps1'; if(!(Test-Path -LiteralPath $p)){ $p=Join-Path $env:TEMP 'AUTO_MEMC_DIAGNOSTIC.ps1'; Invoke-WebRequest -Uri 'https://raw.githubusercontent.com/l3xtownbeats/TESLA-55BUS906/main/MEMC/AUTO_MEMC_DIAGNOSTIC.ps1' -OutFile $p -UseBasicParsing }; if(!(Test-Path -LiteralPath $p)){throw 'Download failed'}; & powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File $p"
if errorlevel 1 (
 echo.
 echo Не удалось запустить автоматическую диагностику. Проверь интернет и повтори.
 pause
)
endlocal
