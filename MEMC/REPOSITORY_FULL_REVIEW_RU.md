# Полный технический обзор репозитория TESLA-55BUS906 и текущего состояния MEMC

Дата полного просмотра дерева: 2026-11-29. Основная ветка: `main`.

## 1. Что находится в репозитории

Просмотрено полное дерево Git (включая вложенные каталоги). Материалы сгруппированы так:

- исходная идентификация телевизора, AIDA64 TXT/DOCX и сервисные фотографии;
- основной бинарный файл `001_libutopia.so` (17 954 028 байт);
- дампы строк/символов MediaTek TV API/Factory, MStar MMDISP и OEM TV APK;
- папка `MEMC/` с журналом аудита, профилем, спецификациями, OEM-исследованием и несколькими read-only ADB сборщиками;
- экспериментальный Kotlin/GLES-плеер в `app/src/main/java/tv/memc/player/`.

В корне репозитория есть только два исходника экспериментального приложения. На текущем дереве отсутствуют `settings.gradle`, `build.gradle`, Gradle wrapper, `AndroidManifest.xml`, ресурсы и декларации зависимостей. Поэтому эти два Kotlin-файла — исходные фрагменты прототипа, а не готовый воспроизводимый Android-проект с возможностью собрать APK из репозитория.

## 2. Зафиксированная конфигурация TESLA S906

По профилю и фактическим read-only отчётам:

- модель: TESLA 55S906BUS / Tesla S906;
- Android 10, API 29; fingerprint `Tesla/SW4H_Tesla/SW4H:10/QTG3.200617.002/20220523:user/release-keys`;
- прошивка `A.10.0.0_9602_H_EU_0.0.1`;
- платформа MStar M7332 / MediaTek MT9602, Core/Board 9K53G / 55G7A;
- панельный номер в Factory Menu: `7694-55G7A0-TB01_V003_20200813`; PQ version с префиксом `SKY_`;
- AIDA64 описывает 4 × Cortex-A53, Mali-G52, 2 ГБ RAM, OpenGL ES 3.2 / Vulkan 1.1;
- Android logical display: 1920×1080 при 60 Гц; MStar HAL показывает панельный timing 3840×2160 и масштабирование Android display 1080p → 4K. Это не означает, что панель работает на 120 Гц.

Конкретная open-cell/T-CON ревизия модуля 7694-55G7A0-TB01 пока не подтверждена документом/BOM. Нельзя автоматически считать установленной BOE HV550QUB-F70 или LG LC550EQC-SMA4 по аналогам Skyworth.

## 3. Подтверждённая программная цепочка MJC

На самом TESLA зафиксировано:

- `tv_picture_advanced_video_MJC` в `/vendor/etc/tv-settings-configs.xml`, секция advanced video;
- Android Settings key `tv_picture_advance_video_mjc_effect=0`;
- соседний `tv_picture_video_mjc_demo_partition=0`;
- Utopia-конфигурация `MODULE_XC=1`, `MODULE_PQ=1`, `MODULE_MVOP=1`, `MODULE_VDEC_EX=1`;
- загружены `kdrv_xc`, `kdrv_alg`, `mdrv_ldm`, `utpa2k`, `mik`, `mstar_fbdev_mi`, `dtv_driver`;
- активны MediaTek TV API/Factory и MStar MMDISP службы.

В независимой реализации другого MediaTek TV проекта найдено сопоставление:

- Android setting: `tv_picture_advance_video_mjc_effect`;
- native config key: `g_video__vid_mjc_effect`;
- getter: `TVNative.getConfigValue_native(-1, key)`;
- диапазон: `TVNative.getMinMaxConfigValue_native(0/1, key)`.

Это хорошо подтверждает смысл MJC key в семействе MediaTek TV middleware, но внешний проект использует другой телевизор/прошивку (Xiaomi, другая SoC/интеграция). Нельзя переносить оттуда значения уровней, picture-mode enums, game keys или write sequence на Tesla. На Tesla пока не доказано, что тот же `TVNative` class и тот же JNI backend доступны.

## 4. Найденный MediaTek FRC query API

В строковом/символьном списке `vendor.mediatek.tv.mtktvfactory@1.0.so` найдены методы интерфейса `IMtkTvFApiDisplay`:

