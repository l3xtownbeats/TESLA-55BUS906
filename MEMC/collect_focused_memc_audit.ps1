param(
    [string]$Target = "192.168.1.102:5555"
)

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$report = Join-Path $PSScriptRoot "FOCUSED_MEMC_AUDIT.txt"
$pullDir = Join-Path $env:TEMP "TeslaMEMC_FOCUSED_BINARIES"
New-Item -ItemType Directory -Path $pullDir -Force | Out-Null

function Section([string]$Name) {
    Add-Content -LiteralPath $report -Value ""
    Add-Content -LiteralPath $report -Value ("=" * 72)
    Add-Content -LiteralPath $report -Value $Name
    Add-Content -LiteralPath $report -Value ("=" * 72)
}

function Invoke-Adb([string[]]$ArgsList) {
    $output = @(& $script:adb -s $script:Target @ArgsList 2>&1)
    $code = $LASTEXITCODE
    return [pscustomobject]@{ Output = $output; ExitCode = $code }
}

function Run-Adb([string]$Name, [string[]]$ArgsList) {
    Section $Name
    $result = Invoke-Adb $ArgsList
    if ($result.Output.Count -gt 0) {
        Add-Content -LiteralPath $report -Value ($result.Output | ForEach-Object { [string]$_ })
    }
    if ($result.ExitCode -ne 0) {
        Add-Content -LiteralPath $report -Value ("[Exit code: " + $result.ExitCode + "]")
    }
    return ,$result.Output
}

function Get-BinaryStrings([string]$Path) {
    $bytes = [IO.File]::ReadAllBytes($Path)
    $found = New-Object 'System.Collections.Generic.List[string]'

    $ascii = [Text.Encoding]::ASCII.GetString($bytes)
    foreach ($match in [regex]::Matches($ascii, '[\x20-\x7E]{4,}')) {
        $found.Add($match.Value)
    }

    $unicode = [Text.Encoding]::Unicode.GetString($bytes)
    foreach ($match in [regex]::Matches($unicode, '[\x20-\x7E]{4,}')) {
        $found.Add($match.Value)
    }

    return @($found | Select-Object -Unique)
}

function Pull-And-Inspect([string]$RemotePath) {
    $leaf = [IO.Path]::GetFileName($RemotePath)
    $localPath = Join-Path $pullDir $leaf
    Section ("Binary strings: " + $RemotePath)

    $pullOutput = @(& $script:adb -s $script:Target pull $RemotePath $localPath 2>&1)
    $pullCode = $LASTEXITCODE
    if ($pullCode -ne 0 -or !(Test-Path -LiteralPath $localPath)) {
        Add-Content -LiteralPath $report -Value ($pullOutput | ForEach-Object { [string]$_ })
        Add-Content -LiteralPath $report -Value ("[PULL FAILED; exit code " + $pullCode + "]")
        return
    }

    Add-Content -LiteralPath $report -Value ("Pulled bytes: " + (Get-Item -LiteralPath $localPath).Length)
    $allStrings = Get-BinaryStrings $localPath
    $pattern = '(?i)memc|motion|interpolat|frame.?rate|de.?judder|de.?blur|smooth|mapi.?xc|mapi.?pq|mstar|m7332|scaler|scale|video.?engine|vdec|display.?engine|gflip|utopia|picture.?quality|film.?mode|cadence|motion.?vector|mv_|pq_|xc_'
    $hits = @($allStrings | Where-Object { $_ -match $pattern } | Select-Object -First 250)
    Add-Content -LiteralPath $report -Value ("Printable strings: " + $allStrings.Count)
    Add-Content -LiteralPath $report -Value ("Keyword matches: " + $hits.Count)
    if ($hits.Count -gt 0) {
        Add-Content -LiteralPath $report -Value $hits
    } else {
        Add-Content -LiteralPath $report -Value "[No matching printable strings]"
    }
}

