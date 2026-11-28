param(
    [string]$Target = ""
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$report = Join-Path $PSScriptRoot "SYSTEM_MEMC_AUDIT.txt"

function Write-Section([string]$Name) {
    Add-Content -LiteralPath $report -Value ""
    Add-Content -LiteralPath $report -Value ("=" * 76)
    Add-Content -LiteralPath $report -Value $Name
    Add-Content -LiteralPath $report -Value ("=" * 76)
}

function Run-Adb([string]$Name, [string[]]$AdbArguments) {
    Write-Section $Name
    try {
        $output = & $script:adb -s $script:Target @AdbArguments 2>&1
        $code = $LASTEXITCODE
        if ($null -ne $output) {
            Add-Content -LiteralPath $report -Value ($output | Out-String -Width 4096)
        }
        if ($code -ne 0) {
            Add-Content -LiteralPath $report -Value "[Command exit code: $code]"
        }
    }
    catch {
        Add-Content -LiteralPath $report -Value ("[Command failed: " + $_.Exception.Message + "]")
    }
}

function Get-AdbDeviceRows {
    $rows = & $script:adb devices
    return @($rows | Where-Object { $_ -match "^\S+\s+(device|unauthorized|offline)$" })
}

try {
    Set-Content -LiteralPath $report -Value @(
        "TESLA 55S906BUS - SYSTEM MEMC READ-ONLY AUDIT",
        "Collected: $(Get-Date -Format o)",
        "No TV settings, NVRAM, sysfs, Factory Menu or firmware values are modified."
    )

    $command = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $command) { $command = Get-Command adb -ErrorAction SilentlyContinue }

    if ($command) {
        $script:adb = $command.Source
    } else {
        $toolDir = Join-Path $env:LOCALAPPDATA "TeslaMEMC\platform-tools"
        $script:adb = Join-Path $toolDir "adb.exe"
        if (-not (Test-Path -LiteralPath $script:adb)) {
            Write-Host "[MEMC] ADB не найден. Скачиваю официальные Android Platform-Tools..." -ForegroundColor Cyan
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $tempDir = Join-Path $env:TEMP "TeslaMEMC-PlatformTools"
            New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
            $zip = Join-Path $tempDir "platform-tools.zip"
            $url = "https://dl.google.com/android/repository/platform-tools-latest-windows.zip"
            Invoke-WebRequest -Uri $url -OutFile $zip -UseBasicParsing
            Expand-Archive -LiteralPath $zip -DestinationPath $tempDir -Force
            New-Item -ItemType Directory -Path $toolDir -Force | Out-Null
            Copy-Item -Path (Join-Path $tempDir "platform-tools\*") -Destination $toolDir -Recurse -Force
        }
    }

    & $script:adb start-server | Out-Null

    # Prefer a device already connected over guessing an old LAN address.
    $existingRows = Get-AdbDeviceRows
    if ([string]::IsNullOrWhiteSpace($Target)) {
        $readyRows = @($existingRows | Where-Object { $_ -match "\s+device$" })
        if ($readyRows.Count -eq 1) {
            $Target = ($readyRows[0] -split "\s+")[0]
            Write-Host "[MEMC] Найдено одно ADB-устройство: $Target" -ForegroundColor Green
        } elseif ($readyRows.Count -gt 1) {
            Write-Host "[MEMC] Найдено несколько ADB-устройств:"
            for ($i = 0; $i -lt $readyRows.Count; $i++) {
                Write-Host ("  {0}. {1}" -f ($i + 1), (($readyRows[$i] -split "\s+")[0]))
            }
            $choice = Read-Host "Введи номер телевизора или его serial"
            $selected = $null
            if ($choice -match "^\d+$" -and [int]$choice -ge 1 -and [int]$choice -le $readyRows.Count) {
                $selected = $readyRows[[int]$choice - 1]
                $Target = ($selected -split "\s+")[0]
            } else {
                $Target = $choice.Trim()
            }
        } else {
            $Target = (Read-Host "Введи IP:порт ADB телевизора (например 192.168.1.120:5555); не открывай этот порт в интернет").Trim()
            if ([string]::IsNullOrWhiteSpace($Target)) {
                throw "Адрес или serial ADB не указан."
            }
            if ($Target -match "^\d{1,3}(?:\.\d{1,3}){3}$") {
                $Target = $Target + ":5555"
            }
        }
    }

    $script:Target = $Target.Trim()
    Add-Content -LiteralPath $report -Value "Target: $script:Target"

    # Only IP:port targets need adb connect. USB serials can be selected directly.
    if ($script:Target -match "^\d{1,3}(?:\.\d{1,3}){3}:\d{1,5}$") {
        Write-Host "[MEMC] Подключаюсь к $script:Target..." -ForegroundColor Cyan
        & $script:adb connect $script:Target
        Start-Sleep -Seconds 2
    } else {
        Write-Host "[MEMC] Использую ADB-устройство $script:Target..." -ForegroundColor Cyan
    }

    $devices = Get-AdbDeviceRows
    $authorized = $devices | Where-Object {
        ($_ -split "\s+")[0] -eq $script:Target -and $_ -match "\s+device$"
    }
    if (-not $authorized) {
        $unauthorized = $devices | Where-Object {
            ($_ -split "\s+")[0] -eq $script:Target -and $_ -match "\s+unauthorized$"
        }
        if ($unauthorized) {
            Write-Host "[MEMC] Подтверди ADB-разрешение на экране телевизора..." -ForegroundColor Yellow
            for ($i = 0; $i -lt 15; $i++) {
                Start-Sleep -Seconds 2
                $devices = Get-AdbDeviceRows
                $authorized = $devices | Where-Object {
                    ($_ -split "\s+")[0] -eq $script:Target -and $_ -match "\s+device$"
                }
                if ($authorized) { break }
            }
        }
    }

    if (-not $authorized) {
        Add-Content -LiteralPath $report -Value "[BLOCKED] ADB device is not authorized or not reachable."
        Write-Host "[MEMC] ТВ не подключён или не авторизован. Проверь IP/порт, ADB-отладку и разрешение на экране ТВ." -ForegroundColor Red
        Write-Host "Не открывай ADB-порт в интернет. Отчёт: $report"
        Read-Host "Нажми Enter для выхода"
        exit 2
    }

    Run-Adb "1. Android build and board properties" @("shell", "getprop")
    Run-Adb "2. CPU information" @("shell", "cat", "/proc/cpuinfo")
    Run-Adb "3. Memory information" @("shell", "cat", "/proc/meminfo")
    Run-Adb "4. Kernel and loaded modules" @("shell", "uname", "-a")
    Run-Adb "5. Loaded kernel modules" @("shell", "cat", "/proc/modules")
    Run-Adb "6. Android logical display size" @("shell", "wm", "size")
    Run-Adb "7. Android display density" @("shell", "wm", "density")
    Run-Adb "8. Android display service" @("shell", "dumpsys", "display")
    Run-Adb "9. SurfaceFlinger display pipeline" @("shell", "dumpsys", "SurfaceFlinger")
    Run-Adb "10. SurfaceFlinger layer list" @("shell", "dumpsys", "SurfaceFlinger", "--list")
    Run-Adb "11. Media codec service" @("shell", "dumpsys", "media.codec")
    Run-Adb "12. Media metrics service" @("shell", "dumpsys", "media.metrics")
    Run-Adb "13. Registered Android services" @("shell", "service", "list")
    Run-Adb "14. Available dumpsys services" @("shell", "dumpsys", "-l")
    Run-Adb "15. Installed packages and APK paths" @("shell", "pm", "list", "packages", "-f")

    # PowerShell 5.1-safe multiline single-quoted strings.
    # Avoid here-string delimiters: older Windows PowerShell parsing can reject
    # shell syntax if a downloaded file's delimiter indentation is altered.
    $cmd16 = 'for f in /proc/device-tree/model /proc/device-tree/compatible /sys/firmware/devicetree/base/model /sys/firmware/devicetree/base/compatible; do
  if [ -r "$f" ]; then echo "==== $f"; tr ''\000'' '' '' < "$f"; echo; fi
done'
    $cmd17 = 'for f in /sys/class/graphics/fb0/modes /sys/class/drm/*/modes /sys/class/drm/*/status /sys/class/video4linux/*/name; do
  if [ -r "$f" ]; then echo "==== $f"; cat "$f" 2>/dev/null; fi
done'
    $cmd18 = 'for d in /vendor/lib /vendor/lib/hw /vendor/lib64 /vendor/lib64/hw /vendor/bin /vendor/bin/hw /vendor/etc /odm/lib /odm/lib64 /odm/bin /product/lib /product/lib64; do
  echo "==== $d"; ls -la "$d" 2>/dev/null
done'
    $cmd19 = 'for d in /vendor /odm /system/vendor; do
  if [ -d "$d" ]; then find "$d" -maxdepth 5 -type f 2>/dev/null; fi
done | grep -Ei "memc|motion|scaler|(^|/)pq|picture.?quality|vpp|display|mediatek|mtk|mira" | head -n 400'
    $cmd20 = 'getprop | grep -Ei "memc|motion|scaler|(^|[._-])pq|picture.?quality|display|panel|lcd|mediatek|mtk|board|hardware|vendor"'
    $cmd21 = 'echo ==== processes
ps -A 2>/dev/null | grep -Ei "pq|display|mtk|mediatek|vdec|venc|scaler|memc|motion"
echo ==== binder services
service list
echo ==== dumpsys services
dumpsys -l'
    $cmd22 = 'for d in /sys/class /sys/devices/platform /sys/devices/system /dev; do
  echo "==== $d"
  find "$d" -maxdepth 4 2>/dev/null | grep -Ei "display|panel|lcd|pq|memc|motion|scaler|mtk|mediatek|vdec|venc|hdmi|video|drm|fb"
done'

    Run-Adb "16. Device-tree board identity" @("shell", "sh", "-c", $cmd16)
    Run-Adb "17. Display and DRM mode nodes" @("shell", "sh", "-c", $cmd17)
    Run-Adb "18. Vendor library and service directories" @("shell", "sh", "-c", $cmd18)
    Run-Adb "19. Candidate MEMC PQ scaler library and binary names" @("shell", "sh", "-c", $cmd19)
    Run-Adb "20. Candidate MEMC PQ and display properties" @("shell", "sh", "-c", $cmd20)
    Run-Adb "21. Candidate vendor processes and Android services" @("shell", "sh", "-c", $cmd21)
    Run-Adb "22. Sysfs platform display and device-node names" @("shell", "sh", "-c", $cmd22)
    Run-Adb "23. Kernel device node inventory" @("shell", "ls", "-la", "/dev")

    Add-Content -LiteralPath $report -Value ""
    Add-Content -LiteralPath $report -Value "END OF REPORT"
    Add-Content -LiteralPath $report -Value "Read-only audit completed. No TV configuration was changed."

    Write-Host ""
    Write-Host "[MEMC] Аудит завершён: $report" -ForegroundColor Green
    Write-Host "Перед отправкой скрой серийный номер, MAC-адрес и локальные IP, если они попали в отчёт."
    Read-Host "Нажми Enter для выхода"
}
catch {
    Write-Host "[MEMC] Ошибка: $($_.Exception.Message)" -ForegroundColor Red
    Add-Content -LiteralPath $report -Value ("[AUDIT ERROR] " + $_.Exception.Message)
    Write-Host "Текущий отчёт: $report"
    Read-Host "Нажми Enter для выхода"
    exit 1
}
