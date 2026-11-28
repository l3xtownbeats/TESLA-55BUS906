@echo off
setlocal EnableExtensions
title TESLA MEMC AUDIT - FIXED 2026-11-29
set "AUDIT_DIR=%TEMP%\TeslaMEMC_AUDIT_FIXED"
set "SCRIPT=%AUDIT_DIR%\collect_system_memc_audit.ps1"
set "SCRIPT_URL=https://raw.githubusercontent.com/l3xtownbeats/TESLA-55BUS906/cf5c04bb5fd5671b43a8838168704ad8fc0960f7/MEMC/collect_system_memc_audit.ps1"
set "TV_TARGET=192.168.1.102:5555"
if not exist "%AUDIT_DIR%" mkdir "%AUDIT_DIR%"
if errorlevel 1 goto fail
if exist "%SCRIPT%" del /f /q "%SCRIPT%"
echo ============================================================
echo TESLA 55S906BUS - FIXED READ-ONLY MEMC AUDIT
echo TV: %TV_TARGET%
echo ============================================================
echo [1/3] Downloading immutable fixed script...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri $env:SCRIPT_URL -OutFile $env:SCRIPT; if (!(Test-Path -LiteralPath $env:SCRIPT)) { throw 'Download missing' }; $s=Get-Content -LiteralPath $env:SCRIPT -Raw; if ($s.Contains('done | grep') -or $s.Contains('$cmd19')) { throw 'Unexpected old script content' }; Write-Host '[OK] Fixed script downloaded and verified.' -ForegroundColor Green"
if errorlevel 1 goto fail
echo [2/3] Checking PowerShell syntax...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$t=$null; $e=$null; [void][System.Management.Automation.Language.Parser]::ParseFile($env:SCRIPT,[ref]$t,[ref]$e); if ($e.Count -gt 0) { foreach($x in $e) { Write-Host $x -ForegroundColor Red }; exit 1 }; Write-Host '[OK] Syntax valid.' -ForegroundColor Green"
if errorlevel 1 goto fail
echo [3/3] Running read-only ADB audit...
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Target "%TV_TARGET%"
set "RC=%ERRORLEVEL%"
echo.
echo Report: %AUDIT_DIR%\SYSTEM_MEMC_AUDIT.txt
if not "%RC%"=="0" echo Audit exit code: %RC%
pause
exit /b %RC%
:fail
echo.
echo FAILED. No audit was run. Folder: %AUDIT_DIR%
pause
exit /b 1
