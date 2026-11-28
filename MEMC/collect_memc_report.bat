@echo off
setlocal EnableExtensions
chcp 65001 >nul

rem Optional: set ADB_SERIAL=192.168.1.100:5555 before running
rem The script only reads device information. It does not change TV settings.
set "OUT=%~dp0MEMC_REPORT.txt"
set "ADB_ARGS="
if defined ADB_SERIAL set "ADB_ARGS=-s %ADB_SERIAL%"

where adb >nul 2>&1
if errorlevel 1 (
  echo ADB не найден. Установите Android Platform Tools и добавьте adb в PATH.
  pause
  exit /b 1
)

adb %ADB_ARGS% get-state >nul 2>&1
if errorlevel 1 (
  echo Телевизор не найден или ADB не авторизован.
  echo Проверьте отладку по USB/сети и подтвердите запрос на экране ТВ.
  echo.
  adb devices -l
  pause
  exit /b 2
)

(
  echo ============================================================
  echo TESLA 55S906BUS — MEMC diagnostic report
  echo Only read commands were executed.
  echo ============================================================
  echo.
  echo [1] Device identity
  adb %ADB_ARGS% shell getprop ro.product.model
  adb %ADB_ARGS% shell getprop ro.product.name
  adb %ADB_ARGS% shell getprop ro.product.device
  adb %ADB_ARGS% shell getprop ro.product.board
  adb %ADB_ARGS% shell getprop ro.board.platform
  adb %ADB_ARGS% shell getprop ro.hardware
  adb %ADB_ARGS% shell getprop ro.build.fingerprint
  adb %ADB_ARGS% shell getprop ro.build.version.release
  adb %ADB_ARGS% shell getprop ro.build.version.sdk
  echo.
  echo [2] Relevant system properties
  adb %ADB_ARGS% shell getprop | findstr /i "memc motion pq mstar mediatek mt9632 m7332"
  echo.
  echo [3] Display mode and refresh information
  adb %ADB_ARGS% shell dumpsys display
  echo.
  echo [4] Relevant Android services
  adb %ADB_ARGS% shell service list | findstr /i "pq picture quality tv video mstar mediatek"
  echo.
  echo [5] Relevant installed packages
  adb %ADB_ARGS% shell pm list packages | findstr /i "mstar mediatek tv picture quality"
  echo.
  echo [6] Possible vendor nodes and component names
  adb %ADB_ARGS% shell "for d in /sys/class /sys/devices/platform /vendor/etc /vendor/lib /vendor/lib/hw /vendor/lib64 /vendor/lib64/hw /system/lib /system/lib64; do if [ -d \"$d\" ]; then echo ==== $d; ls -1 \"$d\" 2>/dev/null; fi; done" | findstr /i "memc motion pq picture mstar mediatek mtk 9632 7332 video vdec scaler"
  echo.
  echo [7] Current display refresh-related SurfaceFlinger lines
  adb %ADB_ARGS% shell dumpsys SurfaceFlinger | findstr /i "refresh fps period mode display"
  echo.
  echo END OF REPORT
) > "%OUT%" 2>&1

echo.
echo Готово. Отчёт сохранён:
echo "%OUT%"
echo.
echo Скрипт ничего не менял в телевизоре.
pause
