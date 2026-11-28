param(
    [string]$Target = "192.168.1.102:5555"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$report = Join-Path $PSScriptRoot "SYSTEM_MEMC_AUDIT.txt"

function Section([string]$Name) {
    Add-Content -LiteralPath $report -Value ""
    Add-Content -LiteralPath $report -Value ("=" * 72)
    Add-Content -LiteralPath $report -Value $Name
    Add-Content -LiteralPath $report -Value ("=" * 72)
}

function Run-Adb([string]$Name, [string[]]$ArgsList) {
    Section $Name
    try {
        $output = & $script:adb -s $script:Target @ArgsList 2>&1
        $code = $LASTEXITCODE
        if ($null -ne $output) { Add-Content -LiteralPath $report -Value ($output | Out-String -Width 4096) }
        if ($code -ne 0) { Add-Content -LiteralPath $report -Value ("[Exit code: " + $code + "]") }
    } catch {
        Add-Content -LiteralPath $report -Value ("[Command failed: " + $_.Exception.Message + "]")
    }
}

try {
    Set-Content -LiteralPath $report -Encoding UTF8 -Value @(
        "TESLA 55S906BUS - SYSTEM MEMC READ-ONLY AUDIT",
        ("Collected: " + (Get-Date -Format o)),
        "No TV settings or firmware values are modified."
    )

    $cmd = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $cmd) { $cmd = Get-Command adb -ErrorAction SilentlyContinue }
    if ($cmd) {
        $script:adb = $cmd.Source
    } else {
        $toolDir = Join-Path $env:LOCALAPPDATA "TeslaMEMC\platform-tools"
        $script:adb = Join-Path $toolDir "adb.exe"
        if (-not (Test-Path -LiteralPath $script:adb)) {
            Write-Host "[MEMC] Downloading official Android Platform-Tools..."
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $tempDir = Join-Path $env:TEMP "TeslaMEMC-PlatformTools"
            New-Item -ItemType Directory -Path $tempDir -Force | Out-Null
            $zip = Join-Path $tempDir "platform-tools.zip"
            Invoke-WebRequest -Uri "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" -OutFile $zip -UseBasicParsing
            Expand-Archive -LiteralPath $zip -DestinationPath $tempDir -Force
            New-Item -ItemType Directory -Path $toolDir -Force | Out-Null
            Copy-Item -Path (Join-Path $tempDir "platform-tools\*") -Destination $toolDir -Recurse -Force
        }
    }

    & $script:adb start-server | Out-Null
    $script:Target = $Target.Trim()
    Add-Content -LiteralPath $report -Value ("Target: " + $script:Target)

    Write-Host ("[MEMC] Connecting to " + $script:Target)
    & $script:adb connect $script:Target
    Start-Sleep -Seconds 2
    $rows = @(& $script:adb devices)
    $authorized = @($rows | Where-Object { $_ -match ("^" + [regex]::Escape($script:Target) + "\s+device$") })
    if ($authorized.Count -eq 0) {
        Add-Content -LiteralPath $report -Value "[BLOCKED] ADB is not authorized or device is unreachable."
        Write-Host "[MEMC] TV not authorized/reachable. Check ADB debugging and accept the prompt on TV." -ForegroundColor Red
        Read-Host "Press Enter to exit"
        exit 2
    }

    Run-Adb "01 Android build and board properties" @("shell","getprop")
    Run-Adb "02 CPU information" @("shell","cat","/proc/cpuinfo")
    Run-Adb "03 Memory information" @("shell","cat","/proc/meminfo")
    Run-Adb "04 Kernel information" @("shell","uname","-a")
    Run-Adb "05 Loaded kernel modules" @("shell","cat","/proc/modules")
    Run-Adb "06 Display size" @("shell","wm","size")
    Run-Adb "07 Display density" @("shell","wm","density")
    Run-Adb "08 Display service" @("shell","dumpsys","display")
    Run-Adb "09 SurfaceFlinger pipeline" @("shell","dumpsys","SurfaceFlinger")
    Run-Adb "10 SurfaceFlinger layers" @("shell","dumpsys","SurfaceFlinger","--list")
    Run-Adb "11 Media codec service" @("shell","dumpsys","media.codec")
    Run-Adb "12 Media metrics" @("shell","dumpsys","media.metrics")
    Run-Adb "13 Android services" @("shell","service","list")
    Run-Adb "14 Dumpsys services" @("shell","dumpsys","-l")
    Run-Adb "15 Installed packages" @("shell","pm","list","packages","-f")
    Run-Adb "16 Device tree model" @("shell","cat","/proc/device-tree/model")
    Run-Adb "17 Device tree compatible" @("shell","cat","/proc/device-tree/compatible")
    Run-Adb "18 Vendor libraries" @("shell","ls","-laR","/vendor/lib/hw")
    Run-Adb "19 Vendor 64-bit libraries" @("shell","ls","-laR","/vendor/lib64/hw")
    Run-Adb "20 Vendor binaries" @("shell","ls","-la","/vendor/bin")
    Run-Adb "21 Vendor HAL binaries" @("shell","ls","-la","/vendor/bin/hw")
    Run-Adb "22 Vendor configuration" @("shell","ls","-la","/vendor/etc")
    Run-Adb "23 Display and video sysfs" @("shell","ls","-laR","/sys/class/graphics")
    Run-Adb "24 DRM sysfs" @("shell","ls","-laR","/sys/class/drm")
    Run-Adb "25 Device nodes" @("shell","ls","-la","/dev")

    Add-Content -LiteralPath $report -Value ""
    Add-Content -LiteralPath $report -Value "END OF REPORT"
    Add-Content -LiteralPath $report -Value "Read-only audit completed."
    Write-Host ("[MEMC] Audit complete: " + $report) -ForegroundColor Green
    Read-Host "Press Enter to exit"
} catch {
    Add-Content -LiteralPath $report -Value ("[AUDIT ERROR] " + $_.Exception.Message)
    Write-Host ("[MEMC] ERROR: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host ("Report: " + $report)
    Read-Host "Press Enter to exit"
    exit 1
}
