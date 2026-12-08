param(
    [string]$Serial
)

$ErrorActionPreference = "Continue"
$adbCommand = Get-Command adb -ErrorAction SilentlyContinue
if (-not $adbCommand) {
    Write-Host "ADB не найден. Установи Android Platform Tools и добавь adb в PATH." -ForegroundColor Red
    exit 1
}
$script:adb = $adbCommand.Source
$deviceOutput = & $script:adb devices 2>&1
$available = @()
foreach ($line in $deviceOutput) {
    if ([string]$line -match "^(\S+)\s+device(?:\s|$)") { $available += $Matches[1] }
}
if ([string]::IsNullOrWhiteSpace($Serial)) {
    if ($available.Count -ne 1) {
        Write-Host "Нужно одно авторизованное ADB-устройство. Найдено: $($available.Count)." -ForegroundColor Yellow
        $deviceOutput | ForEach-Object { Write-Host $_ }
        Write-Host "Для выбора устройства: .\collect_pq_backend_report.ps1 -Serial СЕРИЙНЫЙ_НОМЕР"
        exit 2
    }
    $Serial = $available[0]
}
if ($available -notcontains $Serial) {
    Write-Host "Устройство не авторизовано или не подключено." -ForegroundColor Red
    $deviceOutput | ForEach-Object { Write-Host $_ }
    exit 2
}

$report = [System.Collections.Generic.List[string]]::new()
function Add-Section([string]$Title) {
    $script:report.Add("")
    $script:report.Add(("=" * 68))
    $script:report.Add($Title)
    $script:report.Add(("=" * 68))
}
function Read-Adb([string]$Title, [string]$Command, [string]$Filter = "") {
    Add-Section $Title
    $script:report.Add("Команда: adb shell " + $Command)
    $lines = & $script:adb -s $script:Serial shell $Command 2>&1
    if ($Filter) { $lines = $lines | Select-String -Pattern $Filter }
    if (-not $lines) { $script:report.Add("[совпадений/вывода нет]") }
    else { foreach ($line in $lines) { $script:report.Add([string]$line) } }
}

$report.Add("TESLA 55S906BUS / MT9602 - read-only PQ/MEMC audit")
$report.Add("Дата: " + (Get-Date -Format "yyyy-MM-dd HH:mm:ss zzz"))
$report.Add("ADB serial: [REDACTED]")
$report.Add("БЕЗОПАСНОСТЬ: только чтение; настройки, Factory Menu, NVRAM и файлы ТВ не меняются.")
$script:Serial = $Serial

# Use an allowlist for identity fields. Do not dump all getprop values:
# unrestricted properties may contain serials, MAC addresses or DRM/device identifiers.
Read-Adb "1. ИДЕНТИФИКАЦИЯ ПЛАТФОРМЫ (ALLOWLIST)" "getprop ro.product.model; getprop ro.product.name; getprop ro.product.device; getprop ro.product.board; getprop ro.board.platform; getprop ro.hardware; getprop ro.boot.hardware; getprop ro.mediatek.platform; getprop ro.build.fingerprint; getprop ro.build.version.release; getprop ro.build.version.sdk"
Read-Adb "2. СВОЙСТВА, СВЯЗАННЫЕ С PQ / MEMC" "getprop" "memc|motion|pq|picture|quality|mstar|mediatek|mtk|9602|9632|7332"
Read-Adb "3. РАЗМЕР И РЕЖИМЫ ДИСПЛЕЯ" "wm size; wm density; dumpsys display"
Read-Adb "4. РЕЖИМЫ SURFACEFLINGER" "dumpsys SurfaceFlinger" "Display|refresh|fps|period|mode|resolution"
Read-Adb "5. ЗАРЕГИСТРИРОВАННЫЕ СЛУЖБЫ" "service list; dumpsys -l" "pq|picture|quality|video|mtk|mstar|media|display"
Read-Adb "6. ВИДЕОКОДЕКИ И MEDIA PIPELINE" "dumpsys media.codec"
Read-Adb "7. СИСТЕМНЫЕ ПАКЕТЫ ТВ / PQ" "pm list packages -s" "pq|picture|quality|video|mtk|mstar|tv"
Read-Adb "8. ЗАГРУЖЕННЫЕ МОДУЛИ ЯДРА" "cat /proc/modules" "mstar|mtk|mediatek|video|disp|pq|memc|motion|scaler|xc"
Read-Adb "9. ИМЕНА ФАЙЛОВ / БИБЛИОТЕК, СВЯЗАННЫХ С PQ" "find /vendor /odm /system_ext /product -maxdepth 5 -type f 2>/dev/null" "memc|motion|pq|picture|quality|scaler|video|mtk|mstar"
Read-Adb "10. ИМЕНА УЗЛОВ SYSFS / PLATFORM" "find /sys/class /sys/devices/platform /dev -maxdepth 4 2>/dev/null" "memc|motion|pq|picture|quality|scaler|video|mtk|mstar"

$report.Add("")
$report.Add("КРИТЕРИИ: совпадение имени файла/службы не доказывает наличие рабочего MEMC engine.")
$report.Add("Отсутствие совпадений не доказывает отсутствие закрытого или недоступного vendor backend.")
$report.Add("Серийный номер ADB не записан; полный getprop не сохраняется.")
$report.Add("UART, PQ COM и пункты Factory Menu скрипт не включает и не меняет.")
$report.Add("END OF REPORT")
$outPath = Join-Path $PSScriptRoot "PQ_BACKEND_REPORT.txt"
$report | Out-File -LiteralPath $outPath -Encoding UTF8
Write-Host "Готово: $outPath" -ForegroundColor Green
Write-Host "Скрипт выполнил только читающие ADB-команды; телевизор не изменялся."
