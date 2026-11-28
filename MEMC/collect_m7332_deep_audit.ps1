param(
    [string]$Serial,
    [string]$OutputDirectory
)

# TESLA 55S906BUS / MStar M7332 - focused deep PQ/MEMC audit.
# TV-side operations: ADB shell read commands and adb pull only.
# No settings writes, setprop, root, sysfs writes, NVRAM, Factory Menu,
# firmware flashing, package installation, or file pushes are performed.

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

function Redact-Text([string]$Text, [string]$DeviceSerial = "") {
    if ($DeviceSerial) { $Text = $Text.Replace($DeviceSerial, "<ADB_SERIAL_REDACTED>") }
    $Text = [regex]::Replace($Text, '(?i)\b(?:[0-9a-f]{2}:){5}[0-9a-f]{2}\b', '<MAC_REDACTED>')
    $Text = [regex]::Replace($Text, '(?<!\d)(?:\d{1,3}\.){3}\d{1,3}(?::\d+)?(?!\d)', '<IP_REDACTED>')
    $Text = [regex]::Replace($Text, '(?im)^(\s*(?:ro\.)?(?:serialno|serial|wifi\.mac|bluetooth\.address|android_id)\s*[:=]\s*).+$', '$1<REDACTED>')
    return $Text
}

function Add-Section([string]$Title) {
    $script:Report.Add("")
    $script:Report.Add(("=" * 76))
    $script:Report.Add($Title)
    $script:Report.Add(("=" * 76))
}

function Read-TV([string]$Title, [string]$Command) {
    Add-Section $Title
    $script:Report.Add("Read-only command: adb shell $Command")
    try {
        $lines = @(& $script:Adb -s $script:Serial shell $Command 2>&1)
        $code = $LASTEXITCODE
        if ($lines.Count -eq 0) {
            $script:Report.Add("[NO OUTPUT]")
        } else {
            foreach ($line in $lines) {
                $script:Report.Add((Redact-Text ([string]$line) $script:Serial))
            }
        }
        if ($code -ne 0) { $script:Report.Add("[EXIT CODE: $code]") }
        return ,$lines
    } catch {
        $script:Report.Add("[READ ERROR] " + $_.Exception.Message)
        return ,@()
    }
}

function Get-PrintableStrings([string]$Path) {
    $bytes = [System.IO.File]::ReadAllBytes($Path)
    $found = New-Object 'System.Collections.Generic.List[string]'
    $ascii = [System.Text.Encoding]::ASCII.GetString($bytes)
    foreach ($m in [regex]::Matches($ascii, '[\x20-\x7E]{5,}')) { $found.Add($m.Value) }
    $utf16 = [System.Text.Encoding]::Unicode.GetString($bytes)
    foreach ($m in [regex]::Matches($utf16, '[\x20-\x7E]{5,}')) { $found.Add($m.Value) }
    return @($found | Select-Object -Unique)
}

function Pull-And-Scan([string]$RemotePath) {
    $leaf = [System.IO.Path]::GetFileName($RemotePath)
    $safeLeaf = [regex]::Replace($leaf, '[^A-Za-z0-9_.-]', '_')
    $localPath = Join-Path $script:BinaryDir $safeLeaf
    Add-Section ("LOCAL STRING SCAN: " + $RemotePath)

    $stdoutPath = $localPath + ".adb.stdout.txt"
    $stderrPath = $localPath + ".adb.stderr.txt"

    try {
        # Capture adb stdout/stderr as files so PowerShell 5 does not
        # misclassify successful adb transfer progress on stderr as an error.
        $argumentLine = '-s "{0}" pull "{1}" "{2}"' -f $script:Serial, $RemotePath, $localPath
        $proc = Start-Process -FilePath $script:Adb -ArgumentList $argumentLine -Wait -PassThru -NoNewWindow -RedirectStandardOutput $stdoutPath -RedirectStandardError $stderrPath
        $code = $proc.ExitCode

        if (Test-Path -LiteralPath $stdoutPath) {
            foreach ($line in Get-Content -LiteralPath $stdoutPath) {
                $script:Report.Add("ADB stdout: " + (Redact-Text ([string]$line) $script:Serial))
            }
        }
        if (Test-Path -LiteralPath $stderrPath) {
            foreach ($line in Get-Content -LiteralPath $stderrPath) {
                $script:Report.Add("ADB stderr: " + (Redact-Text ([string]$line) $script:Serial))
            }
        }

        if ($code -ne 0 -or -not (Test-Path -LiteralPath $localPath)) {
            $script:Report.Add("[PULL FAILED OR FILE NOT PRESENT; EXIT CODE $code]")
            return
        }

        $item = Get-Item -LiteralPath $localPath
        $hash = (Get-FileHash -LiteralPath $localPath -Algorithm SHA256).Hash
        $script:Report.Add("Local bytes: $($item.Length)")
        $script:Report.Add("SHA256: $hash")

        $strings = @(Get-PrintableStrings $localPath)
        $script:Report.Add("Unique printable strings: $($strings.Count)")
        $pattern = '(?i)memc|motion|interpolat|frame.?rate|de.?judder|de.?blur|smooth|mapi|pq|picture.?quality|scaler|video.?engine|vdec|display.?engine|gflip|utopia|film.?mode|cadence|motion.?vector|mv_|xc_|sharp|noise.?reduc|super.?res|mjc'
        $hits = @($strings | Where-Object { $_ -match $pattern } | Select-Object -First 400)
        $script:Report.Add("Keyword matches: $($hits.Count)")
        if ($hits.Count -gt 0) {
            foreach ($hit in $hits) {
                $script:Report.Add((Redact-Text ([string]$hit) $script:Serial))
            }
        } else {
            $script:Report.Add("[NO MATCHING PRINTABLE STRINGS]")
        }
    } catch {
        $script:Report.Add("[SCAN ERROR] " + $_.Exception.Message)
    }
}

