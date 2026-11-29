param(
    [string]$Serial = "192.168.1.102:5555",
    [string]$OutputDirectory
)

# TESLA S906 / M7332: targeted MJC -> Android TV Settings -> HIDL/Utopia -> XC/PQ probe.
# TV-side actions are read-only: getprop, settings list, pm path, find, cat, lshal, adb pull.
# No settings put, setprop, service call, ioctl, root, sysfs/NVRAM writes, Factory Menu or flash.

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

function Redact([string]$s) {
    if ($script:Serial) { $s = $s.Replace($script:Serial, "<ADB_SERIAL_REDACTED>") }
    $s = [regex]::Replace($s, '(?i)\b(?:[0-9a-f]{2}:){5}[0-9a-f]{2}\b', '<MAC_REDACTED>')
    $s = [regex]::Replace($s, '(?<!\d)(?:\d{1,3}\.){3}\d{1,3}(?::\d+)?(?!\d)', '<IP_REDACTED>')
    return $s
}
function Section([string]$name) {
    $script:log.Add("")
    $script:log.Add(("=" * 74))
    $script:log.Add($name)
    $script:log.Add(("=" * 74))
}
function ReadTV([string]$name, [string]$cmd) {
    Write-Host ("[READ] " + $name) -ForegroundColor Cyan
    Section $name
    $script:log.Add("READ ONLY: adb shell $cmd")
    $out = @(& $script:adb -s $script:Serial shell $cmd 2>&1)
    $code = $LASTEXITCODE
    if (!$out.Count) { $script:log.Add("[NO OUTPUT]") }
    foreach ($line in $out) { $script:log.Add((Redact ([string]$line))) }
    if ($code -ne 0) { $script:log.Add("[EXIT CODE: $code]") }
    Write-Host ("[READ DONE] {0} ({1} lines, exit {2})" -f $name, $out.Count, $code)
}
function ExtractStrings([string]$path) {
    Write-Host "[SCAN] Читаю бинарный файл..." -ForegroundColor DarkCyan
    $bytes = [IO.File]::ReadAllBytes($path)
    $result = New-Object 'System.Collections.Generic.List[string]'
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    foreach ($enc in @([Text.Encoding]::ASCII, [Text.Encoding]::Unicode)) {
        $str = $enc.GetString($bytes)
        foreach ($m in [regex]::Matches($str, '[\x20-\x7E]{5,}')) {
            if ($seen.Add($m.Value)) { $result.Add($m.Value) }
        }
        Remove-Variable str -ErrorAction SilentlyContinue
    }
    Write-Host ("[SCAN] Извлечено уникальных строк: {0}" -f $result.Count)
    return ,$result.ToArray()
}
function PullAndScan([string]$remote) {
    $script:index++
    $name = [IO.Path]::GetFileName($remote)
    if (!$name) { $name = "artifact.bin" }
    $name = [regex]::Replace($name, '[^A-Za-z0-9_.-]', '_')
    $local = Join-Path $script:artifacts ("{0:D3}_{1}" -f $script:index, $name)
    Section ("PULL + STRING SCAN: " + $remote)
    $stdout = $local + ".stdout.txt"; $stderr = $local + ".stderr.txt"
    Write-Host ("[PULL] " + $remote) -ForegroundColor Cyan
    $args = '-s "{0}" pull "{1}" "{2}"' -f $script:Serial, $remote, $local
    $p = Start-Process -FilePath $script:adb -ArgumentList $args -Wait -PassThru -NoNewWindow -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    foreach ($f in @($stdout,$stderr)) {
        if (Test-Path $f) { foreach ($line in (Get-Content $f -ErrorAction SilentlyContinue)) { $script:log.Add((Redact ([string]$line))) } }
    }
    if ($p.ExitCode -ne 0 -or !(Test-Path $local)) {
        $script:log.Add("[PULL FAILED: $($p.ExitCode)]")
        Write-Host ("[PULL FAILED] {0} (exit {1})" -f $remote, $p.ExitCode) -ForegroundColor Yellow
        return
    }
    $item = Get-Item $local
    $script:log.Add("Bytes: $($item.Length)")
    if ($item.Length -eq 0) { $script:log.Add("[EMPTY FILE]"); return }
    Write-Host ("[PULL DONE] {0:N0} bytes; считаю SHA256..." -f $item.Length) -ForegroundColor Green
    $script:log.Add("SHA256: $((Get-FileHash $local -Algorithm SHA256).Hash)")
    $pattern = '(?i)\bMJC\b|vendor\.mtk\.mjc|tv_picture_advanced_video_MJC|motion|judder|de.?blur|de.?judder|MEMC|interpolat|MApi.*(XC|PQ)|MDrv.*(XC|PQ)|MtkTv.*(Picture|Display)|MODULE_(XC|PQ)|utopia|pqu|PQ_|XC_'
    Write-Host "[SCAN START] Ищу строки MJC / MEMC / XC / PQ..." -ForegroundColor DarkCyan
    $allStrings = @(ExtractStrings $local)
    $hits = @($allStrings | Where-Object { $_ -match $pattern } | Select-Object -First 500)
    Remove-Variable allStrings -ErrorAction SilentlyContinue
    $script:log.Add("Relevant strings: $($hits.Count)")
    if ($hits.Count) {
        $hits | ForEach-Object { Redact ([string]$_) } | Out-File ($local + ".matches.txt") -Encoding UTF8
        foreach ($h in ($hits | Select-Object -First 180)) { $script:log.Add((Redact ([string]$h))) }
        if ($hits.Count -gt 180) { $script:log.Add("[Remaining matches saved beside binary]") }
    } else { $script:log.Add("[NO MATCHING PRINTABLE STRINGS]") }
    Write-Host ("[SCAN DONE] {0}: {1} relevant strings" -f $name, $hits.Count)
}