- `a_hidl_a_mtktvfapi_disp_get_frc_device_info`;
- `a_hidl_a_mtktvfapi_disp_get_frc_connect_status`.

Для первого метода виден тип результата `MtkTvFApiDispExtFrcDeviceInfo`. Название `ExtFrc` указывает на возможность запроса сведений о внешнем FRC устройстве, но это пока только вывод по именованию. Само наличие generated HIDL proxy/stub symbols доказывает контракт интерфейса, а не присутствие FRC-чипа в данном экземпляре.

На телевизоре зарегистрирован `IMtkTvFApiDisplay/default`, работает процесс `vendor.mediatek.tv.mtktvfactory@1.0-service`. Существенный пробел предыдущего аудита: отдельно не исследован бинарник фактической реализации сервиса `/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0-imp.so`. До этого момента нельзя считать, что код query методов полностью изучен. Новый сборщик включает именно эту библиотеку отдельно от proxy `...@1.0.so`.

Никакие методы `set_picture_param`, `set_picture_param_struct`, `set_pq_value`, `set_output_timing` и `set_freerun_control` не вызываются. Эти методы меняют параметры display/PQ/timing, а не являются доказанным MEMC enable.

## 5. Что показал MStar FRC/R2 путь

В `libutopia.so` ранее найдены символы `MApi_XC_SendCmdToFRC`, `MApi_XC_GetMsgFromFRC`, `MApi_XC_PreInit_FRC`, `MDrv_SYS_GetMemcConfg`, `HAL_SYS_GetMemcConfg`, `HAL_SYS_GetMemcLevel` и HSE функции. Это доказывает наличие соответствующего API/кода в библиотеке, но не гарантирует активный motion engine на этой аппаратной конфигурации.

Отдельно проверенный открытый M7332 BSP содержит `MHal_FRC_R2_Enable/Disable` только как заглушки с сообщением `Chip not support.` Поэтому именно попытка включать MEMC через FRC-R2 путь M7332 не является рабочим планом. Это не исключает другой XC/PQ/MJC pipeline.

`MHal_SC_IsHSESupported` и HSE функции не эквивалентны MEMC: HSE — отдельный processing path. `MEMC LD LED run OFF` также не установлен как переключатель motion interpolation и не должен смешиваться с Android MJC setting.

## 6. Ревизия экспериментального приложения из двух Kotlin-файлов

### Что фактически делает код

`MainActivity.kt` создаёт собственный ExoPlayer и выводит декодированное видео на Surface, созданную через `SurfaceTexture` внутри `MemcGlSurfaceView`. Кнопки и ползунок управляют уровнем собственного GLSL-процессора приложения.

`MemcGlSurfaceView.kt` использует OpenGL ES 3.0/3.2, две текстуры предыдущего/текущего кадра, отдельную текстуру движения и три shader programs. Алгоритм `MOTION_SHADER` делает простое блочное сопоставление: блок 16×16, четыре luma sample точки, поиск смещения в окрестности ±4 пикселя. `OUTPUT_SHADER` смешивает простую временную интерполяцию с warp двух кадров на основе одного motion vector на блок.

Это экспериментальная GPU-интерполяция для кадров, которые декодирует именно этот ExoPlayer. Она не включает OEM MJC/ME/MC движок, не проходит автоматически через TV video pipeline, не перехватывает другие приложения и не получает физический HDMI-видеосигнал Xbox.

### Почему её нельзя считать полноценной низкоресурсной MEMC

- При 4K две RGBA8 frame textures занимают около 66 МБ без учёта decoder buffers, SurfaceTexture и буферов GPU.
- Для одного motion pass на 4K имеется 240×135 = 32 400 блоков; на блок выполняются 81 candidate position × 4 luma samples. Это около 10,5 млн texture samples на обновление motion map.
- Выходной shader читает предыдущий/текущий кадр несколько раз на каждый выходной пиксель. При 4K60 нагрузка на GPU и память быстро становится существенной; реальная скорость на Mali-G52 не измерена.
- Вектор один на блок 16×16; нет sub-pixel refinement, bidirectional occlusion handling, scene-cut detection, confidence-aware edge reconstruction или защиты от больших halo/ghosting артефактов. Это упрощённая блоковая оценка, а не качество ТВ-класса MEMC.
- `GLSurfaceView.RENDERMODE_CONTINUOUSLY` постоянно перерисовывает кадр. Пауза/буферизация не гарантируют, что рендерер перестанет потреблять GPU.
- `framePending` — булев флаг: если несколько кадров приходят быстрее, чем GL thread успевает обработать SurfaceTexture, обновление может схлопнуться к последнему кадру; пропущенные входные кадры ухудшают motion estimate.
- В коде не видно собранного проекта и dependency declarations; поддержку HLS/DASH нельзя считать готовой только по `setMimeType` без включённых Media3 HLS/DASH модулей.
- AIDA64 подтверждает нужное GLES расширение `GL_OES_EGL_image_external_essl3`, но не доказывает реальную скорость GLSL pipeline.

