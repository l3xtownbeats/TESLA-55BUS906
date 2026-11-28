[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Serial,

    [string]$OutputDirectory
)

# TESLA 55S906BUS / MStar M7332 - focused MJC/PQ read-only audit.
# All TV commands are read-only. adb pull copies selected vendor binaries to PC.
# No setprop, settings put, root, sysfs writes, ioctl, NVRAM, Factory Menu,
# package installation, adb push, or firmware changes are performed.

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

function Add-Section([string]$Title) {
    $script:Report.Add("")
    $script:Report.Add(("=" * 76))
    $script:Report.Add($Title)
    $script:Report.Add(("=" * 76))
}

function Invoke-ReadCommand([string]$Title, [string]$Command) {
    Add-Section $Title
    $safe = [regex]::Replace($Title, '[^A-Za-z0-9_.-]', '_')
    $stderrPath = Join-Path $script:OutputDirectory ($safe + ".stderr.txt")
    try {
        $output = & $script:Adb -s $script:Serial shell $Command 2> $stderrPath
        $exitCode = $LASTEXITCODE
        $script:Report.Add("Exit code: $exitCode")
        if ($null -eq $output -or $output.Count -eq 0) {
            $script:Report.Add("[NO STDOUT]")
        } else {
            foreach ($line in $output) {
                if ($null -ne $line) { $script:Report.Add([string]$line) }
            }
        }
        if (Test-Path -LiteralPath $stderrPath) {
            $err = Get-Content -LiteralPath $stderrPath -Raw -ErrorAction SilentlyContinue
            if ($err -and $err.Trim().Length -gt 0) {
                $script:Report.Add("[ADB STDERR]")
                foreach ($line in ($err -split [Environment]::NewLine)) {
                    if ($line.Length -gt 0) { $script:Report.Add($line) }
                }
            }
        }
    } catch {
        $script:Report.Add("[CAPTURE ERROR] $($_.Exception.Message)")
    }
}

function Pull-DeviceFile([string]$DevicePath) {
    $safeName = [regex]::Replace($DevicePath.TrimStart('/'), '[^A-Za-z0-9_.-]', '_')
    $destination = Join-Path $script:BinaryDirectory $safeName
    $parent = Split-Path -Parent $destination
    New-Item -ItemType Directory -Path $parent -Force | Out-Null

    Add-Section ("PULL " + $DevicePath)
    try {
        $pullOutput = & $script:Adb -s $script:Serial pull $DevicePath $destination 2>&1
        $exitCode = $LASTEXITCODE
        $script:Report.Add("adb pull exit code: $exitCode")
        foreach ($line in $pullOutput) {
            if ($null -ne $line) { $script:Report.Add([string]$line) }
        }

        if ($exitCode -eq 0 -and (Test-Path -LiteralPath $destination)) {
            $item = Get-Item -LiteralPath $destination
            $hash = (Get-FileHash -LiteralPath $destination -Algorithm SHA256).Hash
            $script:Report.Add("LOCAL FILE VERIFIED: size=$($item.Length), SHA256=$hash")
            $script:PulledFiles.Add($destination)
        } else {
            $script:Report.Add("LOCAL FILE NOT VERIFIED")
        }
    } catch {
        $script:Report.Add("[PULL ERROR] $($_.Exception.Message)")
    }
}