try {
    $c = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (!$c) { $c = Get-Command adb -ErrorAction SilentlyContinue }
    if (!$c) { throw "adb.exe не найден в PATH." }
    $script:adb = $c.Source
    $script:Serial = $Serial.Trim()
    if ([string]::IsNullOrWhiteSpace($OutputDirectory)) {
        $base = [Environment]::GetFolderPath("Desktop")
        if (!$base -or !(Test-Path $base)) { $base = [Environment]::GetFolderPath("MyDocuments") }
        $OutputDirectory = Join-Path $base ("TESLA_M7332_MJC_PROBE_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
    }
    New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null
    $script:artifacts = Join-Path $OutputDirectory "artifacts"
    New-Item -ItemType Directory -Path $script:artifacts -Force | Out-Null
    Write-Host ("[OUTPUT] " + $OutputDirectory)
    $script:log = New-Object 'System.Collections.Generic.List[string]'
    $script:index = 0
    & $script:adb start-server | Out-Null
    & $script:adb connect $script:Serial | Out-Null
    $rows = @(& $script:adb devices)
    if (!($rows | Where-Object { [string]$_ -match ('^' + [regex]::Escape($script:Serial) + '\s+device$') })) {
        throw "ADB не подключён/не авторизован. Подтверди запрос отладки на телевизоре."
    }
    $fp = (& $script:adb -s $script:Serial shell getprop ro.build.fingerprint 2>&1 | Out-String).Trim()
    $dev = (& $script:adb -s $script:Serial shell getprop ro.product.device 2>&1 | Out-String).Trim()
    $model = (& $script:adb -s $script:Serial shell getprop ro.product.model 2>&1 | Out-String).Trim()
    $platform = (& $script:adb -s $script:Serial shell getprop ro.board.platform 2>&1 | Out-String).Trim()
    if ($dev -ne "SW4H" -and $model -notmatch "S906|Tesla" -and $fp -notmatch "SW4H") { throw "Это не подтверждённый TESLA S906/SW4H — остановка." }
    $script:log.Add("TESLA S906 / M7332 - TARGETED MJC/XC/PQ READ-ONLY PROBE")
    $script:log.Add("Collected: " + (Get-Date -Format o))
    $script:log.Add("ADB serial: <REDACTED>")
    $script:log.Add("Model: $model; device: $dev; platform: $platform")
    $script:log.Add("Fingerprint: " + (Redact $fp))
    $script:log.Add("SAFETY: read-only TV commands and adb pull only.")

    ReadTV "01. MJC / MOTION / PQ PROPERTIES" "getprop | grep -Ei 'mjc|motion|judder|memc|pq|picture|display'"
    ReadTV "02. EXACT MJC PROPERTY VALUES (READ ONLY)" "getprop vendor.mtk.mjc; getprop persist.vendor.mtk.mjc; getprop ro.vendor.mtk.mjc"
    ReadTV "03. PROPERTY CONTEXTS" "for f in /vendor/etc/selinux/vendor_property_contexts /vendor/etc/selinux/plat_property_contexts /system/etc/selinux/plat_property_contexts; do if [ -r `$f ]; then echo ==== `$f; grep -inE 'mjc|motion|pq' `$f; fi; done"
    ReadTV "04. ANDROID SETTINGS DATABASE KEYS (LIST ONLY)" "settings list system | grep -Ei 'mjc|motion|judder|memc|pq|picture'; settings list global | grep -Ei 'mjc|motion|judder|memc|pq|picture'; settings list secure | grep -Ei 'mjc|motion|judder|memc|pq|picture'"
    ReadTV "05. TV/HIDL SERVICES" "lshal list 2>/dev/null | grep -Ei 'mediatek.*tv|mstar.*disp|mmdisp|mtktv|mtkrm|mtal|mjc|pq'; service list | grep -Ei 'tv|display|media'"
    ReadTV "06. TV SETTINGS PACKAGES / APK PATHS" "pm path com.android.tv.settings; pm path com.smartdevice.livetv; pm path com.mediatek.tvinput; pm path com.mediatek.tv.agent; pm path com.mediatek.tvinputservice.arbitratorservice"
    ReadTV "07. TV/VIDEO SERVICES AND PROCESSES" "ps -A | grep -Ei 'tv.settings|livetv|mtktv|mmdisp|mtal|mtkrm|factory|dtv_svc|midaemon|surfaceflinger'"
    ReadTV "08. XC / MIK / VIDEO SYSFS ATTRIBUTES (NAMES ONLY)" "for d in /sys/class/scaler/scaler /sys/class/mik/mik!video /sys/class/video4linux /sys/devices/platform/Mstar-localdimming.0; do echo ==== `$d; ls -la `$d 2>/dev/null; readlink -f `$d 2>/dev/null; done"
    ReadTV "09. SELECTED XC / VIDEO ATTRIBUTE CONTENTS (READ ONLY)" "for f in /sys/class/scaler/scaler/uevent /sys/class/scaler/scaler/modalias /sys/class/mik/mik!video/uevent /sys/class/mik/mik!video/modalias; do if [ -r `$f ]; then echo ==== `$f; cat `$f; fi; done"
    ReadTV "10. VENDOR XC/PQ/MSTAR LIBRARY INVENTORY" "find /vendor/lib /vendor/lib/hw /vendor/bin /vendor/bin/hw /vendor/lib/modules -maxdepth 3 -type f 2>/dev/null | grep -Ei 'mstar|mapi|utopia|pq|xc|tvapi|factory|mmdisp|mtal|mtkrm|dtv|video|vdec'"
    ReadTV "11. TV SETTINGS MJC KEY CONTEXT" "grep -n -B 8 -A 10 'tv_picture_advanced_video_MJC' /vendor/etc/tv-settings-configs.xml; grep -n -B 4 -A 4 '<pref>MJC</pref>' /vendor/etc/tv-settings-configs.xml"
    ReadTV "12. VINTF MJC-RELATED DECLARATIONS" "grep -inE -B 3 -A 5 'mtktvapi|mtktvfactory|mtktvapicustom|mmdisp|mtkmtal|mtkrm|mjc|pq' /vendor/etc/vintf/manifest.xml"

    $targets = @(
        "/vendor/lib/libutopia.so",
        "/vendor/lib/libOMX.MStar.so",
        "/vendor/lib/kdrv_xc.ko",
        "/vendor/lib/kdrv_alg.ko",
        "/vendor/lib/modules/kdrv_xc.ko",
        "/vendor/lib/modules/kdrv_alg.ko",
        "/vendor/lib/mstar.hardware.mmdisp@1.0-impl.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0-impl.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0.so"
    )
    foreach ($remote in $targets) { PullAndScan $remote }

    foreach ($pkg in @("com.android.tv.settings","com.smartdevice.livetv","com.mediatek.tvinput","com.mediatek.tv.agent")) {
        Write-Host ("[APK CHECK] " + $pkg) -ForegroundColor Cyan
        $paths = @(& $script:adb -s $script:Serial shell "pm path $pkg" 2>&1)
        foreach ($line in $paths) {
            if ([string]$line -match '^package:(/.*\.apk)$') { PullAndScan $Matches[1] }
        }
    }

    $script:log.Add("")
    $script:log.Add("END OF TARGETED MJC PROBE")
    $script:log.Add("No activation was attempted; no setting/property/service was changed.")
    $report = Join-Path $OutputDirectory "TESLA_M7332_MJC_XC_PQ_PROBE.txt"
    Write-Host "[REPORT] Сохраняю текстовый отчёт..."
    $script:log | Out-File -LiteralPath $report -Encoding UTF8
    $zip = "$OutputDirectory.zip"
    Write-Host "[ZIP] Упаковываю собранные данные..."
    Compress-Archive -Path (Join-Path $OutputDirectory "*") -DestinationPath $zip -Force
    Write-Host "ГОТОВО: $report" -ForegroundColor Green
    Write-Host "АРХИВ: $zip"
    Write-Host "Телевизор не перенастраивался; сняты только данные для чтения."
} catch {
    Write-Host ("ОШИБКА: " + $_.Exception.Message) -ForegroundColor Red
    if ($OutputDirectory -and (Test-Path $OutputDirectory)) { $_ | Out-String | Out-File (Join-Path $OutputDirectory "ERROR.txt") -Encoding UTF8 }
    exit 1
}
