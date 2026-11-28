$ErrorActionPreference='Stop'
$ProgressPreference='SilentlyContinue'
$script:logLines = New-Object System.Collections.Generic.List[string]
function Log([string]$m) {
  $s=(Get-Date -Format 'HH:mm:ss')+' '+$m
  $script:logLines.Add($s); Write-Host $s -ForegroundColor Cyan
}
function Redact([string]$s,[string]$serial='') {
  if($serial){$s=$s.Replace($serial,'<ADB_SERIAL_REDACTED>')}
  $s=[regex]::Replace($s,'(?i)\b(?:[0-9a-f]{2}:){5}[0-9a-f]{2}\b','<MAC_REDACTED>')
  $s=[regex]::Replace($s,'(?<!\d)(?:\d{1,3}\.){3}\d{1,3}(?::\d+)?(?!\d)','<IP_REDACTED>')
  $s=[regex]::Replace($s,'(?im)^(\s*(?:ro\.)?(?:serialno|serial|wifi\.mac|bluetooth\.address|android_id)\s*[:=]\s*).+$','$1<REDACTED>')
  return $s
}
function Get-Adb {
  $c=Get-Command adb.exe -ErrorAction SilentlyContinue
  if(-not $c){$c=Get-Command adb -ErrorAction SilentlyContinue}
  if($c -and (Test-Path $c.Source)){return $c.Source}
  $p=Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe'
  if(Test-Path $p){return $p}
  $root=Join-Path $env:LOCALAPPDATA 'TeslaMEMCAuto'
  New-Item -ItemType Directory -Path $root -Force | Out-Null
  $zip=Join-Path $root 'platform-tools.zip'
  Log 'ADB не найден. Загружаю официальные Android Platform-Tools с dl.google.com...'
  [Net.ServicePointManager]::SecurityProtocol=[Net.SecurityProtocolType]::Tls12
  Invoke-WebRequest 'https://dl.google.com/android/repository/platform-tools-latest-windows.zip' -OutFile $zip -UseBasicParsing
  Expand-Archive -LiteralPath $zip -DestinationPath $root -Force
  $adb=Join-Path $root 'platform-tools\adb.exe'
  if(-not(Test-Path $adb)){throw 'adb.exe не найден после распаковки Google Platform-Tools'}
  return $adb
}
function Get-Devices([string]$adb) {
  $a=@()
  foreach($l in (& $adb devices 2>&1)){
    if([string]$l -match '^\s*(\S+)\s+(device|unauthorized|offline)\s*$'){
      $a += [pscustomobject]@{Serial=$Matches[1];State=$Matches[2]}
    }
  }
  return $a
}
function Shell-Read([string]$adb,[string]$serial,[string]$cmd) {
  $v=& $adb -s $serial shell $cmd 2>&1 | Out-String
  return (Redact $v $serial).TrimEnd()
}
try {
  $desktop=[Environment]::GetFolderPath('Desktop')
  if(-not $desktop -or -not(Test-Path $desktop)){$desktop=[Environment]::GetFolderPath('MyDocuments')}
  $stamp=Get-Date -Format 'yyyyMMdd_HHmmss'
  $outDir=Join-Path $desktop "TESLA_MEMC_DIAGNOSTIC_$stamp"
  New-Item -ItemType Directory -Path $outDir -Force | Out-Null
  Log "Папка результата: $outDir"
  $adb=Get-Adb
  & $adb start-server | Out-Null
  Start-Sleep 2
  $discovery=New-Object System.Collections.Generic.List[string]
  $devs=@(Get-Devices $adb)
  if($devs.Count -eq 0){
    Log 'Пробую указанный адрес телевизора 192.168.1.102 на стандартном ADB TCP-порту 5555...'
    $connectResult=& $adb connect '192.168.1.102:5555' 2>&1
    foreach($line in $connectResult){$discovery.Add((Redact ([string]$line)))}
    Start-Sleep 2
    $devs=@(Get-Devices $adb)
  }
  if($devs.Count -eq 0){
    Log 'USB/прямое ADB-подключение не найдено. Ищу только официальные ADB mDNS-анонсы локальной сети...'
    $mdns=& $adb mdns services 2>&1
    foreach($l in $mdns){$discovery.Add((Redact ([string]$l)))}
    $eps=@()
    foreach($l in $mdns){
      $s=[string]$l
      if($s -match '_adb-tls-connect\._tcp' -and $s -match '([A-Za-z0-9_.-]+:\d{2,5})'){$eps+=$Matches[1]}
    }
    foreach($ep in ($eps|Select-Object -Unique|Select-Object -First 8)){
      Log 'Пробую уже объявленную ADB TLS-точку...'
      & $adb connect $ep 2>&1 | ForEach-Object {$discovery.Add((Redact ([string]$_)))}
    }
    Start-Sleep 3
    $devs=@(Get-Devices $adb)
  }
  $ready=@($devs|Where-Object State -eq 'device')
  if(@($devs|Where-Object State -eq 'unauthorized').Count -gt 0 -and $ready.Count -eq 0){
    Log 'Ожидаю подтверждение ADB на экране ТВ — до 45 секунд...'
    for($i=0;$i -lt 15;$i++){Start-Sleep 3;$devs=@(Get-Devices $adb);$ready=@($devs|Where-Object State -eq 'device');if($ready.Count){break}}
  }
  $matches=@()
  foreach($d in $ready){
    $fp=(& $adb -s $d.Serial shell getprop ro.build.fingerprint 2>$null|Out-String).Trim()
    $device=(& $adb -s $d.Serial shell getprop ro.product.device 2>$null|Out-String).Trim()
    $model=(& $adb -s $d.Serial shell getprop ro.product.model 2>$null|Out-String).Trim()
    if($fp -match 'Tesla/SW4H_Tesla|SW4H_Tesla' -or $device -eq 'SW4H' -or $model -match '55S906|S906'){
      $matches+= [pscustomobject]@{Serial=$d.Serial;Fingerprint=$fp;Device=$device;Model=$model}
    }
  }
  if($matches.Count -eq 1){
    $t=$matches[0];$serial=$t.Serial
    Log 'Телевизор TESLA/SW4H обнаружен. Собираю диагностические данные только для чтения...'
    $report=New-Object System.Collections.Generic.List[string]
    $report.Add('TESLA 55S906BUS / MT9602 - READ-ONLY PQ/MEMC AUDIT')
    $report.Add('Date: '+(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'))
    $report.Add('ADB serial: <REDACTED>')
    $report.Add('Fingerprint: '+(Redact $t.Fingerprint $serial))
    $report.Add('Device: '+(Redact $t.Device $serial))
    $report.Add('Model: '+(Redact $t.Model $serial))
    $report.Add('No settings, NVRAM, Factory Menu or TV files are modified.')
    $sections=@(
      @('1. ALL SYSTEM PROPERTIES','getprop'),
      @('2. SERVICES','service list; dumpsys -l'),
      @('3. DISPLAY MODES','wm size; wm density; dumpsys display'),
      @('4. SURFACEFLINGER DISPLAY / REFRESH','dumpsys SurfaceFlinger | grep -Ei display|refresh|fps|period|mode|resolution'),
      @('5. MEDIACODEC','dumpsys media.codec'),
      @('6. SYSTEM TV / PQ PACKAGES','pm list packages -s | grep -Ei pq|picture|quality|video|mtk|mstar|tv'),
      @('7. PQ / MEMC LIBRARY FILENAMES','for d in /vendor/lib /vendor/lib/hw /vendor/bin /vendor/etc /system/lib /system/lib/hw /system/bin /system/etc /odm/lib /odm/etc; do if [ -d $d ]; then find $d -maxdepth 4 -type f 2>/dev/null; fi; done | grep -Ei memc|motion|pq|picture|quality|scaler|video|mtk|mstar|disp'),
      @('8. PQ / MEMC NODE NAMES','for d in /sys/class /sys/devices/platform /dev; do if [ -d $d ]; then find $d -maxdepth 4 2>/dev/null; fi; done | grep -Ei memc|motion|pq|picture|quality|scaler|video|mtk|mstar|disp'),
      @('9. CPU / MEMORY','cat /proc/cpuinfo; cat /proc/meminfo')
    )
    foreach($sec in $sections){
      Log $sec[0]
      $report.Add('');$report.Add(('='*65));$report.Add($sec[0]);$report.Add(('='*65))
      $v=Shell-Read $adb $serial $sec[1]
      if(-not $v){$v='[no output / command unavailable]'}
      $report.Add($v)
    }
    $report.Add('')
    $report.Add('Safety: no root, settings put, setprop, sysfs writes, NVRAM writes, Factory Menu changes or file pulls.')
    $report.Add('MEMC-like filenames alone do not prove an active interpolation engine.')
    $report|Out-File (Join-Path $outDir 'PQ_BACKEND_REPORT.txt') -Encoding UTF8
    $discovery.Add('ADB_TARGET_STATUS=TESLA_FOUND')
    $discovery.Add('Target is TESLA SW4H; device identifiers intentionally omitted.')
    $discovery|Out-File (Join-Path $outDir 'ADB_DISCOVERY.txt') -Encoding UTF8
    @'
Диагностика выполнена. Основной файл — PQ_BACKEND_REPORT.txt.
Скрипт удаляет серийный номер ADB, IP- и MAC-адреса.
Прикрепи ZIP-файл к чату.
'@|Out-File (Join-Path $outDir 'NEXT_STEP.txt') -Encoding UTF8
  } elseif($matches.Count -gt 1){
    Log 'Найдено несколько похожих устройств TESLA. Автоматически выбирать не буду.'
    'ADB_TARGET_STATUS=AMBIGUOUS_MULTIPLE_TESLA_DEVICES'|Out-File (Join-Path $outDir 'ADB_DISCOVERY.txt') -Encoding UTF8
  } else {
    Log 'Авторизованный телевизор пока не найден. Сохраняю статус подключения.'
    $discovery.Add('ADB_TARGET_STATUS=NOT_FOUND_OR_NOT_AUTHORIZED')
    $discovery.Add('Включи ADB debugging и один раз подтверди запрос разрешения на экране ТВ, затем повтори запуск.')
    $discovery|Out-File (Join-Path $outDir 'ADB_DISCOVERY.txt') -Encoding UTF8
    @'
Телевизор пока не доступен как авторизованное ADB-устройство.
Нужен один первоначальный шаг: включить отладку ADB на телевизоре и подтвердить запрос «Разрешить отладку» на экране ТВ.
Обходить это подтверждение скрипт не пытается.
'@|Out-File (Join-Path $outDir 'NEXT_STEP.txt') -Encoding UTF8
  }
  $script:logLines|Out-File (Join-Path $outDir 'RUN_LOG.txt') -Encoding UTF8
  $zip=Join-Path $desktop "TESLA_MEMC_DIAGNOSTIC_$stamp.zip"
  Compress-Archive -Path (Join-Path $outDir '*') -DestinationPath $zip -Force
  Log "Готово. Диагностический архив: $zip"
  Write-Host 'Телевизор не перенастраивался; Factory Menu и RAM CLEANER не затронуты.' -ForegroundColor Green
  Start-Process explorer.exe -ArgumentList $outDir
  Read-Host 'Прикрепи созданный ZIP к чату. Нажми Enter для закрытия'
} catch {
  Write-Host ('ОШИБКА: '+$_.Exception.Message) -ForegroundColor Red
  if($outDir -and (Test-Path $outDir)){
    $_|Out-String|Out-File (Join-Path $outDir 'ERROR.txt') -Encoding UTF8
    try{$zip=Join-Path $desktop 'TESLA_MEMC_DIAGNOSTIC_ERROR.zip';Compress-Archive -Path (Join-Path $outDir '*') -DestinationPath $zip -Force;Write-Host "Архив ошибки: $zip"}catch{}
  }
  Read-Host 'Нажми Enter для закрытия'
}