function Pull-PackageApks([string]$PackageName) {
    Add-Section ("PACKAGE APK PATHS " + $PackageName)
    try {
        $paths = & $script:Adb -s $script:Serial shell pm path $PackageName 2>$null
        $exitCode = $LASTEXITCODE
        $script:Report.Add("pm path exit code: $exitCode")
        foreach ($entry in $paths) {
            $entryText = [string]$entry
            if ($entryText -match '^package:(.+)
    Add-Section ("BINARY STRINGS " + (Split-Path -Leaf $FilePath))
    try {
        $bytes = [System.IO.File]::ReadAllBytes($FilePath)
        $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
        $unicode = [System.Text.Encoding]::Unicode.GetString($bytes)
        $pattern = '(?i)mjc|motion|judder|deblur|dejudder|memc|frc|motioncomp|mcdi|mvop|kdrv_xc|kdrv_alg|utopia|picturequality'

        $found = New-Object 'System.Collections.Generic.HashSet[string]'
        foreach ($match in [regex]::Matches($ascii, '[\x20-\x7E]{5,}')) {
                $value = $match.Value.Trim()
                if ($value -match $pattern) {
                    if ($value.Length -gt 220) { $value = $value.Substring(0, 220) }
                    [void]$found.Add($value)
                }
        }

        # UTF-16LE strings contain a NUL byte after each ASCII-range character.
        $utf16Flat = [regex]::Replace($unicode, '[\x00]', '')
        foreach ($match in [regex]::Matches($utf16Flat, '[\x20-\x7E]{5,}')) {
            $value = $match.Value.Trim()
            if ($value -match $pattern) {
                if ($value.Length -gt 220) { $value = $value.Substring(0, 220) }
                [void]$found.Add($value)
            }
        }

        if ($found.Count -eq 0) {
            $script:Report.Add("No matching printable ASCII strings found by local scan.")
        } else {
            foreach ($value in ($found | Sort-Object)) {
                $script:Report.Add($value)
            }
        }
    } catch {
        $script:Report.Add("[STRING SCAN ERROR] $($_.Exception.Message)")
    }
}

try {
    $adbCommand = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $adbCommand) { $adbCommand = Get-Command adb -ErrorAction SilentlyContinue }
    if (-not $adbCommand) { throw "ADB not found. Install Android Platform Tools and add adb to PATH." }
    $script:Adb = $adbCommand.Source
    $script:Serial = $Serial

    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
        $base = [Environment]::GetFolderPath("Desktop")
        if (-not $base -or -not (Test-Path -LiteralPath $base)) {
            $base = [Environment]::GetFolderPath("MyDocuments")
        }
        $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $OutputDirectory = Join-Path $base "TESLA_MJC_TARGETED_AUDIT_$stamp"
    }

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $script:OutputDirectory = $OutputDirectory
    $script:BinaryDirectory = Join-Path $OutputDirectory "vendor_binaries"
    New-Item -ItemType Directory -Path $script:BinaryDirectory -Force | Out-Null
    $script:Report = New-Object 'System.Collections.Generic.List[string]'
    $script:PulledFiles = New-Object 'System.Collections.Generic.List[string]'

    $script:Report.Add("TESLA 55S906BUS / MStar M7332 - TARGETED MJC READ-ONLY AUDIT")
    $script:Report.Add("Collected: $(Get-Date -Format o)")
    $script:Report.Add("ADB serial: <REDACTED>")
    $script:Report.Add("Safety: read-only commands only; selected vendor files are copied to PC.")
    $script:Report.Add("Output directory: $OutputDirectory")

    Invoke-ReadCommand "01 DEVICE CONNECTION" "get-state"

    Invoke-ReadCommand "02 EXACT MJC PROPERTIES" "for p in vendor.mtk.mjc persist.vendor.mtk.mjc ro.vendor.mtk.mjc vendor.mstar.mjc persist.vendor.mstar.mjc ro.vendor.mstar.mjc; do echo ==== $p; getprop $p; done"

    Invoke-ReadCommand "03 FILTERED VENDOR PROPERTIES" "getprop | grep -Ei 'mjc|motion|judder|deblur|pq|picture|quality|display|scaler|utopia|xc|vdec|mvop'"

    Invoke-ReadCommand "04 ANDROID SETTINGS MJC PQ PICTURE KEYS" "for ns in system global secure; do echo ==== namespace=$ns; settings list $ns | grep -Ei 'mjc|motion|judder|deblur|pq|picture|video|display'; done"

    Invoke-ReadCommand "05 TV SERVICE REGISTRIES" "echo ==== BINDER; service list | grep -Ei 'tv|display|mstar|mediatek|pq|picture|video'; echo ==== HIDL; lshal list 2>/dev/null | grep -Ei 'tv|display|mstar|mediatek|pq|picture|video'"

    Invoke-ReadCommand "06 MJC RELATED SYSFS CLASS INVENTORY" "for p in /sys/class/scaler/scaler /sys/class/mik/mik!video /sys/class/video4linux /sys/class/teeshm/mstar_share_resource /sys/devices/platform/Mstar-localdimming.0; do echo ==== $p; if [ -e $p ]; then ls -la $p; echo --- resolved; readlink -f $p; echo --- driver; readlink -f $p/driver; echo --- uevent; if [ -r $p/uevent ]; then cat $p/uevent; fi; echo --- modalias; if [ -r $p/modalias ]; then cat $p/modalias; fi; echo --- files; find $p -maxdepth 2 -type f 2>/dev/null; else echo NOT_PRESENT_OR_DENIED; fi; done"

    Invoke-ReadCommand "07 VIDEO DEVICE AND SYSFS DIRECTORY INVENTORY" "for p in /dev/video* /dev/mstar* /dev/mi* /sys/class/scaler /sys/class/mik /sys/class/video4linux; do echo ==== $p; ls -la $p 2>/dev/null; done"

    Invoke-ReadCommand "08 TV APPLICATION APK LOCATIONS" "for p in com.smartdevice.livetv com.android.tv.settings com.mediatek.tvinput com.mediatek.tv.agent com.gathin.tvhome; do echo ==== $p; pm path $p; dumpsys package $p 2>/dev/null | grep -E 'versionName=|versionCode=|codePath=|resourcePath=|firstInstallTime=|lastUpdateTime=|userId=' | head -20; done"

    Invoke-ReadCommand "09 RUNNING TV VIDEO PROCESSES" "ps -A | grep -Ei 'tvinput|livetv|mtktv|mstar|media.codec|media.swcodec|lampa|videoplayer|youtube|netflix|dtv_svc'"

    Invoke-ReadCommand "10 ACTIVE ACTIVITY AND VIDEO CODEC METRICS" "dumpsys activity activities | grep -Ei 'mResumedActivity|topResumedActivity|ResumedActivity'; echo ==== CODEC; dumpsys media.metrics | grep -Ei 'codec=|mode=video|mime=video|width=|height='"

    Invoke-ReadCommand "11 SURFACEFLINGER MOTION DISPLAY SUMMARY" "dumpsys SurfaceFlinger | grep -Ei 'refresh-rate|fps:|Smart video|video mode|Mstar HAL|curTimingWidth|curTimingHeight|panelWidth|panelHeight|display region|Layer name|Visible layers' | head -120"

    Invoke-ReadCommand "12 INIT MJC PQ XC REFERENCES" "for f in /vendor/etc/init/*.rc /vendor/etc/init/hw/*.rc; do if [ -r $f ]; then grep -HnEi 'mjc|motion|judder|deblur|pq|picture|kdrv_xc|kdrv_alg|utopia|mvop|vdec' $f; fi; done"

    Invoke-ReadCommand "13 SELINUX PROPERTY CONTEXT REFERENCES" "for f in /vendor/etc/selinux/vendor_property_contexts /vendor/etc/selinux/*property*contexts /odm/etc/selinux/*property*contexts; do if [ -r $f ]; then echo ==== $f; grep -Ei 'mjc|motion|judder|pq|picture|display|mstar|mtk' $f; fi; done"

    $deviceFiles = @(
        "/vendor/lib/libutopia.so",
        "/vendor/lib/libOMX.MStar.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0-impl.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0-impl.so",
        "/vendor/lib/vendor.mediatek.tv.Mm.Mm.mtktvfapicustom@1.0.so",
        "/vendor/lib/modules/kdrv_xc.ko",
        "/vendor/lib/modules/kdrv_alg.ko",
        "/vendor/lib/modules/xcker.ko",
        "/vendor/bin/hw/vendor.mediatek.tv.mtktvapi@1.0-service",
        "/vendor/bin/hw/vendor.mediatek.tv.mtktvfactory@1.0-service",
        "/vendor/bin/hw/mstar.hardware.mmdisp@1.0-service"
    )

    foreach ($deviceFile in $deviceFiles) {
        Pull-DeviceFile $deviceFile
    }

    # The picture settings UI may live in Android TV Settings or the OEM Live TV app.
    foreach ($packageName in @(
        "com.android.tv.settings",
        "com.smartdevice.livetv",
        "com.mediatek.tvinput",
        "com.mediatek.tv.agent"
    )) {
        Pull-PackageApks $packageName
    }

    foreach ($localFile in $script:PulledFiles) {
        Scan-LocalBinaryStrings $localFile
    }

    Add-Section "AUDIT NOTES"
    $script:Report.Add("A matching MJC string is a lead, not proof of an active hardware MEMC engine.")
    $script:Report.Add("A missing string may mean stripped symbols, obfuscation, closed interfaces, or another implementation.")
    $script:Report.Add("No device settings were changed. No sysfs writes, ioctls, NVRAM access, or firmware operations were performed.")

    $reportPath = Join-Path $OutputDirectory "TESLA_MJC_TARGETED_AUDIT.txt"
    [System.IO.File]::WriteAllLines($reportPath, $script:Report, (New-Object System.Text.UTF8Encoding($false)))

    $zipPath = $OutputDirectory.TrimEnd('\') + ".zip"
    if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
    Compress-Archive -LiteralPath $OutputDirectory -DestinationPath $zipPath -CompressionLevel Optimal

    Write-Host ""
    Write-Host "ГОТОВО. Телевизор не изменялся."
    Write-Host "Отчёт: $reportPath"
    Write-Host "Архив:  $zipPath"
} catch {
    Write-Error $_
    exit 1
}
) {
                Pull-DeviceFile $Matches[1].Trim()
            } else {
                $script:Report.Add($entryText)
            }
        }
        if ($null -eq $paths -or $paths.Count -eq 0) {
            $script:Report.Add("No APK path returned; package may be absent or restricted.")
        }
    } catch {
        $script:Report.Add("[PACKAGE PULL ERROR] $($_.Exception.Message)")
    }
}