try {
    $adbCommand = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $adbCommand) { $adbCommand = Get-Command adb -ErrorAction SilentlyContinue }
    if (-not $adbCommand) {
        throw "ADB не найден. Установи Android Platform Tools и добавь adb в PATH."
    }
    $script:Adb = $adbCommand.Source

    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
        $base = [Environment]::GetFolderPath("Desktop")
        if (-not $base -or -not (Test-Path -LiteralPath $base)) {
            $base = [Environment]::GetFolderPath("MyDocuments")
        }
        $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $OutputDirectory = Join-Path $base "TESLA_M7332_DEEP_AUDIT_$stamp"
    }

    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $script:BinaryDir = Join-Path $OutputDirectory "vendor_binaries"
    New-Item -ItemType Directory -Path $script:BinaryDir -Force | Out-Null
    $script:Report = New-Object 'System.Collections.Generic.List[string]'

    & $script:Adb start-server | Out-Null
    $deviceLines = @(& $script:Adb devices 2>&1)
    $ready = @()
    foreach ($line in $deviceLines) {
        if ([string]$line -match '^\s*(\S+)\s+device(?:\s|$)') { $ready += $Matches[1] }
    }

    if ([string]::IsNullOrWhiteSpace($Serial)) {
        if ($ready.Count -ne 1) {
            Write-Host "Нужно одно авторизованное ADB-устройство. Найдено: $($ready.Count)." -ForegroundColor Yellow
            $deviceLines | ForEach-Object { Write-Host $_ }
            Write-Host "Подключи телевизор командой adb connect IP_ТЕЛЕВИЗОРА:5555, либо укажи -Serial."
            exit 2
        }
        $Serial = $ready[0]
    }

    if ($ready -notcontains $Serial) {
        Write-Host "Устройство не подключено или не авторизовано: $Serial" -ForegroundColor Red
        $deviceLines | ForEach-Object { Write-Host $_ }
        exit 2
    }
    $script:Serial = $Serial

    $fingerprint = (& $script:Adb -s $script:Serial shell getprop ro.build.fingerprint 2>&1 | Out-String).Trim()
    $device = (& $script:Adb -s $script:Serial shell getprop ro.product.device 2>&1 | Out-String).Trim()
    $model = (& $script:Adb -s $script:Serial shell getprop ro.product.model 2>&1 | Out-String).Trim()
    $platform = (& $script:Adb -s $script:Serial shell getprop ro.board.platform 2>&1 | Out-String).Trim()

    if (($device -ne "SW4H") -and ($fingerprint -notmatch 'Tesla/SW4H_Tesla|SW4H_Tesla') -and ($model -notmatch 'S906')) {
        throw "Устройство не опознано как TESLA S906 / SW4H. Аудит остановлен без сбора."
    }

    $script:Report.Add("TESLA 55S906BUS / MStar M7332 - DEEP READ-ONLY PQ/MEMC AUDIT")
    $script:Report.Add("Collected: " + (Get-Date -Format o))
    $script:Report.Add("ADB serial: <REDACTED>")
    $script:Report.Add("Model: " + (Redact-Text $model $script:Serial))
    $script:Report.Add("Device: " + (Redact-Text $device $script:Serial))
    $script:Report.Add("Board platform: " + (Redact-Text $platform $script:Serial))
    $script:Report.Add("Fingerprint: " + (Redact-Text $fingerprint $script:Serial))
    $script:Report.Add("SAFETY: read commands and adb pull only; no TV configuration is modified.")

    Read-TV "01. REGISTERED ANDROID BINDER SERVICES" "service list"
    Read-TV "02. AVAILABLE DUMPSYS SERVICES" "dumpsys -l"
    Read-TV "03. HIDL SERVICE REGISTRY (IF AVAILABLE)" "lshal list"
    Read-TV "04. TV INPUT SERVICE DUMP" "dumpsys tv_input"
    Read-TV "05. MEDIA RESOURCE MANAGER DUMP" "dumpsys media.resource_manager"
    Read-TV "06. MEDIA METRICS DUMP" "dumpsys media.metrics"
    Read-TV "07. RUNNING OEM PROCESSES" "ps -A"
    Read-TV "08. MSTAR AND MEDIATEK PROPERTIES" "getprop | grep -Ei 'mstar|mediatek|mtk|m7332|mt96|pq|memc|motion|picture|quality|display|video'"
    Read-TV "09. VENDOR INIT SERVICE STATES" "getprop | grep -E '^\[init\.svc\.'"
    Read-TV "10. LOADED KERNEL MODULES" "cat /proc/modules"
    Read-TV "11. MSTAR MODULE METADATA AND PARAMETERS" 'for m in kdrv_alg kdrv_xc mdrv_ldm mik utpa2k dtv_driver mstar_fbdev_mi; do echo ==== /sys/module/$m; if [ -d /sys/module/$m ]; then ls -la /sys/module/$m; ls -la /sys/module/$m/parameters 2>/dev/null; else echo NOT_EXPOSED; fi; done'
    Read-TV "12. DISPLAY AND FRAMEBUFFER PLATFORM NODES" 'for d in /sys/class/graphics/fb0 /sys/class/graphics/fb1 /sys/devices/platform/Mstar-fb.0 /sys/devices/platform/Mstar-fbdev.0; do echo ==== $d; ls -la $d 2>/dev/null; done'
    Read-TV "13. VENDOR VINTF MANIFEST FILES" "find /vendor/etc/vintf /odm/etc/vintf -maxdepth 4 -type f 2>/dev/null"
    Read-TV "14. VENDOR INIT RC FILE INVENTORY" "find /vendor/etc/init /odm/etc/init -maxdepth 4 -type f 2>/dev/null"
    Read-TV "15. VINTF SERVICE DECLARATIONS" 'for f in /vendor/etc/vintf/manifest.xml /vendor/etc/vintf/manifest/*.xml /odm/etc/vintf/manifest.xml /odm/etc/vintf/manifest/*.xml; do if [ -r $f ]; then echo ==== $f; cat $f; fi; done'
    Read-TV "16. OEM INIT REFERENCES TO TV DISPLAY PQ" 'for f in /vendor/etc/init/*.rc /vendor/etc/init/hw/*.rc /odm/etc/init/*.rc; do if [ -r $f ]; then echo ==== $f; grep -Ei mtk $f; grep -Ei mstar $f; grep -Ei tv- $f; grep -Ei display $f; grep -Ei pq $f; grep -Ei picture $f; grep -Ei video $f; grep -Ei media $f; grep -Ei memc $f; grep -Ei motion $f; grep -Ei xc $f; grep -Ei utopia $f; fi; done'
    Read-TV "17. TV AND PICTURE CONFIGURATION CONTENTS" 'for f in /vendor/etc/feature.xml /vendor/etc/feature_default.xml /vendor/etc/tv-settings-configs.xml /vendor/etc/VendorPlayer.cfg /vendor/etc/hwcomposer13.ini /vendor/etc/utopia.conf /vendor/etc/global_settings.txt; do if [ -r $f ]; then echo ==== $f; cat $f; fi; done'
    Read-TV "18. CODEC DECLARATIONS AND PERFORMANCE PROFILES" 'for f in /vendor/etc/media_codecs.xml /vendor/etc/media_codecs_performance.xml /vendor/etc/media_codecs_google_video_le.xml; do if [ -r $f ]; then echo ==== $f; grep -Ei avc $f; grep -Ei hevc $f; grep -Ei h264 $f; grep -Ei h265 $f; grep -Ei vp9 $f; grep -Ei av1 $f; grep -Ei mpeg $f; grep -Ei width $f; grep -Ei height $f; grep -Ei frame $f; grep -Ei secure $f; grep -Ei decoder $f; fi; done'
    Read-TV "19. MATCHING VENDOR LIBRARY AND BINARY FILENAMES" "find /vendor/lib /vendor/lib/hw /vendor/bin /vendor/bin/hw /odm/lib /odm/bin -maxdepth 4 -type f 2>/dev/null | grep -Ei 'mstar|mapi|utopia|video|vdec|display|pq|scaler|xc|miu|gflip|memc|motion|tv'"
    Read-TV "20. MATCHING SYSFS AND PLATFORM NODE NAMES" "find /sys/class /sys/devices/platform -maxdepth 4 2>/dev/null | grep -Ei 'mstar|mediatek|mtk|video|vdec|display|pq|scaler|xc|memc|motion|frame|film'"
    Read-TV "21. MEDIA CODEC STATE (MAY NOT BE EXPOSED UNDER THIS SERVICE NAME)" "dumpsys media.codec"
    Read-TV "22. DISPLAY MODES AND REFRESH STATE" "wm size; wm density; dumpsys display"
    Read-TV "23. SURFACEFLINGER SUMMARY" "dumpsys SurfaceFlinger"

    Add-Section "SELECTED VENDOR LIBRARY PULLS AND LOCAL STRING ANALYSIS"
    $known = @(
        "/vendor/lib/hw/hwcomposer.m7332.so",
        "/vendor/lib/hw/gralloc.m7332.so",
        "/vendor/lib/hw/tv_input.m7332.so"
    )
    foreach ($path in $known) { Pull-And-Scan $path }

    $inventory = @(& $script:Adb -s $script:Serial shell "find /vendor/lib -maxdepth 2 -type f 2>/dev/null" 2>&1)
    $candidatePaths = @($inventory | ForEach-Object { ([string]$_).Trim() } | Where-Object {
        $_ -match '^/vendor/lib/[^/]+\.so$' -and
        $_ -match '(?i)mstar|mapi|utopia|video|vdec|display|pq|scaler|xc|gflip|memc|motion'
    } | Select-Object -Unique -First 12)
    foreach ($path in $candidatePaths) { Pull-And-Scan $path }

    Add-Section "AUDIT LIMITATIONS AND INTERPRETATION"
    $script:Report.Add("A matching filename/string is a lead, not proof of an active MEMC engine.")
    $script:Report.Add("A missing result may mean the interface is closed, renamed, or permission-restricted.")
    $script:Report.Add("This is a read-only software inventory; it does not test interpolation quality or frame output.")
    $script:Report.Add("No Factory Menu, PQ COM, UART, NVRAM, sysfs writes, settings writes, or firmware changes were performed.")
    $script:Report.Add("Vendor libraries pulled for analysis are copied to this PC only.")

    $script:Report.Add("")
    $script:Report.Add("END OF DEEP READ-ONLY AUDIT")
    $reportPath = Join-Path $OutputDirectory "M7332_DEEP_MEMC_AUDIT.txt"
    $script:Report | Out-File -LiteralPath $reportPath -Encoding UTF8

    $zipPath = "$OutputDirectory.zip"
    Compress-Archive -Path (Join-Path $OutputDirectory "*") -DestinationPath $zipPath -Force
    Write-Host ""
    Write-Host "Глубокий read-only аудит завершён." -ForegroundColor Green
    Write-Host "Отчёт: $reportPath"
    Write-Host "Архив: $zipPath"
    Write-Host "Телевизор не перенастраивался; данные с него только читались и копировались на этот компьютер."
    Write-Host "Перед отправкой можно проверить архив; серийный номер, MAC и IP в текстовом отчёте маскируются."
} catch {
    Write-Host ("ОШИБКА: " + $_.Exception.Message) -ForegroundColor Red
    if ($OutputDirectory -and (Test-Path -LiteralPath $OutputDirectory)) {
        $_ | Out-String | Out-File -LiteralPath (Join-Path $OutputDirectory "ERROR.txt") -Encoding UTF8
    }
    exit 1
}
