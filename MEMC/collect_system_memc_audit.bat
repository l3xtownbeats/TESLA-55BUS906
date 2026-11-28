@echo off
setlocal EnableExtensions
chcp 65001 >nul
rem READ-ONLY system MEMC backend inventory for TESLA 55S906BUS / MT9602.
rem No settings writes, no sysfs writes, no Factory Menu changes, no root.

set "OUT=%~dp0SYSTEM_MEMC_AUDIT.txt"
set "ADB_ARGS="
if defined ADB_SERIAL set "ADB_ARGS=-s %ADB_SERIAL%"

where adb >nul 2>&1
if errorlevel 1 (
  echo ADB не найден. Установите Android Platform Tools.
  pause
  exit /b 1
)

adb %ADB_ARGS% get-state >nul 2>&1
if errorlevel 1 (
  echo Телевизор не подключён или ADB не авторизован.
  adb devices -l
  pause
  exit /b 2
)

(
  echo ============================================================
  echo TESLA 55S906BUS - SYSTEM MEMC HARDWARE BACKEND AUDIT
  echo READ ONLY - no changes are made to the TV
  echo ============================================================
  echo.
  echo [1] BUILD AND BOARD IDENTITY
  adb %ADB_ARGS% shell getprop
  echo.
  echo [2] CPU / MEMORY / KERNEL
  adb %ADB_ARGS% shell cat /proc/cpuinfo
  adb %ADB_ARGS% shell cat /proc/meminfo
  adb %ADB_ARGS% shell uname -a
  adb %ADB_ARGS% shell cat /proc/modules
  echo.
  echo [3] DISPLAY MODES / COMPOSITOR
  adb %ADB_ARGS% shell wm size
  adb %ADB_ARGS% shell wm density
  adb %ADB_ARGS% shell dumpsys display
  adb %ADB_ARGS% shell dumpsys SurfaceFlinger
  adb %ADB_ARGS% shell dumpsys SurfaceFlinger --list
  echo.
  echo [4] MEDIA CODEC / MEDIA SERVICES
  adb %ADB_ARGS% shell dumpsys media.codec
  adb %ADB_ARGS% shell dumpsys media.metrics
  adb %ADB_ARGS% shell dumpsys -l
  adb %ADB_ARGS% shell service list
  echo.
  echo [5] VIDEO / PQ / MEMC SERVICES AND PACKAGES
  adb %ADB_ARGS% shell pm list packages -f
  echo.
  echo [6] VENDOR LIBRARIES AND HAL FILE NAMES
  adb %ADB_ARGS% shell "for d in /vendor/lib /vendor/lib/hw /vendor/lib64 /vendor/lib64/hw /vendor/bin /vendor/bin/hw /vendor/etc /odm/lib /odm/lib64 /odm/bin /product/lib /product/lib64 /system/lib /system/lib64; do if [ -d $d ]; then echo ==== $d; find $d -maxdepth 3 -type f 2>/dev/null; fi; done"
  echo.
  echo [7] KERNEL / PLATFORM NODE NAMES
  adb %ADB_ARGS% shell "for d in /sys/class /sys/devices/platform /sys/devices/system /proc/device-tree /dev; do if [ -d $d ]; then echo ==== $d; find $d -maxdepth 4 2>/dev/null; fi; done"
  echo.
  echo [8] FILTERED PQ / MEMC / SCALER / DISPLAY REFERENCES
  adb %ADB_ARGS% shell "getprop; service list; dumpsys -l; ls -la /dev; cat /proc/modules" | findstr /i "memc motion pq scaler vdec venc mtk mstar mediatek mt9602 display panel tcon"
  echo.
  echo [9] SAFETY
  echo Read-only inventory only. A filename or service name is not proof of MEMC.
  echo Do not toggle MEMC LD run led, PQ COM, UART or unknown settings.
  echo.
  echo END OF REPORT
) > "%OUT%" 2>&1

echo.
echo Отчёт сохранён: "%OUT%"
echo Скрипт ничего не изменял в телевизоре.
pause