### Что можно оставить от прототипа

Его можно использовать как отдельный лабораторный проигрыватель/демо для оценки алгоритма на локальном видео и, возможно, при корректном intent-переходе из LAMPA. Он не решает задачу глобальной MEMC для ViMu, встроенного YouTube и HDMI Xbox. Не следует показывать его как «включённую аппаратную MEMC телевизора».

## 7. Пробелы в существующих сборщиках и что исправляет новый

Старые scripts хорошо собирали базовые свойства и vendor libs, но обнаружены пробелы:

1. В targeted list ранее не включён `vendor.mediatek.tv.mtktvfactory@1.0-imp.so` — фактический Factory service implementation, хотя proxy библиотека включалась.
2. Список package paths не включал все найденные на Tesla OEM пакеты, например `com.smartdevice.factory`, `com.smartdevice.livetv`, `com.mediatek.tvinput`, `com.mediatek.tv.agent`.
3. Глубокий аудит сканировал ограниченные первые candidate libraries; его прежняя ошибка string scan уже описана в журнале. Поэтому отсутствие совпадений из такого отчёта нельзя считать доказательством отсутствия MJC.
4. Связь Setting key → native config key была показана на внешнем MTK проекте, но native getter ещё не проверялся на конкретной Tesla firmware.

Добавлен `collect_mjc_native_backend_audit.ps1`. Он:
- проверяет точный build fingerprint до сбора;
- читает Settings DB, свойства, список пакетов, HIDL службы и vendor configuration;
- отдельно скачивает Factory service `-imp.so`, HIDL proxy, MMDISP, Utopia, OMX и найденные TV APK/JAR;
- проверяет локальные SHA256 и извлекает ключевые строки уже после локального adb pull;
- может быть запущен только в режиме read-only инвентаризации;
- имеет отдельный опциональный параметр `-EnableNativeGetter`, который компилирует временный Java helper на ПК, запускает на телевизоре только `getConfigValue_native` / `getMinMaxConfigValue_native` и удаляет временный JAR из `/data/local/tmp`.

В Java helper намеренно отсутствует отражение или вызов `setConfigValue_native`. Он не пишет Settings и не меняет параметры изображения. Вспомогательный Java-код проверен локальной компиляцией `javac` (Java source/target 8); запуск на реальном TESLA ещё не выполнялся. Если подходящий класс/ABI не обнаруживается, он сообщает ошибку и не пытается подменять метод другой командой. FRC HIDL setters/query methods не вызываются.

Запуск обычного чтения:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\MEMC\collect_mjc_native_backend_audit.ps1
```

Запуск с дополнительной попыткой только native getter:
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\MEMC\collect_mjc_native_backend_audit.ps1 -EnableNativeGetter
```

Если подключено больше одного ADB устройства, укажи `-Serial IP:PORT`. Для native getter на ПК нужен JDK с `javac` и `jar`. Он может оказаться недоступен из-за отсутствия TVNative class, другой JNI ABI или SELinux — это будет зафиксировано, без попыток обхода защиты.

## 8. Технический вердикт после полного просмотра

**Подтверждено:** MJC preference/config существует на Tesla; Android Settings key реально хранится; в MTK middleware известен native config key `g_video__vid_mjc_effect`; существует зарегистрированный MTK Factory Display HIDL с FRC query-методами; Utopia/XC/PQ/MVOP и MMDISP stack присутствует.

**Не подтверждено:** что `TVNative` class и getter ABI доступны на Tesla; что FRC query методы возвращают подключённый внешний chip; что доступный FRC является motion-compensated interpolation; что panel/T-CON на ревизии TB01 и текущая M7332 board поддерживают MEMC; что функция обрабатывает все три video paths.

