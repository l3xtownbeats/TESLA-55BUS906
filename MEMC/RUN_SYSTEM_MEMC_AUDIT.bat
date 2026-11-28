@echo off
setlocal
title TESLA 55S906BUS - System MEMC Audit
set "SCRIPT=%~dp0collect_system_memc_audit.ps1"
set "SCRIPT_URL=https://raw.githubusercontent.com/l3xtownbeats/TESLA-55BUS906/system-memc-hardware-only/MEMC/collect_system_memc_audit.ps1"

echo.
echo TESLA 55S906BUS - System MEMC Read-Only Audit
echo This launcher will download the required audit script if it is missing.
echo.

if not exist "%SCRIPT%" (
  echo [INFO] collect_system_memc_audit.ps1 is missing. Downloading it...
  powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%SCRIPT_URL%' -OutFile '%SCRIPT%' -UseBasicParsing; Write-Host '[OK] Audit script downloaded.' -ForegroundColor Green } catch { Write-Host ('[ERROR] Download failed: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
  if errorlevel 1 (
    echo.
    echo [ERROR] Could not download the required PowerShell script.
    echo Check your internet connection and try again.
    echo.
    pause
    exit /b 1
  )
)

if not exist "%SCRIPT%" (
  echo [ERROR] Required file is still missing: "%SCRIPT%"
  pause
  exit /b 1
)

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%SCRIPT%" %*
set "AUDIT_EXIT_CODE=%ERRORLEVEL%"
echo.
if not "%AUDIT_EXIT_CODE%"=="0" (
  echo [ERROR] Audit exited with code %AUDIT_EXIT_CODE%.
  echo Check the error message above and SYSTEM_MEMC_AUDIT.txt, if created.
) else (
  echo [OK] Audit process finished.
)
echo.
echo Press any key to close this window.
pause >nul
exit /b %AUDIT_EXIT_CODE%
