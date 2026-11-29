[CmdletBinding()]
param(
    [string]$Serial = "",
    [switch]$EnableNativeGetter
)

# TESLA 55S906BUS / SW4H / M7332
# Read-only MJC/FRC audit, with an optional TVNative getter probe.
# No Settings writes, setprop, HIDL setters, Utopia setters, ioctl,
# sysfs/NVRAM writes, root, firmware flashing, or app installation.
#
# EnableNativeGetter builds a tiny temporary Java probe on the PC, pushes it
# to /data/local/tmp, and invokes ONLY getConfigValue_native/getMinMax... .
# The temporary JAR is removed after the query. No setter is reflected or called.

$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"

function Add-Report([string]$Text) {
    $script:Report.Add($Text)
}

function Add-Section([string]$Name) {
    Add-Report ""
    Add-Report ("=" * 76)
    Add-Report $Name
    Add-Report ("=" * 76)
}

function Read-TV([string]$Name, [string]$Command) {
    Add-Section $Name
    Add-Report ("READ ONLY: adb shell " + $Command)
    Write-Host ("[READ] " + $Name) -ForegroundColor Cyan
    $lines = @(& $script:Adb -s $script:Serial shell $Command 2>&1)
    $code = $LASTEXITCODE
    if ($lines.Count -eq 0) { Add-Report "[NO OUTPUT]" }
    foreach ($line in $lines) { Add-Report ([string]$line) }
    if ($code -ne 0) { Add-Report ("[EXIT CODE: " + $code + "]") }
}

function Get-PrintableStrings([string]$Path) {
    $found = New-Object 'System.Collections.Generic.List[string]'
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    $bytes = [IO.File]::ReadAllBytes($Path)

    foreach ($encoding in @([Text.Encoding]::ASCII, [Text.Encoding]::Unicode)) {
        $text = $encoding.GetString($bytes)
        foreach ($match in [regex]::Matches($text, '[\x20-\x7E]{5,}')) {
            if ($seen.Add($match.Value)) { $found.Add($match.Value) }
        }
        Remove-Variable text -ErrorAction SilentlyContinue
    }
    return ,$found.ToArray()
}

function Pull-And-Scan([string]$RemotePath) {
    if ($script:Pulled.Contains($RemotePath)) { return }
    [void]$script:Pulled.Add($RemotePath)

    $script:PullIndex++
    $leaf = [IO.Path]::GetFileName($RemotePath)
    $safeLeaf = [regex]::Replace($leaf, '[^A-Za-z0-9_.@+-]', '_')
    $localPath = Join-Path $script:BinaryDir ("{0:D3}_{1}" -f $script:PullIndex, $safeLeaf)

    Add-Section ("PULL + LOCAL SCAN: " + $RemotePath)
    Write-Host ("[PULL] " + $RemotePath) -ForegroundColor Cyan
    $pull = @(& $script:Adb -s $script:Serial pull $RemotePath $localPath 2>&1)
    $exitCode = $LASTEXITCODE
    foreach ($line in $pull) { Add-Report ([string]$line) }

    if ($exitCode -ne 0 -or -not (Test-Path -LiteralPath $localPath)) {
        Add-Report ("[PULL FAILED; EXIT CODE " + $exitCode + "]")
        return
    }

    $item = Get-Item -LiteralPath $localPath
    if ($item.Length -le 0) {
        Add-Report "[EMPTY LOCAL FILE]"
        return
    }

    $hash = (Get-FileHash -LiteralPath $localPath -Algorithm SHA256).Hash
    Add-Report ("Local bytes: " + $item.Length)
    Add-Report ("SHA256: " + $hash)

    try {
        $strings = @(Get-PrintableStrings $localPath)
        Add-Report ("Unique printable strings: " + $strings.Count)
        $pattern = '(?i)memc|mjc|motion|interpolat|judder|de.?blur|de.?judder|frc|ursa|tcon|picture.?mode|tvnative|tvsettings|mtktvfapi|mktvfapi|mtktvfactory|MtkTvFApiDispExtFrcDeviceInfo|g_video__vid_mjc_effect|tv_picture_advance_video_mjc_effect|MApi_XC_.*FRC|MDrv_.*MEMC|HSE|MemcLevel|MemcConfg|getConfigValue_native|getMinMaxConfigValue_native'
        $hits = @($strings | Where-Object { $_ -match $pattern } | Select-Object -First 1500)
        Add-Report ("Relevant string matches: " + $hits.Count)
        if ($hits.Count -gt 0) {
            $matchFile = $localPath + ".matches.txt"
            $hits | Out-File -LiteralPath $matchFile -Encoding UTF8
            foreach ($hit in $hits) { Add-Report ([string]$hit) }
        } else {
            Add-Report "[NO RELEVANT PRINTABLE STRINGS]"
        }
    } catch {
        Add-Report ("[LOCAL SCAN ERROR] " + $_.Exception.Message)
    }
}

