param(
    [string]$Target = "192.168.1.102:5555"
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
        $output = & $script:adb -s $Target @AdbArguments 2>&1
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

try {
    Set-Content -LiteralPath $report -Value @(
        "TESLA 55S906BUS - SYSTEM MEMC READ-ONLY AUDIT",
        "Target: $Target",
        "Collected: $(Get-Date -Format o)",
        "No TV settings, NVRAM, sysfs or Factory Menu values are modified."
    )

    $command = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $command) { $command = Get-Command adb -ErrorAction SilentlyContinue }

    if ($command) {
        $script:adb = $command.Source
    } else {
        $toolDir = Join-Path $env:LOCALAPPDATA "TeslaMEMC\platform-tools"
        $script:adb = Join-Path $toolDir "adb.exe"
        if (-not (Test-Path -LiteralPath $script:adb)) {
            Write-Host "[MEMC] ADB не найден. Скачиваю официальные Android Platform-Tools…" -ForegroundColor Cyan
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

    Write-Host "[MEMC] Подключаюсь к $Target…" -ForegroundColor Cyan
    & $script:adb start-server | Out-Null
    & $script:adb connect $Target
    Start-Sleep -Seconds 2

    $devices = & $script:adb devices
    $authorized = $devices | Where-Object { $_ -match ("^" + [regex]::Escape($Target) + "\s+device$") }
    if (-not $authorized) {
        $unauthorized = $devices | Where-Object { $_ -match ("^" + [regex]::Escape($Target) + "\s+unauthorized$") }
        if ($unauthorized) {
            Write-Host "[MEMC] Подтверди ADB-разрешение на экране телевизора…" -ForegroundColor Yellow
            for ($i = 0; $i -lt 15; $i++) {
                Start-Sleep -Seconds 2
                $devices = & $script:adb devices
                $authorized = $devices | Where-Object { $_ -match ("^" + [regex]::Escape($Target) + "\s+device$") }
                if ($authorized) { break }
            }
        }
    }

    if (-not $authorized) {
        Add-Content -LiteralPath $report -Value ""
        Add-Content -LiteralPath $report -Value "[BLOCKED] ADB device is not authorized or not reachable."
        Write-Host "[MEMC] ТВ не подключён или не авторизован. Включи ADB/отладку по сети в настройках разработчика ТВ и повтори запуск." -ForegroundColor Red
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

    Run-Adb "16. Vendor library directories" @("shell", "sh", "-c", "for d in /vendor/lib /vendor/lib/hw /vendor/lib64 /vendor/lib64/hw /vendor/bin /vendor/bin/hw /vendor/etc /odm/lib /odm/lib64 /odm/bin /product/lib /product/lib64; do echo ==== $d; ls -la $d 2>/dev/null; done")
    Run-Adb "17. System library directories" @("shell", "sh", "-c", "for d in /system/lib /system/lib/hw /system/lib64 /system/etc; do echo ==== $d; ls -la $d 2>/dev/null; done")
    Run-Adb "18. Sysfs display and platform node names" @("shell", "sh", "-c", "for d in /sys/class /sys/devices/platform /sys/devices/system /proc/device-tree; do echo ==== $d; find $d -maxdepth 4 2>/dev/null; done")
    Run-Adb "19. Device node names" @("shell", "ls", "-la", "/dev")
    Run-Adb "20. Filtered MEMC / PQ / scaler references" @("shell", "sh", "-c", "getprop; service list; dumpsys -l; ls -la /dev; cat /proc/modules 2>/dev/null" )

    Add-Content -LiteralPath $report -Value ""
    Add-Content -LiteralPath $report -Value "END OF REPORT"
    Add-Content -LiteralPath $report -Value "Read-only audit completed. No TV configuration was changed."

    Write-Host ""
    Write-Host "[MEMC] Аудит завершён: $report" -ForegroundColor Green
    Write-Host "Перед отправкой проверь и скрой серийный номер, MAC-адрес и локальные IP, если они попали в отчёт."
    Read-Host "Нажми Enter для выхода"
}
catch {
    Write-Host "[MEMC] Ошибка: $($_.Exception.Message)" -ForegroundColor Red
    Read-Host "Нажми Enter для выхода"
    exit 1
}
