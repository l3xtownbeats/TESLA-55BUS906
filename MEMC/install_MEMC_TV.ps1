param(
    [string]$Target = "192.168.1.102:5555"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

function Say([string]$Message) {
    Write-Host "[MEMC] $Message" -ForegroundColor Cyan
}

function Fail([string]$Message) {
    Write-Host "[MEMC] $Message" -ForegroundColor Red
    Read-Host "Нажми Enter для закрытия"
    exit 1
}

try {
    $apk = Get-ChildItem -LiteralPath $PSScriptRoot -Filter "app-debug.apk" -File -Recurse |
        Select-Object -First 1
    if (-not $apk) {
        Fail "Не найден app-debug.apk. Сначала распакуй ZIP-артефакт MEMC-debug-apk в эту папку."
    }

    $adbCommand = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $adbCommand) { $adbCommand = Get-Command adb -ErrorAction SilentlyContinue }

    if ($adbCommand) {
        $adb = $adbCommand.Source
    } else {
        $sdkRoot = Join-Path $env:LOCALAPPDATA "TeslaMEMC\platform-tools"
        $adb = Join-Path $sdkRoot "adb.exe"
        if (-not (Test-Path $adb)) {
            Say "ADB не найден. Загружаю официальные Google Android Platform-Tools…"
            [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
            $tempRoot = Join-Path $env:TEMP "TeslaMEMC-PlatformTools"
            New-Item -ItemType Directory -Force -Path $tempRoot | Out-Null
            $zip = Join-Path $tempRoot "platform-tools.zip"
            Invoke-WebRequest -Uri "https://dl.google.com/android/repository/platform-tools-latest-windows.zip" -OutFile $zip -UseBasicParsing
            Expand-Archive -LiteralPath $zip -DestinationPath $tempRoot -Force
            $sourceAdb = Join-Path $tempRoot "platform-tools\adb.exe"
            if (-not (Test-Path $sourceAdb)) { Fail "Не удалось распаковать adb.exe." }
            New-Item -ItemType Directory -Force -Path $sdkRoot | Out-Null
            Copy-Item -Path (Join-Path $tempRoot "platform-tools\*") -Destination $sdkRoot -Recurse -Force
        }
    }

    Say "APK: $($apk.FullName)"
    Say "Подключаюсь к телевизору $Target …"
    & $adb start-server | Out-Null
    $connectOutput = & $adb connect $Target 2>&1
    $connectOutput | ForEach-Object { Write-Host $_ }
    Start-Sleep -Seconds 2

    $deviceLine = (& $adb devices) | Where-Object { $_ -match "^$([regex]::Escape($Target))\s+device$" }
    if (-not $deviceLine) {
        $unauthorized = (& $adb devices) | Where-Object { $_ -match "^$([regex]::Escape($Target))\s+unauthorized$" }
        if ($unauthorized) {
            Say "На экране телевизора подтверди запрос «Разрешить отладку по USB/сети»."
            for ($i = 0; $i -lt 15; $i++) {
                Start-Sleep -Seconds 2
                $deviceLine = (& $adb devices) | Where-Object { $_ -match "^$([regex]::Escape($Target))\s+device$" }
                if ($deviceLine) { break }
            }
        }
    }

    if (-not $deviceLine) {
        Fail "Телевизор не авторизован или ADB недоступен. На ТВ включи «Отладка по сети / ADB debugging», проверь IP 192.168.1.102 и повтори запуск. Не открывай ADB в интернет."
    }

    Say "Устанавливаю MEMC…"
    & $adb -s $Target install -r $apk.FullName
    if ($LASTEXITCODE -ne 0) { Fail "Установка APK завершилась ошибкой (код $LASTEXITCODE)." }

    Say "Запускаю MEMC на телевизоре…"
    & $adb -s $Target shell monkey -p tv.memc.player.debug 1
    if ($LASTEXITCODE -ne 0) { Fail "APK установлен, но автоматический запуск не удался. Запусти MEMC из списка приложений." }

    Write-Host ""
    Write-Host "MEMC установлен. Запусти фильм из LAMPA и выбери внешний плеер MEMC." -ForegroundColor Green
    Write-Host "Начни с уровня 3/10. Это экспериментальная сборка: качество и синхронизация ещё требуют проверки на самом ТВ."
    Read-Host "Нажми Enter для закрытия"
}
catch {
    Fail $_.Exception.Message
}