function Scan-LocalBinaryStrings([string]$FilePath) {
    Add-Section ("BINARY STRINGS " + (Split-Path -Leaf $FilePath))
    try {
        $bytes = [System.IO.File]::ReadAllBytes($FilePath)
        $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
        $unicode = [System.Text.Encoding]::Unicode.GetString($bytes)
        $pattern = '(?i)mjc|motion|judder|deblur|dejudder|memc|frc|motioncomp|mcdi|mvop|kdrv_xc|kdrv_alg|utopia|picturequality'

        $found = New-Object 'System.Collections.Generic.HashSet[string]'
        foreach ($source in @($ascii, $unicode)) {
            foreach ($match in [regex]::Matches($source, '[\x20-\x7E]{5,}')) {
                $value = $match.Value.Trim()
                if ($value -match $pattern) {
                    if ($value.Length -gt 220) { $value = $value.Substring(0, 220) }
                    [void]$found.Add($value)
                }
            }
        }

        if ($found.Count -eq 0) {
            $script:Report.Add("No matching printable ASCII strings found by local scan.")
        } else {
            foreach ($value in ($found | Sort-Object)) {
                $script:Report.Add($value)
            }
        }
    } catch {
        $script:Report.Add("[STRING SCAN ERROR] $($_.Exception.Message)")
    }
}