try {
    Set-Content -LiteralPath $report -Encoding UTF8 -Value @(
        "TESLA 55S906BUS - FOCUSED READ-ONLY MEMC AUDIT",
        ("Collected: " + (Get-Date -Format o)),
        "The TV is queried read-only. Selected vendor libraries are copied to this PC for printable-string inspection.",
        "No TV settings, firmware, partitions, or system files are modified."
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

    $props = Run-Adb "01 System properties" @("shell","getprop")
    Section "01A Relevant identity properties"
    $propHits = @($props | Where-Object { ([string]$_) -match '(?i)ro\.(board|hardware|product|mediatek|bootimage|build)\.|mstar|mediatek|m7332|mtk|mt96' })
    if ($propHits.Count -gt 0) { Add-Content -LiteralPath $report -Value ($propHits | ForEach-Object { [string]$_ }) }

    Run-Adb "02 Vendor library inventory" @("shell","ls","-la","/vendor/lib")
    $vendorLibs = Run-Adb "03 Candidate vendor library names" @("shell","ls","-1","/vendor/lib")
    Run-Adb "04 MStar framebuffer device attributes" @("shell","ls","-laR","/sys/devices/platform/Mstar-fb.0")
    Run-Adb "05 MStar fbdev device attributes" @("shell","ls","-laR","/sys/devices/platform/Mstar-fbdev.0")
    Run-Adb "06 Graphics framebuffer attributes" @("shell","ls","-laR","/sys/class/graphics/fb0")
    Run-Adb "07 Secondary framebuffer attributes" @("shell","ls","-laR","/sys/class/graphics/fb1")
    Run-Adb "08 Platform device inventory" @("shell","ls","-la","/sys/devices/platform")
    Run-Adb "09 Vendor init configuration inventory" @("shell","ls","-laR","/vendor/etc/init")
    Run-Adb "10 Vendor module inventory" @("shell","ls","-laR","/vendor/lib/modules")
    Run-Adb "11 System properties for media and display" @("shell","getprop")

    Run-Adb "12 TV settings configuration XML" @("shell","cat","/vendor/etc/tv-settings-configs.xml")
    Run-Adb "13 Vendor feature XML" @("shell","cat","/vendor/etc/feature.xml")
    Run-Adb "14 Vendor default feature XML" @("shell","cat","/vendor/etc/feature_default.xml")
    Run-Adb "15 HWC configuration" @("shell","cat","/vendor/etc/hwcomposer13.ini")
    Run-Adb "16 Utopia configuration" @("shell","cat","/vendor/etc/utopia.conf")
    Run-Adb "17 Vendor media codec declarations" @("shell","cat","/vendor/etc/media_codecs.xml")
    Run-Adb "18 Vendor local init script" @("shell","cat","/vendor/etc/rc.local")

    $known = @(
        "/vendor/lib/hw/hwcomposer.m7332.so",
        "/vendor/lib/hw/gralloc.m7332.so",
        "/vendor/lib/hw/tv_input.m7332.so"
    )
    foreach ($remote in $known) { Pull-And-Inspect $remote }

    $candidateNames = @($vendorLibs | ForEach-Object { ([string]$_).Trim() } | Where-Object {
        $_ -match '^[A-Za-z0-9_.+-]+\.so$' -and $_ -match '(?i)mstar|mapi|utopia|video|vdec|display|pq|scaler|xc|miu|gflip|memc'
    } | Select-Object -Unique -First 20)
    foreach ($name in $candidateNames) {
        Pull-And-Inspect ("/vendor/lib/" + $name)
    }

    Add-Content -LiteralPath $report -Value ""
    Add-Content -LiteralPath $report -Value "END OF FOCUSED REPORT"
    Add-Content -LiteralPath $report -Value "Read-only focused audit completed."
    Write-Host ("[MEMC] Focused audit complete: " + $report) -ForegroundColor Green
    Write-Host ("[MEMC] Pulled library copies: " + $pullDir)
    Read-Host "Press Enter to exit"
} catch {
    Add-Content -LiteralPath $report -Value ("[AUDIT ERROR] " + $_.Exception.Message)
    Write-Host ("[MEMC] ERROR: " + $_.Exception.Message) -ForegroundColor Red
    Write-Host ("Report: " + $report)
    Read-Host "Press Enter to exit"
    exit 1
}
