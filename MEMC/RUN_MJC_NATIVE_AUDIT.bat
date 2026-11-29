@echo off
setlocal
title TESLA S906 - MJC/FRC READ-ONLY AUDIT

echo ============================================================
echo TESLA 55S906BUS / M7332 - MJC and FRC read-only audit
echo ============================================================
echo.
echo This runs the targeted audit with optional getter-only probe.
echo It does NOT change picture settings, firmware, Factory Menu,
echo registers, NVRAM, or RAM Cleaner.
echo.
echo Requirements:
echo   - ADB authorized to the TESLA S906 TV
echo   - JDK javac and jar for the optional Java getter probe
echo     (if missing, the script still collects normal audit data)
echo.
where adb >nul 2>nul
if errorlevel 1 (
  echo ERROR: adb.exe not found in PATH.
  echo Install Android Platform-Tools and add adb.exe to PATH.
  pause
  exit /b 1
)

where powershell >nul 2>nul
if errorlevel 1 (
  echo ERROR: Windows PowerShell not found.
  pause
  exit /b 1
)

adb start-server
echo.
echo Connected devices:
adb devices
echo.
set "SERIAL="
set /p SERIAL=ADB serial (leave blank only when exactly one device is authorized):
echo.
echo Starting targeted audit...
if defined SERIAL (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0collect_mjc_native_backend_audit.ps1" -Serial "%SERIAL%" -EnableNativeGetter
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0collect_mjc_native_backend_audit.ps1" -EnableNativeGetter
)
set "AUDIT_EXIT=%ERRORLEVEL%"

echo.
if not "%AUDIT_EXIT%"=="0" (
  echo Audit finished with exit code %AUDIT_EXIT%.
) else (
  echo Audit finished. Find the newest TESLA_MJC_NATIVE_AUDIT folder and ZIP
  echo next to this BAT file.
)
echo.
pause
exit /b %AUDIT_EXIT%
