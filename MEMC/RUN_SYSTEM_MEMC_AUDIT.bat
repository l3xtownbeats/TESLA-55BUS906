@echo off
setlocal
title TESLA 55S906BUS - System MEMC Audit
set "SCRIPT=%~dp0collect_system_memc_audit.ps1"
set "SCRIPT_TMP=%~dp0collect_system_memc_audit.ps1.download"
set "SCRIPT_URL=https://raw.githubusercontent.com/l3xtownbeats/TESLA-55BUS906/system-memc-hardware-only/MEMC/collect_system_memc_audit.ps1"

echo.
echo TESLA 55S906BUS - System MEMC Read-Only Audit
echo Updating the audit script from the project repository...
echo.

del "%SCRIPT_TMP%" >nul 2>&1
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -Uri '%SCRIPT_URL%' -OutFile '%SCRIPT_TMP%' -UseBasicParsing; if (!(Test-Path -LiteralPath '%SCRIPT_TMP%') -or (Get-Item -LiteralPath '%SCRIPT_TMP%').Length -lt 1000) { throw 'Downloaded script is missing or unexpectedly small.' }; Write-Host '[OK] Latest audit script downloaded.' -ForegroundColor Green } catch { Write-Host ('[ERROR] Download failed: ' + $_.Exception.Message) -ForegroundColor Red; exit 1 }"
if errorlevel 1 (
  echo.
  echo [ERROR] Could not download the updated PowerShell audit script.
  echo Check your internet connection and try again.
  echo Your existing script was not overwritten.
  echo.
  pause
  exit /b 1
)

move /Y "%SCRIPT_TMP%" "%SCRIPT%" >nul
if errorlevel 1 (
  echo [ERROR] Could not replace the old audit script.
  pause
  exit /b 1
)

echo [INFO] Checking PowerShell syntax...
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$tokens=$null; $errors=$null; [System.Management.Automation.Language.Parser]::ParseFile('%SCRIPT%', [ref]$tokens, [ref]$errors) > $null; if ($errors.Count -gt 0) { $errors | Format-List *; exit 1 }"
if errorlevel 1 (
  echo.
  echo [ERROR] PowerShell syntax check failed. The audit was not started.
  echo.
  pause
  exit /b 1
)

echo [OK] Syntax check passed. Starting read-only audit...
echo.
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
