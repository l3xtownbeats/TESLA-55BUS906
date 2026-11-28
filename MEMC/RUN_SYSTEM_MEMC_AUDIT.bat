@echo off
setlocal
title TESLA 55S906BUS - System MEMC Audit
echo.
echo TESLA 55S906BUS - System MEMC Read-Only Audit
echo Do not close this window until the audit has finished.
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0collect_system_memc_audit.ps1" %*
set "AUDIT_EXIT_CODE=%ERRORLEVEL%"
echo.
if not "%AUDIT_EXIT_CODE%"=="0" (
  echo [ERROR] Audit exited with code %AUDIT_EXIT_CODE%.
  echo Check the error message above and SYSTEM_MEMC_AUDIT.txt, if created.
) else (
  echo [OK] PowerShell audit process finished.
)
echo.
echo Press any key to close this window.
pause >nul
exit /b %AUDIT_EXIT_CODE%