function Invoke-NativeGetterProbe([string[]]$DexPaths) {
    Add-Section "OPTIONAL TVNative READ-ONLY GETTER"
    if (-not $script:EnableNativeGetter) {
        Add-Report "SKIPPED: pass -EnableNativeGetter to invoke the documented read-only getter probe."
        return
    }

    $javac = Get-Command javac.exe -ErrorAction SilentlyContinue
    if (-not $javac) { $javac = Get-Command javac -ErrorAction SilentlyContinue }
    $jarTool = Get-Command jar.exe -ErrorAction SilentlyContinue
    if (-not $jarTool) { $jarTool = Get-Command jar -ErrorAction SilentlyContinue }
    if (-not $javac -or -not $jarTool) {
        Add-Report "SKIPPED: JDK javac/jar not found on this PC. No TV file was pushed."
        return
    }
    if ($DexPaths.Count -eq 0) {
        Add-Report "SKIPPED: no candidate framework JAR/APK paths found on the TV."
        return
    }

    $source = @'
import java.lang.reflect.Constructor;
import java.lang.reflect.Field;
import java.lang.reflect.Method;

public final class TeslaMJCReadOnlyProbe {
    private static void line(String s) {
        System.out.println(s);
    }

    private static boolean interesting(String name) {
        String n = name.toLowerCase();
        return n.contains("frc") || n.contains("mjc") || n.contains("memc")
                || n.contains("motion") || n.contains("picture") || n.contains("pq")
                || n.contains("tcon") || n.contains("freerun")
                || n.contains("getconfig") || n.contains("setconfig");
    }

    private static void inspectClass(ClassLoader loader, String name) {
        try {
            Class<?> type = loader.loadClass(name);
            line("CLASS_FOUND " + type.getName());
            for (Method method : type.getDeclaredMethods()) {
                if (interesting(method.getName())) {
                    StringBuilder sig = new StringBuilder();
                    sig.append("METHOD ").append(method.getName()).append(" -> ")
                       .append(method.getReturnType().getName()).append("(");
                    Class<?>[] params = method.getParameterTypes();
                    for (int i = 0; i < params.length; i++) {
                        if (i > 0) sig.append(", ");
                        sig.append(params[i].getName());
                    }
                    sig.append(")");
                    line(sig.toString());
                }
            }
            for (Class<?> nested : type.getDeclaredClasses()) {
                if (interesting(nested.getSimpleName())) {
                    line("NESTED_CLASS " + nested.getName());
                    for (Field field : nested.getDeclaredFields()) {
                        line("FIELD " + field.getName() + " : " + field.getType().getName());
                    }
                }
            }
        } catch (Throwable t) {
            line("CLASS_NOT_FOUND " + name + " : " + t.toString());
        }
    }

    public static void main(String[] args) {
        line("TESLA_MJC_NATIVE_GETTER_PROBE_BEGIN");
        if (args.length < 2) {
            line("ERROR: expected <dex-path-list> <native-library-path>");
            return;
        }

        try {
            Class<?> pcl = Class.forName("dalvik.system.PathClassLoader");
            Constructor<?> ctor = pcl.getConstructor(
                    String.class, String.class, ClassLoader.class);
            Object loaderObject = ctor.newInstance(
                    args[0], args[1], ClassLoader.getSystemClassLoader());
            ClassLoader loader = (ClassLoader) loaderObject;

            // Metadata inspection only: no getInstance(), HIDL transactions,
            // setters, or display/PQ mutations are performed here.
            inspectClass(loader, "com.mediatek.twoworlds.factory.MtkTvFApiDisplay");
            inspectClass(loader, "com.mediatek.twoworlds.factory.common.MtkTvFApiDisplayTypes");
            inspectClass(loader, "com.mediatek.twoworlds.tv.TVNative");

            Class<?> tvNative = loader.loadClass("com.mediatek.twoworlds.tv.TVNative");
            Method getter = tvNative.getDeclaredMethod(
                    "getConfigValue_native", int.class, String.class);
            Method minMax = tvNative.getDeclaredMethod(
                    "getMinMaxConfigValue_native", int.class, String.class);

            getter.setAccessible(true);
            minMax.setAccessible(true);

            line("TVNative class found. Calling getters only.");
            String[] keys = {
                "g_video__vid_mjc_effect",
                "g_video__vid_dejudder",
                "g_video__picture_mode"
            };

            for (String key : keys) {
                try {
                    Object value = getter.invoke(null, -1, key);
                    String min = "N/A";
                    String max = "N/A";
                    if ("g_video__vid_mjc_effect".equals(key)
                            || "g_video__vid_dejudder".equals(key)) {
                        try { min = String.valueOf(minMax.invoke(null, 0, key)); }
                        catch (Throwable t) { min = "ERROR:" + t.getClass().getSimpleName(); }
                        try { max = String.valueOf(minMax.invoke(null, 1, key)); }
                        catch (Throwable t) { max = "ERROR:" + t.getClass().getSimpleName(); }
                    }
                    line("GET " + key + " = " + value + " ; min=" + min + " ; max=" + max);
                } catch (Throwable t) {
                    line("GET ERROR " + key + " : " + t.toString());
                }
            }
        } catch (Throwable t) {
            line("NATIVE_GETTER_UNAVAILABLE: " + t.toString());
        }
        line("TESLA_MJC_NATIVE_GETTER_PROBE_END");
    }
}
'@
    $srcDir = Join-Path $script:OutputDirectory "native_probe_src"
    $classesDir = Join-Path $script:OutputDirectory "native_probe_classes"
    New-Item -ItemType Directory -Path $srcDir -Force | Out-Null
    New-Item -ItemType Directory -Path $classesDir -Force | Out-Null
    $srcPath = Join-Path $srcDir "TeslaMJCReadOnlyProbe.java"
    $jarPath = Join-Path $script:OutputDirectory "TeslaMJCReadOnlyProbe.jar"
    [IO.File]::WriteAllText($srcPath, $source, [Text.Encoding]::UTF8)

    & $javac.Source -source 8 -target 8 -d $classesDir $srcPath 2>&1 |
        ForEach-Object { Add-Report ([string]$_) }
    if ($LASTEXITCODE -ne 0) {
        Add-Report "[SKIPPED: local Java probe compilation failed. No TV file was pushed.]"
        return
    }

    & $jarTool.Source cfe $jarPath TeslaMJCReadOnlyProbe -C $classesDir . 2>&1 |
        ForEach-Object { Add-Report ([string]$_) }
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $jarPath)) {
        Add-Report "[SKIPPED: local JAR packaging failed. No TV file was pushed.]"
        return
    }

    $remoteJar = "/data/local/tmp/tesla_mjc_readonly_probe.jar"
    $push = @(& $script:Adb -s $script:Serial push $jarPath $remoteJar 2>&1)
    $pushCode = $LASTEXITCODE
    foreach ($line in $push) { Add-Report ([string]$line) }
    if ($pushCode -ne 0) {
        Add-Report "[NATIVE GETTER SKIPPED: temporary JAR push failed.]"
        return
    }

    $dexPath = ($DexPaths | Select-Object -Unique) -join ":"
    $libPath = "/vendor/lib:/vendor/lib/hw:/system/lib:/system/lib/hw:/system_ext/lib:/system_ext/lib/hw:/product/lib"
    $remoteCommand = "CLASSPATH=$remoteJar app_process /system/bin TeslaMJCReadOnlyProbe '$dexPath' '$libPath'"

    Add-Report "The temporary helper invokes only getConfigValue_native/getMinMaxConfigValue_native."
    Add-Report "No setConfigValue_native or HIDL/Utopia setter is present in the helper."
    $result = @(& $script:Adb -s $script:Serial shell $remoteCommand 2>&1)
    $runCode = $LASTEXITCODE
    foreach ($line in $result) { Add-Report ([string]$line) }
    if ($runCode -ne 0) { Add-Report ("[APP_PROCESS EXIT CODE " + $runCode + "]") }

    & $script:Adb -s $script:Serial shell "rm -f $remoteJar" 2>&1 |
        ForEach-Object { Add-Report ([string]$_) }
    Add-Report "Temporary probe JAR cleanup requested."
}

