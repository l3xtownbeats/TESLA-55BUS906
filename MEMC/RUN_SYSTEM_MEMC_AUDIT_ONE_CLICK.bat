@echo off
setlocal EnableExtensions
title TESLA 55S906BUS - Automatic System MEMC Audit

set "AUDIT_DIR=%TEMP%\TeslaMEMC_AUDIT"
set "SCRIPT=%AUDIT_DIR%\collect_system_memc_audit.ps1"
set "SCRIPT_URL=https://raw.githubusercontent.com/l3xtownbeats/TESLA-55BUS906/cf5c04bb5fd5671b43a8838168704ad8fc0960f7/MEMC/collect_system_memc_audit.ps1"
set "TV_TARGET=192.168.1.102:5555"

echo ============================================================
echo   TESLA 55S906BUS - READ-ONLY SYSTEM MEMC AUDIT
echo   TV: %TV_TARGET%
echo ============================================================
echo.
if not exist "%AUDIT_DIR%" mkdir "%AUDIT_DIR%"
if errorlevel 1 goto :fail

echo [1/3] Downloading pinned corrected audit script...
if exist "%SCRIPT%" del /f /q "%SCRIPT%"
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; try { Invoke-WebRequest -UseBasicParsing -Uri $env:SCRIPT_URL -OutFile $env:SCRIPT; if (!(Test-Path -LiteralPath $env:SCRIPT) -or (Get-Item -LiteralPath $env:SCRIPT).Length -lt 1000) { throw 'Downloaded script is missing or too small.' }; Write-Host '[OK] Script downloaded.' -ForegroundColor Green } catch { Write-Host ('DOWNLOAD ERROR: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if errorlevel 1 goto :fail

echo.
echo [2/3] Checking PowerShell syntax...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$tokens=$null; $errors=$null; [void][System.Management.Automation.Language.Parser]::ParseFile($env:SCRIPT,[ref]$tokens,[ref]$errors); if ($errors.Count -gt 0) { $errors | ForEach-Object { Write-Host $_ -ForegroundColor Red }; exit 1 }; Write-Host '[OK] PowerShell syntax is valid.' -ForegroundColor Green"
if errorlevel 1 goto :fail

echo.
echo [3/3] Connecting to TV and collecting read-only diagnostics...
echo If Android asks to authorize this computer, accept the RSA prompt on the TV.
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" -Target "%TV_TARGET%"
set "AUDIT_EXIT=%ERRORLEVEL%"

echo.
if exist "%AUDIT_DIR%\SYSTEM_MEMC_AUDIT.txt" (
  echo REPORT: %AUDIT_DIR%\SYSTEM_MEMC_AUDIT.txt
) else (
  echo WARNING: report file was not created.
)
if not "%AUDIT_EXIT%"=="0" echo Audit exited with code %AUDIT_EXIT%.
echo.
echo Press any key to close this window.
pause >nul
exit /b %AUDIT_EXIT%

:fail
echo.
echo ERROR: audit launcher could not continue. Check internet access and PowerShell.
echo Temporary folder: %AUDIT_DIR%
echo Press any key to close this window.
pause >nul
exit /b 1
