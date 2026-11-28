param(
    [string]$Target = "192.168.1.102:5555"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$script:Report = Join-Path $PSScriptRoot "FOCUSED_MEMC_AUDIT.txt"
$script:PullDir = Join-Path $env:TEMP "TeslaMEMC_FOCUSED_BINARIES"

New-Item -ItemType Directory -Path $script:PullDir -Force | Out-Null

function Add-Section([string]$Name) {
    Add-Content -LiteralPath $script:Report -Value ""
    Add-Content -LiteralPath $script:Report -Value ("=" * 72)
    Add-Content -LiteralPath $script:Report -Value $Name
    Add-Content -LiteralPath $script:Report -Value ("=" * 72)
}

function Invoke-Adb([string[]]$ArgsList) {
    $out = @(& $script:Adb -s $script:Target @ArgsList 2>&1)
    $code = $LASTEXITCODE
    return [pscustomobject]@{ Output = $out; ExitCode = $code }
}

function Run-Adb([string]$Name, [string[]]$ArgsList, [switch]$Capture) {
    Add-Section $Name
    $result = Invoke-Adb $ArgsList
    if ($result.Output.Count -gt 0) {
        Add-Content -LiteralPath $script:Report -Value ($result.Output | ForEach-Object { [string]$_ })
    }
    if ($result.ExitCode -ne 0) {
        Add-Content -LiteralPath $script:Report -Value ("[Exit code: " + $result.ExitCode + "]")
    }
    if ($Capture) { return ,$result.Output }
}

function Get-PrintableStrings([string]$Path) {
    $bytes = [IO.File]::ReadAllBytes($Path)
    $items = New-Object 'System.Collections.Generic.List[string]'
    $ascii = [Text.Encoding]::ASCII.GetString($bytes)
    foreach ($m in [regex]::Matches($ascii, '[\x20-\x7E]{4,}')) { $items.Add($m.Value) }
    $wide = [Text.Encoding]::Unicode.GetString($bytes)
    foreach ($m in [regex]::Matches($wide, '[\x20-\x7E]{4,}')) { $items.Add($m.Value) }
    return @($items | Select-Object -Unique)
}

function Pull-And-Inspect([string]$RemotePath) {
    $leaf = [IO.Path]::GetFileName($RemotePath)
    $safeLeaf = ($RemotePath -replace '[^A-Za-z0-9_.-]', '_') + ".bin"
    $localPath = Join-Path $script:PullDir $safeLeaf
    Add-Section ("Extract printable strings: " + $RemotePath)
    $pullOutput = @(& $script:Adb -s $script:Target pull $RemotePath $localPath 2>&1)
    $pullCode = $LASTEXITCODE
    if ($pullCode -ne 0 -or !(Test-Path -LiteralPath $localPath)) {
        Add-Content -LiteralPath $script:Report -Value ($pullOutput | ForEach-Object { [string]$_ })
        Add-Content -LiteralPath $script:Report -Value ("[PULL FAILED; exit code " + $pullCode + "]")
        return
    }
    Add-Content -LiteralPath $script:Report -Value ("Local file: " + $localPath)
    Add-Content -LiteralPath $script:Report -Value ("File bytes: " + (Get-Item -LiteralPath $localPath).Length)
    $strings = Get-PrintableStrings $localPath
    $pattern = '(?i)memc|motion|interpolat|frame.?rate|de.?judder|de.?blur|smooth|mapi|utopia|mstar|m7332|scaler|video.?engine|vdec|display.?engine|gflip|picture.?quality|film.?mode|cadence|motion.?vector|pq_|xc_|kdrv'
    $hits = @($strings | Where-Object { $_ -match $pattern } | Select-Object -First 300)
    Add-Content -LiteralPath $script:Report -Value ("Printable strings found: " + $strings.Count)
    Add-Content -LiteralPath $script:Report -Value ("Relevant string matches: " + $hits.Count)
    if ($hits.Count -gt 0) {
        Add-Content -LiteralPath $script:Report -Value $hits
    } else {
        Add-Content -LiteralPath $script:Report -Value "[No matching printable strings]"
    }
}

try {
    Set-Content -LiteralPath $script:Report -Encoding UTF8 -Value @(
        "TESLA 55S906BUS - FOCUSED READ-ONLY MSTAR / MEMC AUDIT",
        ("Collected: " + (Get-Date -Format o)),
        "Target is queried read-only. Selected vendor libraries are copied to this PC for string inspection.",
        "No TV settings, firmware, partitions, or system files are modified."
    )

    $adbCommand = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $adbCommand) { $adbCommand = Get-Command adb -ErrorAction SilentlyContinue }
    if ($adbCommand) {
        $script:Adb = $adbCommand.Source
    } else {
        $toolDir = Join-Path $env:LOCALAPPDATA "TeslaMEMC\platform-tools"
        $script:Adb = Join-Path $toolDir "adb.exe"
        if (-not (Test-Path -LiteralPath $script:Adb)) {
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

    $script:Target = $Target.Trim()
    & $script:Adb start-server | Out-Null
    Write-Host ("[MEMC] Connecting to " + $script:Target)
    & $script:Adb connect $script:Target | Out-Host
    Start-Sleep -Seconds 2
    $devices = @(& $script:Adb devices)
    $authorized = @($devices | Where-Object { $_ -match ("^" + [regex]::Escape($script:Target) + "\s+device$") })
    if ($authorized.Count -eq 0) {
        Add-Content -LiteralPath $script:Report -Value "[BLOCKED] ADB is not authorized or target is unreachable."
        throw "ADB target is not in authorized device state."
    }

    Add-Content -LiteralPath $script:Report -Value ("Target: " + $script:Target)

    $props = Run-Adb "01 Relevant system properties" @("shell","getprop") -Capture
    Add-Section "01A Hardware, platform and build identity"
    $propHits = @($props | Where-Object { ([string]$_) -match '(?i)ro\.(board|hardware|product|mediatek|bootimage|build)\.|ro\.sky\.config\.(board|core|pid)|mstar|mediatek|m7332|mtk|mt96|init\.svc\.(mstarmmdisp|tv-mtk)' })
    Add-Content -LiteralPath $script:Report -Value ($propHits | ForEach-Object { [string]$_ })

    Run-Adb "02 Loaded kernel modules" @("shell","cat","/proc/modules")
    Run-Adb "03 Kernel version and architecture" @("shell","uname","-a")
    Run-Adb "04 Kernel config MEMC / MStar options (if exported)" @("shell","sh","-c","if [ -r /proc/config.gz ]; then zcat /proc/config.gz | grep -iE 'MSTAR|M7332|MEMC|MOTION|KDRV_XC|KDRV_ALG'; else echo '/proc/config.gz is not readable or not present'; fi")
    Run-Adb "05 MStar kernel module metadata" @("shell","sh","-c","for m in kdrv_xc kdrv_alg mdrv_ldm mik misck mwgifker xcker utpa2k mstar_fbdev_mi; do echo ==== $m; ls -la /sys/module/$m 2>&1; ls -la /sys/module/$m/parameters 2>&1; done")
    Run-Adb "06 MStar platform device nodes" @("shell","ls","-la","/dev")
    Run-Adb "07 MStar-related device node names" @("shell","sh","-c","ls -la /dev 2>/dev/null | grep -iE 'mstar|miu|mi_|xc|pq|disp|fb|video|memc|vdec|utopia'")
    Run-Adb "08 MStar framebuffer sysfs attributes" @("shell","sh","-c","for p in /sys/devices/platform/Mstar-fb.0 /sys/devices/platform/Mstar-fbdev.0 /sys/class/graphics/fb0 /sys/class/graphics/fb1; do echo ==== $p; ls -la $p 2>&1; done")
    Run-Adb "09 MStar platform device inventory" @("shell","ls","-la","/sys/devices/platform")
    Run-Adb "10 Kernel symbols related to video processing (if readable)" @("shell","sh","-c","if [ -r /proc/kallsyms ]; then grep -iE 'memc|motion|kdrv_xc|kdrv_alg|mapi_xc|mapi_pq|scaler|gflip|mstar.*disp|video.*(engine|proc)' /proc/kallsyms | head -n 300; else echo '/proc/kallsyms not readable'; fi")

    $pidOutput = Run-Adb "11 PID of MStar display daemon" @("shell","pidof","mstarmmdisp") -Capture
    $pidLine = ($pidOutput | ForEach-Object { [string]$_ }) -join " "
    $pids = @([regex]::Matches($pidLine, '\d+') | ForEach-Object { $_.Value })
    foreach ($pid in $pids) {
        Run-Adb ("12 mstarmmdisp process cmdline PID " + $pid) @("shell","cat",("/proc/" + $pid + "/cmdline"))
        Run-Adb ("13 mstarmmdisp loaded vendor libraries PID " + $pid) @("shell","sh","-c",("grep -iE 'mstar|mapi|utopia|xc|pq|disp|video|scaler|memc|motion' /proc/" + $pid + "/maps | head -n 250"))
    }

    $vendorLibs = Run-Adb "14 Vendor library names" @("shell","ls","-1","/vendor/lib") -Capture
    Run-Adb "15 Vendor init service definitions" @("shell","ls","-laR","/vendor/etc/init")
    Run-Adb "16 Vendor media codec declarations (relevant lines)" @("shell","sh","-c","grep -inE 'OMX\.MS|M7332|MSTAR|AVC|HEVC|VP9|MPEG|decoder|video' /vendor/etc/media_codecs.xml /vendor/etc/media_codecs_performance.xml 2>/dev/null")
    Run-Adb "17 TV image processing settings declarations" @("shell","sh","-c","grep -inE 'MEMC|MOTION|JUDDER|BLUR|SMOOTH|PQ|SCALER|FILM|DYNAMIC|VIDEO' /vendor/etc/tv-settings-configs.xml /vendor/etc/feature.xml /vendor/etc/feature_default.xml /vendor/etc/hwcomposer13.ini /vendor/etc/utopia.conf 2>/dev/null")
    Run-Adb "18 Vendor init references to MStar / display / video" @("shell","sh","-c","grep -RinE 'mstarmmdisp|kdrv_xc|kdrv_alg|memc|motion|mstar|utopia|display|video' /vendor/etc/init /vendor/etc/rc.local /vendor/etc/rc.local.partial 2>/dev/null | head -n 300")
    Run-Adb "19 Available HIDL services" @("shell","lshal")

    $knownPaths = @(
        "/vendor/lib/hw/hwcomposer.m7332.so",
        "/vendor/lib/hw/gralloc.m7332.so",
        "/vendor/lib/hw/tv_input.m7332.so",
        "/vendor/lib/libmi.so",
        "/vendor/lib/libmapi.so",
        "/vendor/lib/libmapi_xc.so",
        "/vendor/lib/libmapi_pq.so",
        "/vendor/lib/libmapi_utopia.so",
        "/vendor/lib/libutopia.so",
        "/vendor/lib/libMApi.so",
        "/vendor/lib/libMDrv.so"
    )
    foreach ($path in $knownPaths) { Pull-And-Inspect $path }

    $candidateNames = @($vendorLibs | ForEach-Object { ([string]$_).Trim() } | Where-Object {
        $_ -match '^[A-Za-z0-9_.+-]+\.so$' -and $_ -match '(?i)mstar|mapi|utopia|video|vdec|display|pq|scaler|xc|miu|gflip|memc|mst'
    } | Select-Object -Unique -First 30)
    foreach ($name in $candidateNames) {
        $path = "/vendor/lib/" + $name
        if ($knownPaths -notcontains $path) { Pull-And-Inspect $path }
    }

    Add-Content -LiteralPath $script:Report -Value ""
    Add-Content -LiteralPath $script:Report -Value "END OF FOCUSED REPORT"
    Add-Content -LiteralPath $script:Report -Value "Read-only focused audit completed."
    Write-Host ("[MEMC] Focused audit complete: " + $script:Report) -ForegroundColor Green
    Write-Host ("[MEMC] Pulled library copies: " + $script:PullDir)
    Read-Host "Press Enter to exit"
} catch {
    Add-Content -LiteralPath $script:Report -Value ("[AUDIT ERROR] " + $_.Exception.Message)
    Write-Host ("[MEMC] ERROR: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host ("Report: " + $script:Report)
    Read-Host "Press Enter to exit"
    exit 1
}