**Исключён конкретный путь:** открытая реализация FRC-R2 enable/disable в M7332 BSP — заглушка `Chip not support.`

**Не сделано:** не выполнено включение MEMC, не записаны настройки или регистры, не изменён Factory Menu, не прошивался телевизор. На данный момент честно нельзя назвать MEMC активированной.

## 9. Приоритеты следующего этапа

1. Получить строки/символы именно из `vendor.mediatek.tv.mtktvfactory@1.0-imp.so`, а не только HIDL proxy.
2. Найти фактический TVNative class/jar/loader в установленной TESLA firmware и проверить только read-only getters.
3. Сравнить native MJC value/range с текущим Android Settings key.
4. Восстановить структуру `MtkTvFApiDispExtFrcDeviceInfo` и тип результата `get_frc_connect_status`; затем, если ABI точно установлен, сделать read-only HIDL getter-клиент.
5. Если native MJC getter возвращает осмысленный диапазон и изменяемый параметр backend подтверждён, сначала определить официальную UI/write-chain и доступные режимы. Только тогда обсуждать ограниченный тест, не применять чужую write sequence.
6. Во время воспроизведения отдельно измерить ViMu, YouTube и HDMI Xbox. Не переносить результаты Android SurfaceFlinger на HDMI input.

## 10. Источники внутри репозитория

- `MEMC/DEVICE_AUDIT_LOG_RU.md` — фактический системный аудит.
- `MEMC/MJC_PROBE_COMPACT.txt` — значения Android settings и HIDL service inventory.
- `MEMC/009_vendor.mediatek.tv.mtktvapi_1.0.so.matches.txt` — основной MTK TV interface.
- `MEMC/010_vendor.mediatek.tv.mtktvfactory_1.0.so.matches.txt` — Factory Display HIDL interface.
- `MEMC/007_mstar.hardware.mmdisp_1.0-impl.so.matches.txt` — MStar MMDISP implementation symbols.
- `MEMC/MEMC_PROFILE.json` — точный профиль устройства.
- `MEMC/REAL_MEMC_DECISION_RU.md` — текущие выводы о глобальной MEMC.
- `MEMC/analyze_utopia_memc.py` — локальный статический анализатор libutopia.
- `app/src/main/java/tv/memc/player/` — экспериментальный GPU player prototype.

## 11. Дополнительное углубление открытого MediaTek/MStar BSP

В публичном `TCLOpenSource/mt9221` (commit `098aa173622fa59a5531b9b01d8f9fc3b0e539f8`) проверен весь каталог `drivers/mstar2/hal/m7332` (220 tree entries) и связанный общий R2 driver. В M7332 `r2/mhal_r2.c` `MHal_FRC_R2_Enable/Disable` — no-op stubs `Chip not support`; общий `drivers/mstar2/drv/r2/Kconfig` задаёт `MSTAR_R2` и вложенный `MSTAR_FRC_R2` как `default n`. Если этот generic driver включить, он ожидает firmware partition `frc` (до 1 MiB), читает boot argument `FRC_R2_INFO` и вызывает HAL Enable/Disable. Но M7332 HAL не содержит запуска R2 core. На других вариантах SoC (`m7642`, `m7622`) аналогичный HAL уже выполняет реальные clock/register writes; их последовательности несовместимы с подтверждённым M7332 и не переносятся.

В публичном BSP `drivers/mstar2/drv/xc/` представлен лишь Kconfig, а не исходниками XC/PQ driver; символ `MSTAR_FRC_SOFTWARE_TOGGLE` описан в Kconfig и имеет `default n`, но его handler implementation в этом дереве не найден. Это согласуется с фактическим закрытым модулем `kdrv_xc.ko` на TESLA: дальнейший MJC reverse engineering должен идти по реально извлечённому OEM бинарнику и TV middleware, а не писать новый driver по чужим регистрам.

Официальная спецификация MediaTek для MT9602 указывает максимум 4K, аппаратное видео до 4K60 и `Max Refresh Rate 60Hz`; отдельная MEMC frame-interpolation возможность на странице не перечислена. Это усиливает отрицательные признаки, но не заменяет BOM/схему точной платы 9K53G/55G7A и не является абсолютно исчерпывающей спецификацией скрытых OEM блоков. Источник: https://www.mediatek.com/products/pentonic/mt9602.