try {
    $adbCommand = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $adbCommand) { $adbCommand = Get-Command adb -ErrorAction SilentlyContinue }
    if (-not $adbCommand) { throw "ADB not found. Install Android Platform Tools and add adb to PATH." }
    $script:Adb = $adbCommand.Source
    $script:Serial = $Serial

    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
        $base = [Environment]::GetFolderPath("Desktop")
        if (-not $base -or -not (Test-Path -LiteralPath $base)) {
            $base = [Environment]::GetFolderPath("MyDocuments")
        }
        $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $OutputDirectory = Join-Path $base "TESLA_MJC_TARGETED_AUDIT_$stamp"
    }

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $script:OutputDirectory = $OutputDirectory
    $script:BinaryDirectory = Join-Path $OutputDirectory "vendor_binaries"
    New-Item -ItemType Directory -Path $script:BinaryDirectory -Force | Out-Null
    $script:Report = New-Object 'System.Collections.Generic.List[string]'
    $script:PulledFiles = New-Object 'System.Collections.Generic.List[string]'

    $script:Report.Add("TESLA 55S906BUS / MStar M7332 - TARGETED MJC READ-ONLY AUDIT")
    $script:Report.Add("Collected: $(Get-Date -Format o)")
    $script:Report.Add("ADB serial: <REDACTED>")
    $script:Report.Add("Safety: read-only commands only; selected vendor files are copied to PC.")
    $script:Report.Add("Output directory: $OutputDirectory")

    Invoke-ReadCommand "01 DEVICE CONNECTION" "get-state"

    Invoke-ReadCommand "02 EXACT MJC PROPERTIES" "for p in vendor.mtk.mjc persist.vendor.mtk.mjc ro.vendor.mtk.mjc vendor.mstar.mjc persist.vendor.mstar.mjc ro.vendor.mstar.mjc; do echo ==== $p; getprop $p; done"

    Invoke-ReadCommand "03 FILTERED VENDOR PROPERTIES" "getprop | grep -Ei 'mjc|motion|judder|deblur|pq|picture|quality|display|scaler|utopia|xc|vdec|mvop'"

    Invoke-ReadCommand "04 ANDROID SETTINGS MJC PQ PICTURE KEYS" "for ns in system global secure; do echo ==== namespace=$ns; settings list $ns | grep -Ei 'mjc|motion|judder|deblur|pq|picture|video|display'; done"

    Invoke-ReadCommand "05 TV SERVICE REGISTRIES" "echo ==== BINDER; service list | grep -Ei 'tv|display|mstar|mediatek|pq|picture|video'; echo ==== HIDL; lshal list 2>/dev/null | grep -Ei 'tv|display|mstar|mediatek|pq|picture|video'"

    Invoke-ReadCommand "06 MJC RELATED SYSFS CLASS INVENTORY" "for p in /sys/class/scaler/scaler /sys/class/mik/mik!video /sys/class/video4linux /sys/class/teeshm/mstar_share_resource /sys/devices/platform/Mstar-localdimming.0; do echo ==== $p; if [ -e $p ]; then ls -la $p; echo --- resolved; readlink -f $p; echo --- driver; readlink -f $p/driver; echo --- uevent; if [ -r $p/uevent ]; then cat $p/uevent; fi; echo --- modalias; if [ -r $p/modalias ]; then cat $p/modalias; fi; echo --- files; find $p -maxdepth 2 -type f 2>/dev/null; else echo NOT_PRESENT_OR_DENIED; fi; done"

    Invoke-ReadCommand "07 VIDEO DEVICE AND SYSFS DIRECTORY INVENTORY" "for p in /dev/video* /dev/mstar* /dev/mi* /sys/class/scaler /sys/class/mik /sys/class/video4linux; do echo ==== $p; ls -la $p 2>/dev/null; done"

    Invoke-ReadCommand "08 TV APPLICATION APK LOCATIONS" "for p in com.smartdevice.livetv com.android.tv.settings com.mediatek.tvinput com.mediatek.tv.agent com.gathin.tvhome; do echo ==== $p; pm path $p; dumpsys package $p 2>/dev/null | grep -E 'versionName=|versionCode=|codePath=|resourcePath=|firstInstallTime=|lastUpdateTime=|userId=' | head -20; done"

    Invoke-ReadCommand "09 RUNNING TV VIDEO PROCESSES" "ps -A | grep -Ei 'tvinput|livetv|mtktv|mstar|media.codec|media.swcodec|lampa|videoplayer|youtube|netflix|dtv_svc'"

    Invoke-ReadCommand "10 ACTIVE ACTIVITY AND VIDEO CODEC METRICS" "dumpsys activity activities | grep -Ei 'mResumedActivity|topResumedActivity|ResumedActivity'; echo ==== CODEC; dumpsys media.metrics | grep -Ei 'codec=|mode=video|mime=video|width=|height='"

    Invoke-ReadCommand "11 SURFACEFLINGER MOTION DISPLAY SUMMARY" "dumpsys SurfaceFlinger | grep -Ei 'refresh-rate|fps:|Smart video|video mode|Mstar HAL|curTimingWidth|curTimingHeight|panelWidth|panelHeight|display region|Layer name|Visible layers' | head -120"

    Invoke-ReadCommand "12 INIT MJC PQ XC REFERENCES" "for f in /vendor/etc/init/*.rc /vendor/etc/init/hw/*.rc; do if [ -r $f ]; then grep -HnEi 'mjc|motion|judder|deblur|pq|picture|kdrv_xc|kdrv_alg|utopia|mvop|vdec' $f; fi; done"

    Invoke-ReadCommand "13 SELINUX PROPERTY CONTEXT REFERENCES" "for f in /vendor/etc/selinux/vendor_property_contexts /vendor/etc/selinux/*property*contexts /odm/etc/selinux/*property*contexts; do if [ -r $f ]; then echo ==== $f; grep -Ei 'mjc|motion|judder|pq|picture|display|mstar|mtk' $f; fi; done"

    $deviceFiles = @(
        "/vendor/lib/libutopia.so",
        "/vendor/lib/libOMX.MStar.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0-impl.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0-impl.so",
        "/vendor/lib/vendor.mediatek.tv.Mm.Mm.mtktvfapicustom@1.0.so",
        "/vendor/lib/modules/kdrv_xc.ko",
        "/vendor/lib/modules/kdrv_alg.ko",
        "/vendor/lib/modules/xcker.ko",
        "/vendor/bin/hw/vendor.mediatek.tv.mtktvapi@1.0-service",
        "/vendor/bin/hw/vendor.mediatek.tv.mtktvfactory@1.0-service",
        "/vendor/bin/hw/mstar.hardware.mmdisp@1.0-service"
    )

    foreach ($deviceFile in $deviceFiles) {
        Pull-DeviceFile $deviceFile
    }

    foreach ($localFile in $script:PulledFiles) {
        Scan-LocalBinaryStrings $localFile
    }

    Add-Section "AUDIT NOTES"
    $script:Report.Add("A matching MJC string is a lead, not proof of an active hardware MEMC engine.")
    $script:Report.Add("A missing string may mean stripped symbols, obfuscation, closed interfaces, or another implementation.")
    $script:Report.Add("No device settings were changed. No sysfs writes, ioctls, NVRAM access, or firmware operations were performed.")

    $reportPath = Join-Path $OutputDirectory "TESLA_MJC_TARGETED_AUDIT.txt"
    [System.IO.File]::WriteAllLines($reportPath, $script:Report, (New-Object System.Text.UTF8Encoding($false)))

    $zipPath = $OutputDirectory.TrimEnd('\') + ".zip"
    if (Test-Path -LiteralPath $zipPath) { Remove-Item -LiteralPath $zipPath -Force }
    Compress-Archive -LiteralPath $OutputDirectory -DestinationPath $zipPath -CompressionLevel Optimal

    Write-Host ""
    Write-Host "ГОТОВО. Телевизор не изменялся."
    Write-Host "Отчёт: $reportPath"
    Write-Host "Архив:  $zipPath"
} catch {
    Write-Error $_
    exit 1
}
