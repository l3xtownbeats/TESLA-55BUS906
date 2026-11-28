@echo off
setlocal EnableExtensions
chcp 65001 >nul

rem Read-only audit for TESLA 55S906BUS / MT9602.
rem The script reads Android properties, services, displays and file names.
rem It DOES NOT write settings, touch Factory Menu, or require root.

set "OUT=%~dp0PQ_BACKEND_REPORT.txt"
set "ADB_TARGET="
if defined ADB_SERIAL set "ADB_TARGET=-s %ADB_SERIAL%"

where adb >nul 2>&1
if errorlevel 1 (
  echo ADB не найден. Установи Android Platform Tools и добавь adb в PATH.
  pause
  exit /b 1
)

adb %ADB_TARGET% get-state >nul 2>&1
if errorlevel 1 (
  echo Телевизор не подключён или ADB не авторизован.
  adb devices -l
  pause
  exit /b 2
)

if exist "%OUT%" del "%OUT%" >nul 2>&1

echo Сбор read-only отчёта PQ/MEMC...
(
  echo ============================================================
  echo TESLA 55S906BUS - MT9602 PQ/MEMC BACKEND AUDIT
  echo READ ONLY - no TV settings or NVRAM are modified
  echo ============================================================
  echo.
  echo [1] DEVICE IDENTITY
  adb %ADB_TARGET% shell getprop ro.product.model
  adb %ADB_TARGET% shell getprop ro.product.device
  adb %ADB_TARGET% shell getprop ro.product.board
  adb %ADB_TARGET% shell getprop ro.board.platform
  adb %ADB_TARGET% shell getprop ro.hardware
  adb %ADB_TARGET% shell getprop ro.boot.hardware
  adb %ADB_TARGET% shell getprop ro.mediatek.platform
  adb %ADB_TARGET% shell getprop ro.build.fingerprint
  adb %ADB_TARGET% shell getprop ro.build.version.release
  adb %ADB_TARGET% shell getprop ro.build.version.sdk
  echo.
  echo [2] MATCHING SYSTEM PROPERTIES
  adb %ADB_TARGET% shell getprop | findstr /i "memc motion pq picture quality mtk mstar mediatek mt9602"
  echo.
  echo [3] RUNNING AND REGISTERED SERVICES
  adb %ADB_TARGET% shell service list
  echo.
  adb %ADB_TARGET% shell dumpsys -l
  echo.
  echo [4] DISPLAY AND VIDEO PIPELINE
  adb %ADB_TARGET% shell wm size
  adb %ADB_TARGET% shell wm density
  adb %ADB_TARGET% shell dumpsys display
  adb %ADB_TARGET% shell dumpsys SurfaceFlinger
  adb %ADB_TARGET% shell dumpsys media.codec
  echo.
  echo [5] PQ / MEMC / MOTION LIBRARIES AND BINARIES
  adb %ADB_TARGET% shell "for d in /vendor/lib /vendor/lib/hw /vendor/bin /vendor/etc /system/lib /system/lib/hw /system/bin /system/etc /system/vendor/lib /system/vendor/bin; do if [ -d $d ]; then find $d -maxdepth 4 -type f 2>/dev/null; fi; done" | findstr /i "memc motion pq mtk mstar video scaler disp picture quality"
  echo.
  echo [6] PQ / MEMC / MOTION SYSFS AND PLATFORM NODES
  adb %ADB_TARGET% shell "for d in /sys/class /sys/devices/platform /sys/devices/system /proc/device-tree; do if [ -d $d ]; then find $d -maxdepth 4 2>/dev/null; fi; done" | findstr /i "memc motion pq mtk mstar video scaler disp picture quality"
  echo.
  echo [7] FACTORY / PQ RELATED PACKAGES
  adb %ADB_TARGET% shell pm list packages | findstr /i "pq picture quality tv mtk mediatek mstar video"
  echo.
  echo [8] HARDWARE AND MEMORY SUMMARY
  adb %ADB_TARGET% shell cat /proc/cpuinfo
  adb %ADB_TARGET% shell cat /proc/meminfo
  echo.
  echo [9] SAFETY
  echo This report was collected without root and without writing to the TV.
  echo A matching filename alone is NOT proof of a working MEMC engine.
  echo Do not toggle "MEMC LD run led" or write guessed settings/sysfs values.
  echo.
  echo END OF REPORT
) > "%OUT%" 2>&1

echo.
echo Готово. Отчёт:
echo "%OUT%"
echo.
echo Отправь PQ_BACKEND_REPORT.txt для анализа. Сам телевизор не изменялся.
pause