### Important execution detail for the optional native getter

The regular audit mode only reads TV settings/properties/services and pulls copies of vendor files to the PC. The optional `-EnableNativeGetter` mode additionally pushes a temporary Java JAR to `/data/local/tmp/tesla_mjc_readonly_probe.jar`, runs it as the shell user through `app_process`, then requests removal of that temporary file. The helper reflects metadata and calls only `TVNative.getConfigValue_native` / `getMinMaxConfigValue_native`; no settings setter, HIDL setter, Utopia write, register or sysfs write is included. This temporary file operation should be distinguished from the strictly read-only inventory mode.

The embedded Java helper has been compiled locally with `javac -source 8 -target 8` and packaged successfully with `jar`. The PowerShell script itself has not yet been executed on a Windows PC or against the target television; the remote class path, JNI availability and shell permissions therefore remain untested.

### Отдельная оговорка о Panel FRC и MEMC

В datasheet BOE HV550QUB-F70 Rev.P2 надпись `8-bit + FRC` относится к цветовой глубине/1.07B colours (frame-rate-control dithering для градаций субпикселя), а не к MEMC motion interpolation. Не использовать саму аббревиатуру FRC в panel datasheet как доказательство motion engine. Secondary Panelook entry для конкретного Rev2.0 отдельно указывает Embedded MEMC 120Hz-from-60Hz, но с disclaimer о достоверности; manufacturer BOE Rev.P2 не описывает motion interpolation, а близкая Skyworth service specification для HV550QUB-F70 сообщает MEMC No. Installed Tesla panel module 7694-55G7A0-TB01 exact open-cell/T-CON остаётся не подтверждённым.
## 12. Полный разбор libutopia symbol dump: новая MEMC-aware группа

После получения всего `MEMC/001_libutopia.so.matches.txt` (3 935 437 байт) найдены дополнительные exports `MDrv_FRC_IsByPass_MEMC`, `MDrv_FRC_ByPass_Enable`, `MDrv_FRC_Init`, `MDrv_FRC_IPM_Init`, `MDrv_FRC_OPM_Init`, `MDrv_FRC_SetMemoryAddress`, `MDrv_PQ_GetDelayTimeByMemc`, `MDrv_PQ_SetFastPlaybyMemcDbg`, `MDrv_PNL_Is_SupportFRC` и другие. Диагностические строки `MEMC_FIRSTFRAMEOUT`, `MemcPerFrame`, `FRC_MEMC_MemAddr/Memsize`, `XC_PQ_FRC_MEMC_BYPASS_RW_DIFF_COUNT` показывают, что libutopia содержит MEMC-specific delay/buffer/bypass tracking.

Это самая существенная новая находка из полного symbol/string dump: ранее короткий probe не показал эти строки. Она усиливает гипотезу, что общая libutopia содержит MEMC-aware path. Однако symbols/string table не дают адресов, сигнатур, disassembly, call sites или текущего runtime state. `MDrv_FRC_IsByPass_MEMC` пока только candidate getter; `MDrv_FRC_ByPass_Enable` потенциально меняет bypass и не должен вызываться; bypass не равен включению MEMC. FRC timing, MADi deinterlacing, DNR motion, 3D memory config и codec slow motion классифицированы отдельно.

Подробный анализ: [LIBUTOPIA_FULL_SYMBOL_REVIEW_RU.md](LIBUTOPIA_FULL_SYMBOL_REVIEW_RU.md). Статический анализатор расширен новыми целями для получения адресов и тел функций при наличии настоящего ELF: `MDrv_FRC_IsByPass_MEMC`, `MDrv_FRC_ByPass_Enable`, `MDrv_PQ_GetDelayTimeByMemc` и связанные функции.
## 13. Подтверждённый код штатного MJC UI и Oceanus bridge

В полном строковом дампе `TvSettingsPlus.apk` найдены `MJCActivity`, `MJCFragment`, `MenuMjcDemoDialog`, `AdvanceVideoMJCEffectPref`, demo preferences и `partner_mjc.xml`. В той же сборке присутствуют native identifiers `CFG_VIDEO_VID_MJC_EFFECT/FUNC/MODE/DEMO` и keys `g_video__vid_mjc_effect/func/mode/demo/status`.

