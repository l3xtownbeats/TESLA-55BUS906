@echo off
setlocal EnableExtensions
chcp 65001 >nul

rem Optional: set ADB_SERIAL=192.168.1.100:5555 before running
rem Read-only diagnostic. No TV settings or files are changed.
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
  echo TESLA 55S906BUS - MEMC read-only diagnostic report
  echo No write commands are executed.
  echo ============================================================
  echo.
  echo [1] Device / board / firmware identity
  adb %ADB_ARGS% shell getprop ro.product.model
  adb %ADB_ARGS% shell getprop ro.product.name
  adb %ADB_ARGS% shell getprop ro.product.device
  adb %ADB_ARGS% shell getprop ro.product.board
  adb %ADB_ARGS% shell getprop ro.board.platform
  adb %ADB_ARGS% shell getprop ro.hardware
  adb %ADB_ARGS% shell getprop ro.boot.hardware
  adb %ADB_ARGS% shell getprop ro.mediatek.platform
  adb %ADB_ARGS% shell getprop ro.build.fingerprint
  adb %ADB_ARGS% shell getprop ro.build.version.release
  adb %ADB_ARGS% shell getprop ro.build.version.sdk
  echo.
  echo [2] MEMC / PQ / video-related properties
  adb %ADB_ARGS% shell getprop | findstr /i "memc motion pq picture quality mstar mediatek mtk mt9602 mt9632 m7332"
  echo.
  echo [3] Android logical size, density and display services
  adb %ADB_ARGS% shell wm size
  adb %ADB_ARGS% shell wm density
  adb %ADB_ARGS% shell dumpsys display
  echo.
  echo [4] SurfaceFlinger display mode / refresh information
  adb %ADB_ARGS% shell dumpsys SurfaceFlinger | findstr /i "display refresh fps period mode resolution"
  echo.
  echo [5] Relevant Android services and packages
  adb %ADB_ARGS% shell service list | findstr /i "pq picture quality tv video mstar mediatek"
  adb %ADB_ARGS% shell pm list packages | findstr /i "mstar mediatek picture quality video tv"
  echo.
  echo [6] Visible sysfs / platform node names
  adb %ADB_ARGS% shell "for d in /sys/class /sys/devices/platform /sys/devices/system /vendor/etc /vendor/lib /vendor/lib/hw /vendor/lib64 /vendor/lib64/hw /system/lib /system/lib64; do if [ -d $d ]; then echo ==== $d; ls -1 $d 2>/dev/null; fi; done" | findstr /i "memc motion pq picture mstar mediatek mtk 9602 9632 7332 video vdec scaler disp panel"
  echo.
  echo [7] Readable vendor/system filenames with relevant names
  adb %ADB_ARGS% shell "for d in /vendor/lib /vendor/lib64 /vendor/etc /system/lib /system/lib64 /system/etc; do if [ -d $d ]; then find $d -maxdepth 3 -type f 2>/dev/null; fi; done" | findstr /i "memc motion pq picture quality mtk mstar scaler video disp"
  echo.
  echo END OF REPORT
) > "%OUT%" 2>&1

echo.
echo Готово. Отчёт сохранён:
echo "%OUT%"
echo.
echo Скрипт ничего не менял в телевизоре.
pause
