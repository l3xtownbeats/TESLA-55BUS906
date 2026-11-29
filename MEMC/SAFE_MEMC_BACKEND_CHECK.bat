@echo off
setlocal EnableExtensions
title TESLA S906 - Safe MEMC/FRC backend check
echo ============================================================
echo TESLA 55S906BUS / 9K53G - SAFE MEMC BACKEND CHECK
echo READ-ONLY: no settings, registers, NVRAM or firmware are changed.
echo ============================================================
where adb >nul 2>nul
if errorlevel 1 (
  echo ERROR: adb.exe not found. Install Android Platform Tools and add adb to PATH.
  pause
  exit /b 1
)
adb start-server
echo.
echo Connect the TV with USB debugging enabled, then accept the RSA prompt.
adb wait-for-device
set OUT=%~dp0TESLA_MEMC_READONLY_REPORT.txt
echo Creating report: "%OUT%"
(
 echo TESLA 55S906BUS READ-ONLY MEMC/FRC REPORT
 echo Date: %DATE% %TIME%
 echo.
 echo [DEVICE]
 adb shell getprop ro.product.model
 adb shell getprop ro.build.fingerprint
 adb shell getprop ro.build.version.release
 adb shell getprop ro.board.platform
 echo.
 echo [RELEVANT PROPERTIES]
 adb shell getprop ^| grep -Ei "mjc^|memc^|motion^|frc^|pq^|panel^|display"
 echo.
 echo [ANDROID SETTINGS - READ ONLY]
 adb shell settings list system ^| grep -Ei "mjc^|memc^|motion^|judder^|picture"
 adb shell settings list global ^| grep -Ei "mjc^|memc^|motion^|judder^|picture"
 echo.
 echo [SERVICES]
 adb shell service list ^| grep -Ei "mstar^|mtktv^|display^|picture^|pq^|mmdisp"
 echo.
 echo [VINTF DECLARATIONS]
 adb shell grep -RinE "mjc^|memc^|motion^|frc^|pq^|mtktvapi^|mmdisp" /vendor/etc/vintf 2^>/dev/null
 echo.
 echo [DRIVER MODULES]
 adb shell ls /vendor/lib/modules 2^>/dev/null
 adb shell cat /proc/modules 2^>/dev/null ^| grep -Ei "xc^|frc^|pq^|mjc^|mstar^|mtk"
 echo.
 echo [RELEVANT LIBRARIES]
 adb shell find /vendor/lib /vendor/lib/hw -maxdepth 2 -type f 2^>/dev/null ^| grep -Ei "utopia^|mmdisp^|mtktv^|pq^|frc^|mjc^|xc"
 echo.
 echo [UTOPIA FRC/MEMC SYMBOL STRINGS - IF STRINGS EXISTS]
 adb shell "command -v strings >/dev/null 2>&1 && strings /vendor/lib/libutopia.so | grep -Ei 'MApi_XC_.*FRC|MDrv_.*MEMC|MApi_.*MJC|HSE|MemcLevel|MemcConfg' | head -150 || echo strings utility unavailable"
 echo.
 echo [FACTORY MENU WARNING]
 echo Do not change MEMC LD run led, UART, PQ COM or unknown service values.
 echo The key tv_picture_advance_video_mjc_effect alone is not proof of interpolation.
 echo.
 echo [INTERPRETATION]
 echo This report only inventories exposed software interfaces.
 echo FRC/MEMC strings do not prove an enabled hardware interpolation engine.
 echo No automatic writes are performed.
) > "%OUT%" 2>&1
echo.
echo DONE. Report saved:
echo "%OUT%"
echo.
echo This script did not modify the TV.
pause