Дампы `OceanusLiveTv.apk` и `MtkTvInput.apk` подтверждают имена `PictureManager`, `getMemcEffectMode`, `setMemcEffect`, `getMemcDemoPartition`, `setMemcDemoPartition`, `hasMemc`, `getIsFrcEnable`, `getFrcConnectStatus`, `getFrcDeviceInfo`, `getFrcflag_native`, а также `transToMtkMemcEffectMode`/`transToSkyMemcEffectMode`. Встроенный Factory API contains `EnumMemcLevel` Off/Low/Mid/High identifiers and `MtkTvFApiDispExtFrcDeviceInfo` / `u32ExtFrcModel` / board external FRC type key. These string dumps establish the presence of the OEM settings/API vocabulary in shipped TV packages; they do not prove a true runtime backend or return values on this board.

Read-only collector extended to reflectively inspect method signatures for the OEM MJC/Factory/Oceanus class candidates, acquire their known singleton objects via no-argument `getInstance()` when available, and query a fixed whitelist of no-argument getter methods plus MJC native values. It never invokes `setMemcEffect`, `setMemcDemoPartition`, any Factory setter or bypass method. Its embedded Java helper has been compiled successfully with JDK source/target 8; the PowerShell script itself and on-TV run remain untested. Detailed notes: [INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md](INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md).
### Дополнительные поля выбора MJC capability profile

В Settings dump найдены `isSupportMJC`, `DispoutConfig:m_u32SupportExtFrcType`, enum `E_MTK_FAPI_KEY_TYPE_SYS_BOARD_EXT_FRC_TYPE` и custom config IDs `APP_CFG_CUST_CMD_VID_MJC_EFFECT_MMD`, `..._MODE_MMD`, `..._DEMO_MMD`. Это указывает на то, что MJC Settings может проверять board external-FRC capability и/или выбирать vendor-specific display path. Значение `m_u32SupportExtFrcType`, смысл `MJC_EXT_TYPE` и назначение суффикса `_MMD` пока не установлены; не подставлять произвольные значения. Collector теперь отдельно отражает nested type `MtkTvFApiDisplayTypes$DispoutConfig`.
### Расширенный getter-only runtime probe

Optional `-EnableNativeGetter` режим теперь пробует whitelist no-argument getters после singleton acquisition, кроме `TVNative` config values: `getFrcConnectStatus`, `getFrcDeviceInfo`, `getFRCVersion`, `getFrcflag`, `getFrcflag_native`, `getIsFrcEnable`, `getMEMC`, `hasMemc`, `isSupportMJC`, `getMemcEffectMode`, `getMemcDemoPartition`, `getCurrentMemcEffect`, `getCurrentMemcDemoPartitionMode`. Вызов skipped для любого метода с arguments/callback или отсутствующим instance. Он также отражает `MtkTvFApiDisplayTypes$DispoutConfig` и выводит его все поля. Ни один setter/bypass method не вызывается. Java helper compiled with javac 8 and packaged into a JAR; no on-TV execution has occurred yet.
### Важное уточнение о singleton acquisition

Для получения результата whitelist getter helper может вызвать static no-argument `getInstance()` только у перечисленных OEM классов. Это может создать singleton/открыть service connection, но не передаёт ему команду изменения изображения. После этого допускаются только no-argument методы из whitelist; методы с аргументами/callback и все `set*` пропускаются. Такая проверка не абсолютно пассивна на уровне процессов/IPC (она может установить соединение с TV service), но не выполняет picture/PQ writes.
### 14. `MEMC LD run led` — не путать со штатным MJC effect API

В 4PDA обсуждении Skyworth G2A найдено точное совпадение строки Factory Menu `MEMC LD run led`. Там пользователь #1128 сообщил, что изменение на On не увеличивало плавность и не открывало MEMC settings, а после power-off сбрасывалось. Указанная в том же thread платформа G2A — MT5891/Android 7–8, то есть не Tesla M7332/MT9602. Это не доказывает назначение пункта на Tesla, но делает небезопасным предположение, что это MEMC enable. В проекте этот элемент остаётся неизменяемым и отдельным от TV Settings MJC `g_video__vid_mjc_effect` / `EnumMemcLevel`.