try {
    $script:OutputDirectory = Join-Path $PSScriptRoot ("TESLA_MJC_NATIVE_AUDIT_" + (Get-Date -Format "yyyyMMdd_HHmmss"))
    New-Item -ItemType Directory -Path $script:OutputDirectory -Force | Out-Null
    $script:BinaryDir = Join-Path $script:OutputDirectory "pulled_vendor_files"
    New-Item -ItemType Directory -Path $script:BinaryDir -Force | Out-Null
    $script:Report = New-Object 'System.Collections.Generic.List[string]'
    $script:Pulled = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::Ordinal)
    $script:PullIndex = 0
    $script:EnableNativeGetter = [bool]$EnableNativeGetter

    $adbCommand = Get-Command adb.exe -ErrorAction SilentlyContinue
    if (-not $adbCommand) { $adbCommand = Get-Command adb -ErrorAction SilentlyContinue }
    if (-not $adbCommand) { throw "adb.exe не найден. Установи Android Platform-Tools и добавь adb в PATH." }
    $script:Adb = $adbCommand.Source
    & $script:Adb start-server | Out-Null

    $deviceLines = @(& $script:Adb devices 2>&1)
    $authorized = @()
    foreach ($line in $deviceLines) {
        if ([string]$line -match '^\s*(\S+)\s+device$') { $authorized += $Matches[1] }
    }

    if ([string]::IsNullOrWhiteSpace($Serial)) {
        if ($authorized.Count -ne 1) {
            throw ("Нужно ровно одно авторизованное ADB-устройство или параметр -Serial. Найдено: " + $authorized.Count)
        }
        $Serial = $authorized[0]
    }
    if ($authorized -notcontains $Serial) { throw ("Устройство не подключено/не авторизовано: " + $Serial) }
    $script:Serial = $Serial

    $fingerprint = (& $script:Adb -s $Serial shell getprop ro.build.fingerprint 2>&1 | Out-String).Trim()
    $device = (& $script:Adb -s $Serial shell getprop ro.product.device 2>&1 | Out-String).Trim()
    $model = (& $script:Adb -s $Serial shell getprop ro.product.model 2>&1 | Out-String).Trim()
    if (($device -ne "SW4H") -and ($fingerprint -notmatch "Tesla/SW4H_Tesla|SW4H_Tesla") -and ($model -notmatch "S906")) {
        throw "Устройство не опознано как TESLA S906/SW4H. Сбор остановлен."
    }

    Add-Report "TESLA 55S906BUS / M7332 - TARGETED MJC NATIVE BACKEND AUDIT"
    Add-Report ("Collected: " + (Get-Date -Format o))
    Add-Report "ADB serial: <REDACTED>"
    Add-Report ("Device: " + $device)
    Add-Report ("Model: " + $model)
    Add-Report ("Fingerprint: " + $fingerprint)
    Add-Report "TV-side settings/properties/firmware are queried read-only."

    Read-TV "01. MJC SETTINGS DATABASE VALUES" "settings get system tv_picture_advance_video_mjc_effect; settings get global tv_picture_advance_video_mjc_effect; settings get secure tv_picture_advance_video_mjc_effect; settings get system tv_picture_video_mjc_demo_partition; settings get global tv_picture_video_mjc_demo_partition; settings get secure tv_picture_video_mjc_demo_partition"
    Read-TV "02. ALL MJC/MOTION/PQ SETTINGS KEYS" "settings list system | grep -Ei 'mjc|memc|motion|judder|picture|pq'; settings list global | grep -Ei 'mjc|memc|motion|judder|picture|pq'; settings list secure | grep -Ei 'mjc|memc|motion|judder|picture|pq'"
    Read-TV "03. MJC/MOTION/FRC PROPERTIES" "getprop | grep -Ei 'mjc|memc|motion|judder|frc|picture|pq'; getprop vendor.mtk.mjc; getprop persist.vendor.mtk.mjc; getprop ro.vendor.mtk.mjc"
    Read-TV "04. OEM TV PACKAGES AND APK PATHS" "pm list packages -f | grep -Ei 'tv|mediatek|mstar|oceanus|factory|livetv|settings|epop'"
    Read-TV "05. TARGETED OEM PACKAGE PATHS" "for p in com.smartdevice.factory com.smartdevice.livetv com.mediatek.tvinput com.mediatek.tvinputservice.arbitratorservice com.mediatek.tv.agent com.android.tv.settings com.mstar.android.tv.disclaimercustomization com.tianci.localmedia com.smartdevice.epopplayer; do echo ==== $p; pm path $p 2>/dev/null; done"
    Read-TV "06. REGISTERED DISPLAY/FACTORY HIDL SERVICES" "lshal list 2>/dev/null | grep -Ei 'IMtkTvFApiDisplay|IMtkTvFApiDisplayTest|mtktvfactory|IMtkTvApi|mmdisp|MJC|MEMC|FRC'; service list 2>/dev/null | grep -Ei 'tv|display|factory|mstar|mediatek'"
    Read-TV "07. RUNNING OEM TV SERVICES" "ps -A | grep -Ei 'mtktv|factory|mmdisp|mtal|mtkrm|dtv_svc|livetv|tv.settings'"
    Read-TV "08. FACTORY FRC IMPLEMENTATION LIBRARY FILES" "ls -l /vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0-imp.so /vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0.so /vendor/lib/vendor.mediatek.tv.mtktvapi@1.0.so /vendor/lib/vendor.mediatek.tv.mtktvapi@1.0-cwrapper.so /vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0-impl.so /vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0.so /vendor/lib/libmmdisp.so /vendor/lib/mstar.hardware.mmdisp@1.0-impl.so /vendor/lib/libutopia.so 2>&1"
    Read-TV "09. TV FRAMEWORK JAR/APK CANDIDATES" "find /system/framework /system_ext/framework /vendor/framework /system/priv-app /system_ext/priv-app /system/product/app /product/priv-app /vendor/app -type f 2>/dev/null | grep -Ei 'tv|mediatek|mstar|oceanus|factory|settings|middleware|mtk' | grep -Ei '\.(jar|apk) | head -80"
    Read-TV "10. MJC CONFIGURATION CONTEXT" "grep -n -B 8 -A 12 -i 'tv_picture_advanced_video_MJC' /vendor/etc/tv-settings-configs.xml; grep -inE 'MODULE_(XC|PQ|MVOP|VDEC_EX)' /vendor/etc/utopia.conf"
    Read-TV "11. FACTORY HIDL DECLARATION CONTEXT" "grep -RinE -B 3 -A 5 'mtktvfactory|IMtkTvFApiDisplay|IMtkTvFApiDisplayTest' /vendor/etc/vintf 2>/dev/null"

    $packageLines = @(& $script:Adb -s $Serial shell "pm list packages -f" 2>&1)
    $packageCandidates = @()
    foreach ($line in $packageLines) {
        $s = [string]$line
        if ($s -match '^package:(.+\.apk)=([A-Za-z0-9._]+)$') {
            if ($Matches[2] -match '(?i)smartdevice\.factory|smartdevice\.livetv|mediatek\.tvinput|mediatek\.tv\.agent|android\.tv\.settings|mstar\.android\.tv|tianci\.localmedia|epopplayer') {
                $packageCandidates += $Matches[1]
            }
        }
    }

    $findLines = @(& $script:Adb -s $Serial shell "find /system/framework /system_ext/framework /vendor/framework /system/priv-app /system_ext/priv-app /system/product/app /product/priv-app /vendor/app -type f 2>/dev/null | grep -Ei 'tv|mediatek|mstar|oceanus|factory|settings|middleware|mtk' | grep -Ei '\\.(jar|apk)$' | head -80" 2>&1)
    $frameworkCandidates = @($findLines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ -match '^/' -and $_ -match '\.(jar|apk)$' })

    $knownLibraries = @(
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0-imp.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0-cwrapper.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0-impl.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0-impl.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0.so",
        "/vendor/lib/libmmdisp.so",
        "/vendor/lib/libutopia.so",
        "/vendor/lib/libOMX.MStar.so"
    )

    foreach ($path in $knownLibraries) { Pull-And-Scan $path }
    foreach ($path in ($packageCandidates | Select-Object -Unique)) { Pull-And-Scan $path }
    foreach ($path in ($frameworkCandidates | Select-Object -Unique -First 40)) { Pull-And-Scan $path }

    Invoke-NativeGetterProbe -DexPaths ($frameworkCandidates | Select-Object -Unique -First 40)

    Add-Section "INTERPRETATION / SAFETY"
    Add-Report "The native helper, when explicitly enabled, reflects only getConfigValue_native and getMinMaxConfigValue_native."
    Add-Report "No setConfigValue_native, HIDL setter, Utopia command, ioctl, sysfs write, NVRAM write, or Factory Menu change is used."
    Add-Report "The FRC HIDL methods get_frc_device_info/get_frc_connect_status are inventoried but not invoked."
    Add-Report "A readable MJC key or native value is not proof that intermediate frames are being generated."
    Add-Report "The service implementation library (*mtktvfactory*-imp.so) is pulled separately from the HIDL interface proxy."
    Add-Report "Binary pull/scan failures are recorded individually; they are not interpreted as absence of a feature."

    $reportPath = Join-Path $script:OutputDirectory "TESLA_MJC_NATIVE_BACKEND_AUDIT.txt"
    $script:Report | Out-File -LiteralPath $reportPath -Encoding UTF8
    $zipPath = $script:OutputDirectory + ".zip"
    Compress-Archive -Path (Join-Path $script:OutputDirectory "*") -DestinationPath $zipPath -Force

    Write-Host ""
    Write-Host "AUDIT COMPLETE" -ForegroundColor Green
    Write-Host ("Report: " + $reportPath)
    Write-Host ("ZIP: " + $zipPath)
    Write-Host "No picture settings or firmware were changed."
} catch {
    Write-Host ("AUDIT ERROR: " + $_.Exception.Message) -ForegroundColor Red
    if ($script:OutputDirectory -and (Test-Path -LiteralPath $script:OutputDirectory)) {
        Add-Report ("FATAL: " + $_.Exception.Message)
        $script:Report | Out-File (Join-Path $script:OutputDirectory "ERROR.txt") -Encoding UTF8
    }
    exit 1
}
 | head -80"
    Read-TV "10. MJC CONFIGURATION CONTEXT" "grep -n -B 8 -A 12 -i 'tv_picture_advanced_video_MJC' /vendor/etc/tv-settings-configs.xml; grep -inE 'MODULE_(XC|PQ|MVOP|VDEC_EX)' /vendor/etc/utopia.conf"
    Read-TV "11. FACTORY HIDL DECLARATION CONTEXT" "grep -RinE -B 3 -A 5 'mtktvfactory|IMtkTvFApiDisplay|IMtkTvFApiDisplayTest' /vendor/etc/vintf 2>/dev/null"

    $packageLines = @(& $script:Adb -s $Serial shell "pm list packages -f" 2>&1)
    $packageCandidates = @()
    foreach ($line in $packageLines) {
        $s = [string]$line
        if ($s -match '^package:(.+\.apk)=([A-Za-z0-9._]+)$') {
            if ($Matches[2] -match '(?i)smartdevice\.factory|smartdevice\.livetv|mediatek\.tvinput|mediatek\.tv\.agent|android\.tv\.settings|mstar\.android\.tv|tianci\.localmedia|epopplayer') {
                $packageCandidates += $Matches[1]
            }
        }
    }

    $findLines = @(& $script:Adb -s $Serial shell "find /system/framework /system_ext/framework /vendor/framework /system/priv-app /system_ext/priv-app /system/product/app /product/priv-app /vendor/app -type f 2>/dev/null | grep -Ei 'tv|mediatek|mstar|oceanus|factory|settings|middleware|mtk' | grep -Ei '\.(jar|apk) | head -80" 2>&1)
    $frameworkCandidates = @($findLines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ -match '^/' -and $_ -match '\.(jar|apk)$' })

    $knownLibraries = @(
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0-imp.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0-cwrapper.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0-impl.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0-impl.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0.so",
        "/vendor/lib/libmmdisp.so",
        "/vendor/lib/libutopia.so",
        "/vendor/lib/libOMX.MStar.so"
    )

    foreach ($path in $knownLibraries) { Pull-And-Scan $path }
    foreach ($path in ($packageCandidates | Select-Object -Unique)) { Pull-And-Scan $path }
    foreach ($path in ($frameworkCandidates | Select-Object -Unique -First 40)) { Pull-And-Scan $path }

    Invoke-NativeGetterProbe -DexPaths ($frameworkCandidates | Select-Object -Unique -First 40)

    Add-Section "INTERPRETATION / SAFETY"
    Add-Report "The native helper, when explicitly enabled, reflects only getConfigValue_native and getMinMaxConfigValue_native."
    Add-Report "No setConfigValue_native, HIDL setter, Utopia command, ioctl, sysfs write, NVRAM write, or Factory Menu change is used."
    Add-Report "The FRC HIDL methods get_frc_device_info/get_frc_connect_status are inventoried but not invoked."
    Add-Report "A readable MJC key or native value is not proof that intermediate frames are being generated."
    Add-Report "The service implementation library (*mtktvfactory*-imp.so) is pulled separately from the HIDL interface proxy."
    Add-Report "Binary pull/scan failures are recorded individually; they are not interpreted as absence of a feature."

    $reportPath = Join-Path $script:OutputDirectory "TESLA_MJC_NATIVE_BACKEND_AUDIT.txt"
    $script:Report | Out-File -LiteralPath $reportPath -Encoding UTF8
    $zipPath = $script:OutputDirectory + ".zip"
    Compress-Archive -Path (Join-Path $script:OutputDirectory "*") -DestinationPath $zipPath -Force

    Write-Host ""
    Write-Host "AUDIT COMPLETE" -ForegroundColor Green
    Write-Host ("Report: " + $reportPath)
    Write-Host ("ZIP: " + $zipPath)
    Write-Host "No picture settings or firmware were changed."
} catch {
    Write-Host ("AUDIT ERROR: " + $_.Exception.Message) -ForegroundColor Red
    if ($script:OutputDirectory -and (Test-Path -LiteralPath $script:OutputDirectory)) {
        Add-Report ("FATAL: " + $_.Exception.Message)
        $script:Report | Out-File (Join-Path $script:OutputDirectory "ERROR.txt") -Encoding UTF8
    }
    exit 1
}
 | head -80" 2>&1)
    $frameworkCandidates = @($findLines | ForEach-Object { ([string]$_).Trim() } | Where-Object { $_ -match '^/' -and $_ -match '\.(jar|apk)$' })

    $knownLibraries = @(
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0-imp.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapi@1.0-cwrapper.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0-impl.so",
        "/vendor/lib/vendor.mediatek.tv.mtktvapicustom@1.0.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0-impl.so",
        "/vendor/lib/mstar.hardware.mmdisp@1.0.so",
        "/vendor/lib/libmmdisp.so",
        "/vendor/lib/libutopia.so",
        "/vendor/lib/libOMX.MStar.so"
    )

    foreach ($path in $knownLibraries) { Pull-And-Scan $path }
    foreach ($path in ($packageCandidates | Select-Object -Unique)) { Pull-And-Scan $path }
    foreach ($path in ($frameworkCandidates | Select-Object -Unique -First 40)) { Pull-And-Scan $path }

    Invoke-NativeGetterProbe -DexPaths ($frameworkCandidates | Select-Object -Unique -First 40)

    Add-Section "INTERPRETATION / SAFETY"
    Add-Report "The native helper, when explicitly enabled, reflects only getConfigValue_native and getMinMaxConfigValue_native."
    Add-Report "No setConfigValue_native, HIDL setter, Utopia command, ioctl, sysfs write, NVRAM write, or Factory Menu change is used."
    Add-Report "The FRC HIDL methods get_frc_device_info/get_frc_connect_status are inventoried but not invoked."
    Add-Report "A readable MJC key or native value is not proof that intermediate frames are being generated."
    Add-Report "The service implementation library (*mtktvfactory*-imp.so) is pulled separately from the HIDL interface proxy."
    Add-Report "Binary pull/scan failures are recorded individually; they are not interpreted as absence of a feature."

    $reportPath = Join-Path $script:OutputDirectory "TESLA_MJC_NATIVE_BACKEND_AUDIT.txt"
    $script:Report | Out-File -LiteralPath $reportPath -Encoding UTF8
    $zipPath = $script:OutputDirectory + ".zip"
    Compress-Archive -Path (Join-Path $script:OutputDirectory "*") -DestinationPath $zipPath -Force

    Write-Host ""
    Write-Host "AUDIT COMPLETE" -ForegroundColor Green
    Write-Host ("Report: " + $reportPath)
    Write-Host ("ZIP: " + $zipPath)
    Write-Host "No picture settings or firmware were changed."
} catch {
    Write-Host ("AUDIT ERROR: " + $_.Exception.Message) -ForegroundColor Red
    if ($script:OutputDirectory -and (Test-Path -LiteralPath $script:OutputDirectory)) {
        Add-Report ("FATAL: " + $_.Exception.Message)
        $script:Report | Out-File (Join-Path $script:OutputDirectory "ERROR.txt") -Encoding UTF8
    }
    exit 1
}
