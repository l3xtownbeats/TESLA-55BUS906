# TESLA 55S906BUS — журнал read-only аудита системы, видеотракта и MEMC

> Назначение: накопительный журнал фактов, полученных из read-only ADB-отчётов устройства и анализа материалов проекта.  
> Последнее добавление: 2026-11-29.  
> Телевизор: TESLA 55S906BUS / коммерческое имя системы Tesla S906.  
> Принцип безопасности: в ходе описанного аудита настройки Android/TV, Factory Menu, NVRAM, sysfs и прошивка не изменялись.

## 1. Итог на текущем этапе

**Статус: аппаратный MEMC backend на точной ревизии телевизора пока не подтверждён.** В отчёте видны MStar/MediaTek display и PQ-компоненты, однако нет идентифицированного документированного интерфейса Motion Estimation / Motion Compensation, нет подтверждённой команды включения MEMC и нет доказательства синтеза промежуточных кадров.

Системный режим дисплея Android — 1920×1080 при 60 Гц. В MStar HAL одновременно указаны timing/panel 3840×2160 и масштабирование источника 1920×1080 на область 3840×2160. Это подтверждает аппаратный 4K display/scaler path, но **масштабирование разрешения не является MEMC**.

Полноценная глобальная MEMC для LAMPA/ViMu, встроенного YouTube и HDMI Xbox не может быть реализована одним обычным APK. Для HDMI Xbox нужен источник-независимый блок обработки внутри TV pipeline и подтверждённый vendor-драйвер/API.

## 2. Идентификация платформы и ПО

Данные из разделов 01–04 исходного отчёта и дополнительных системных сведений:

- SoC/board platform: MStar M7332 (свойства `ro.board.platform=m7332`, `ro.hardware=m7332`).
- Устройство/модель Android: `SW4H` / `Tesla S906`.
- Производитель в свойствах: Skyworth; бренд продукта: Tesla.
- Android 10, API 29; build fingerprint: `Tesla/SW4H_Tesla/SW4H:10/QTG3.200617.002/20220523:user/release-keys`.
- Дата сборки: 31 мая 2022 года; security patch: 5 апреля 2022 года.
- Ядро: Linux 4.19.79+, ARMv8, armv8l, SMP PREEMPT.
- CPU: четыре ядра Cortex-A53 (CPU part `0xd03`, перечислены processor 0–3).
- GPU: ARM Mali-G52, OpenGL ES 3.2, драйвер Mali Bifrost r21p0.
- Пользовательская среда Android — 32-битная (`ro.zygote=zygote32`, ABI `armeabi-v7a/armeabi`); 64-битный каталог `/vendor/lib64/hw` отсутствует.
- В профиле проекта ранее зафиксированы Core/Board `9K53G / 55G7A`, Panel Version `7694-55G7A0-TB01_V003_20200813`, PQ Version `SKY_7694-55G7A0-TB01_V001_20200713`, firmware `A.10.0.0_9602_H_EU_0.0.1`. Эти идентификаторы относятся к данным профиля/сервисных экранов; точный BOM панели и T-CON всё ещё требует физического подтверждения.

Примечание по приватности: серийные идентификаторы и локальный IP телевизора в журнал не переносятся.

## 3. Память и ресурсы

По `/proc/meminfo`:

| Показатель | Значение |
|---|---:|
| MemTotal | 1,724,548 kB (~1.72 GB) |
| MemFree | 54,544 kB (~53.3 MiB) |
| MemAvailable | 811,040 kB (~792 MiB) |
| Cached | 680,084 kB |
| SwapTotal | 511,996 kB (~500 MiB) |
| SwapFree | 389,160 kB |
| CMA total | 77,824 kB (76 MiB) |
| CMA free | 9,108 kB (~8.9 MiB) |

Это моментальный снимок, а не постоянная характеристика свободной памяти. Для MEMC важен отдельный вопрос наличия аппаратного ME/MC: свободная RAM сама по себе не превращает программную обработку кадров в малоресурсную глобальную MEMC.

## 4. Частота и разрешение дисплея

Данные Display Manager / SurfaceFlinger:

- Android logical/physical display mode: 1920×1080 @ 60.000004 Hz.
- DisplayModeDirector видит только один режим: 1920×1080, 60 Hz.
- SurfaceFlinger VSYNC period: 16,666,666 ns (~16.67 ms), refresh-rate около 60 fps.
- Stable display size: 1920×1080.
- В MStar HAL: `curTimingWidth=3840`, `curTimingHeight=2160`, `panelWidth=3840`, `panelHeight=2160`.
- Тот же HAL описывает источник 1920×1080 и назначение `dst [0,0,3840,2160]`; display region Android — 1920×1080.
- Следовательно, Android предоставляет 1080p60 logical display, а MStar display path масштабирует его на 4K panel timing. Это не является свидетельством 120 Hz или интерполяции кадров.
- В дампе указано `Smart 90 for video detection: off` и `Smart video mode: off`. Назначение Smart 90 и его связь с motion processing не установлены.

## 5. SurfaceFlinger и HWC

Снимок сделан на домашнем экране: видимый активный app layer — `com.gathin.tvhome/.MainActivity`, буфер 1920×1080 RGBA_8888. Поэтому это не диагностический захват активного видеокадра.

- HWC включён; в MStar HAL capabilities отображаются как `Unknown` и `SidebandStream`.
- Видимый UI layer в этом снимке имеет composition type `CLIENT`; присутствует Client Target BGRA_8888.
- Display output и source crop в SurfaceFlinger — 1920×1080.
- MStar HAL показывает client framebuffer target и аппаратную область панели 3840×2160.
- SurfaceFlinger EGL: ARM Mali Bifrost; GLES: Mali-G52 OpenGL ES 3.2.
- Wide color gamut: false; HDR10 и HLG в HWC support указаны как true, HDR10+ и Dolby Vision — false (согласно именно этому дампу).
- `RenderEngine supports protected context: 0`; это состояние Android RenderEngine, не самостоятельное доказательство отсутствия аппаратного защищённого видеотракта.
- BufferQueue framebuffer использует три слота; выделение framebuffer buffers в снимке — три буфера 1920×1080 примерно по 8.1 MiB каждый.
- `Smart 90` и `Smart video mode` выключены в зафиксированном состоянии.

Не следует переносить композицию HOME UI на видеодекодер или HDMI pipeline: во время дампа видимый слой — лаунчер, не слой фильма.

## 6. Пропущенные кадры и буферизация

Значения из SurfaceFlinger:

| Счётчик | Значение |
|---|---:|
| Total missed frame count | 13,250 |
| HWC missed frame count | 2,089 |
| GPU missed frame count | 12,995 |

Счётчики не нужно складывать: возможны пересечения/разные уровни учёта. Это накопительная статистика SurfaceFlinger, а не изолированный тест MEMC или конкретного видеоплеера. На момент снимка активным видимым слоем был HOME launcher. Для оценки плавности необходим отдельный контролируемый тест с известным роликом, частотой кадров и активным декодером, с замерами до/после одинаковой длительности.

Buffering stats содержат исторические записи, в том числе:
- LAMPA `top.rootu.lampa`: active time 120.51 s; значения в колонках buffering — 0.789 / 0.964 / 0.036.
- ViMu `net.gtvbox.videoplayer`: PreferencesActivity active time 10.99 s; PlayerActivity active time 8.80 s.
- TorrServe `ru.yourok.torrserve`: PlayActivity active time 15.96 s.
- HOME launcher `com.gathin.tvhome`: active time 41.12 s.
- ADB AppControl TV: active time 786.41 s.

Эти значения отражают историю буферизации слоёв, а не нагрузку MEMC; сами по себе они не показывают качество интерполяции.

## 7. Android services и OEM-службы

Найдено 157 Android Binder services; в списке стандартных Android services нет отдельной службы с очевидным именем `memc`, `motion` или `pq`. Это не исключает закрытый интерфейс внутри vendor HAL/driver или доступный через TV vendor service.

В `init.svc` и/или списке работающих служб присутствуют вендорные компоненты:
- `tv-mtkdmservice-hal-1-0`
- `tv-mtkmtalservice-hal-1-0`
- `tv-mtkrm-hal-1-0`
- `tv-mtktvapi-1-0`
- `tv-mtktvfactory-1-0`
- `mstarmmdisp`
- `mstar-light-hal-2-0`
- `dtv-svc` указан как stopped в момент чтения properties.
- `media`, `media.swcodec`, `mediaextractor`, `mediametrics` и `surfaceflinger` — running.

Эти службы подтверждают наличие TV/OEM display-management и TV API инфраструктуры. Их внутренние методы и наличие MEMC-control API пока не проверены. Следующая задача — безопасно изучить интерфейсы/дампы этих служб и относящиеся к ним HIDL/AIDL описания, не отправляя изменяющих команд.

## 8. MediaCodec / видеоплеер

- Команда `dumpsys media.codec` из исходного сбора завершилась сообщением `Can't find service: media.codec`. Это означает, что именно такой service name недоступен через данный вызов; не означает отсутствие MediaCodec.
- В `media.metrics` имеются записи `OMX.MS.AVC.Decoder` для пакета `net.gtvbox.videoplayer`, MIME `video/avc`, разрешение 1920×1080, non-secure decode. Это подтверждает, что ViMu/пакет net.gtvbox.videoplayer использовал фирменный MStar AVC decoder в одном из исторических сеансов.
- Метрики датированы событиями с момента загрузки и не гарантируют, что decoder активен в момент SurfaceFlinger snapshot.
- Никакие записи не показывают сгенерированные промежуточные кадры или MEMC.

## 9. Видеомодули ядра и vendor-библиотеки

Загруженные модули, представляющие интерес для TV/display pipeline:
- `dtv_driver`
- `mstar_fbdev_mi`
- `mali_kbase`
- `mdrv_ldm`
- `mik`
- `misck`
- `mwgifker`
- `xcker`
- `hdcp1x`, `hdcp2x`
- `iniparser`
- `utpa2k`
- `kdrv_dolby_vision`
- `kdrv_alg`
- `kdrv_xc`
- `kdrv_platform`

Наиболее значимые для дальнейшего исследования: `kdrv_alg`, `kdrv_xc`, `mdrv_ldm`, `mik`, `utpa2k`. По одному имени нельзя определить, что `kdrv_alg` или `kdrv_xc` реализуют MEMC. `mdrv_ldm` по имени относится к local dimming, а `kdrv_dolby_vision` — к Dolby Vision processing; ни один из этих признаков не является подтверждением кадровой интерполяции.

В `/vendor/lib/hw` найдены:
- `hwcomposer.m7332.so` (356,436 bytes)
- `gralloc.m7332.so`
- `tv_input.m7332.so`
- `android.hardware.tv.input@1.0-impl-mediatek.so`
- `vendor.skyworth.hardware.event@1.0-impl.so`
- другие M7332 audio/camera/power/memtrack библиотеки.

Это подтверждает фирменный M7332 HWC/gralloc/TV input stack, но не раскрывает поддерживаемые motion/PQ функции. Строки и экспортируемые символы этих файлов ещё не анализировались.

## 10. TV packages и конфигурация

В списке пакетов есть OEM/TV компоненты:
- `com.mediatek.tvinput`
- `com.mediatek.tvinputservice.arbitratorservice`
- `com.smartdevice.factory`
- `com.smartdevice.livetv`
- `com.mediatek.tv.agent`
- `com.tianci.localmedia`
- `com.mstar.android.tv.disclaimercustomization`
- `com.mediatek.OledFuctionService`
- `com.smartdevice.epopplayer`

В списке также присутствуют YouTube TV `com.google.android.youtube.tv`, Netflix `com.netflix.ninja`, ViMu `net.gtvbox.videoplayer`, LAMPA `top.rootu.lampa`, TorrServe `ru.yourok.torrserve` и RAM Cleaner `com.booster.ram.ramcleaner`.

По очевидным именам пакетов отдельного MEMC APK или PQ control APK не обнаружено. Поиск по именам пакетов не обнаруживает скрытые функции внутри OEM TV service.

Файлы конфигурации, уже замеченные в `/vendor` и требующие последующего read-only анализа:
- `feature.xml`, `feature_default.xml`
- `tv-settings-configs.xml`
- `media_codecs.xml`, `media_codecs_performance.xml`
- `hwcomposer13.ini`
- `VendorPlayer.cfg`
- `utopia.conf`
- `global_settings.txt`
- `rc.local` и `rc.local.partial`
- `parameter-framework/`, `vintf/`, `init/`

Эти файлы пока только обнаружены; содержимое не интерпретировано как MEMC control.

## 11. Недоступные области и ограничения отчёта

В read-only сборе получены отказы доступа:
- `/proc/device-tree/model` и `/proc/device-tree/compatible`: Permission denied.
- часть `/vendor/bin` и `/vendor/bin/hw`: Permission denied.
- `/vendor/lib64/hw`: отсутствует.
- `/sys/class/drm/version`: Permission denied.
- часть `/dev`: Permission denied.

Поэтому выводы о device tree, vendor executable internals, DRM sysfs и device nodes неполные. Нельзя трактовать отсутствие вывода из-за permission denied как отсутствие соответствующего аппаратного блока.

## 12. Связь с предыдущим исследованием аппаратуры

Профиль проекта `MEMC/MEMC_PROFILE.json` фиксирует:
- MT9602/M7332 platform family; официально перечисленные 4K60 видео-возможности не равны MEMC.
- близкая (но не идентичная) Skyworth 9K54B-55G7A / MT9602_G7A сервисная спецификация указывает `MEMC: No`.
- это не точная ревизия TESLA 9K53G/55G7A, поэтому результат является сильным отрицательным косвенным свидетельством, но не окончательным диагнозом установленной платы.
- для панели/T-CON конкретной TESLA сборки требуется точная маркировка/BOM; неподтверждённые каталожные данные по open-cell не считать фактом.
- пункт Factory Menu `MEMC LD run led` не доказан как управление интерполяцией кадров; оставить в исходном положении.

## 13. Решение по архитектуре

Приоритет для настоящей лёгкой MEMC:
1. Найти выделенный аппаратный motion-estimation/motion-compensation engine в SoC, display/PQ engine или внешнем scaler/MEMC ASIC.
2. Найти точный документированный vendor API/driver и подтвердить режимы/параметры.
3. Проверить, проходит ли через тот же блок Android video, YouTube и физический HDMI Xbox.
4. Только после этого создавать системный адаптер и пользовательское меню MEMC.

Не использовать в качестве замены:
- APK с фиктивным переключателем MEMC;
- CPU/GPU optical-flow в фоне;
- AFR как якобы интерполяцию;
- изменение случайных settings keys, sysfs, Factory Menu, PQ COM или NVRAM;
- прошивку от другой модели/ревизии;
- фоновые 4K software interpolation.

ViMu AFR может менять частоту вывода на совместимом дисплейном режиме и уменьшать judder/cadence mismatch, но не создаёт промежуточные кадры. Для Xbox HDMI AFR ViMu не применим; Game Mode влияет на задержку, а не включает MEMC.

## 14. Следующие безопасные проверки

Проводить только чтение, сначала без root:
1. Получить дампы/описания TV vendor services: `tv-mtkdmservice-hal-1-0`, `tv-mtkmtalservice-hal-1-0`, `tv-mtkrm-hal-1-0`, `tv-mtktvapi-1-0`, `tv-mtktvfactory-1-0`.
2. Прочитать указанные vendor config XML/INI, особенно `feature.xml`, `feature_default.xml`, `tv-settings-configs.xml`, `VendorPlayer.cfg`, `hwcomposer13.ini` и `utopia.conf`.
3. Проанализировать экспортируемые символы и строковые таблицы `hwcomposer.m7332.so`, `gralloc.m7332.so`, `kdrv_alg`, `kdrv_xc` (без загрузки чужих бинарников/прошивок на телевизор).
4. Если права не позволяют читать файлы/узлы — зафиксировать отказ, не обходить его случайной записью/изменением политики безопасности.
5. Запустить контролируемое воспроизведение тестового видео с известной частотой кадров и повторить read-only измерения; отдельно проверять встроенный YouTube и HDMI вход, не смешивая счётчики HOME UI с воспроизведением.

## 15. Источники проекта

- [MEMC профиль устройства](MEMC_PROFILE.json)
- [Аппаратная архитектура системной MEMC](SYSTEM_MEMC_HARDWARE_RU.md)
- [Инструкция анализа PQ backend](PROBE_RESULTS_GUIDE_RU.md)
- [README MEMC](README_RU.md)
- [Репозиторий устройства](https://github.com/l3xtownbeats/TESLA-55BUS906)

---
*Журнал дополняется новыми read-only выводами. Каждый результат помечать как подтверждённый, косвенный, неподтверждённый или недоступный из-за прав; не превращать имена компонентов в утверждение о MEMC без документации/теста.*

## 16. Следующий этап: глубокий аудит MediaTek HAL/HIDL, vendor PQ и MStar M7332

После первичного read-only отчёта создан отдельный сборщик `collect_m7332_deep_audit.ps1` (коммит `b4c5e0907436a48ef3783eccf80f9a2c36a79c92`). Он расширяет прежний аудит по трём направлениям:

### 16.1. MediaTek TV HAL / HIDL
- Запрашивает Binder registry, список dumpsys-служб и HIDL registry через `lshal list` (если команда доступна в прошивке).
- Проверяет TV Input и Media Resource Manager, список OEM-процессов и состояния init-служб.
- Читает VINTF manifest и vendor init RC-файлы, чтобы сопоставить интерфейсы, реализации и запущенные службы.
- Наличие HAL/HIDL-службы само по себе не означает, что она содержит MEMC API; важны объявленные интерфейсы и подтверждённые методы.

### 16.2. Vendor PQ и конфигурации изображения
- Читает доступные `feature.xml`, `feature_default.xml`, `tv-settings-configs.xml`, `VendorPlayer.cfg`, `hwcomposer13.ini`, `utopia.conf`, а также codec configuration.
- Фиксирует только содержимое, реально доступное текущему ADB-пользователю. Permission denied или отсутствующий файл отмечаются как ограничение/не найдено, а не как доказательство отсутствия функции.
- Ищет названия PQ, motion, cadence, scaler и video processing, но не трактует отдельные строки как подтверждение аппаратной интерполяции.

### 16.3. Драйверы MStar и vendor-библиотеки
- Проверяет метаданные доступных модулей `kdrv_alg`, `kdrv_xc`, `mdrv_ldm`, `mik`, `utpa2k`, `dtv_driver` и `mstar_fbdev_mi` через `/sys/module`.
- Делает read-only инвентаризацию MStar/MediaTek библиотек и узлов platform/sysfs.
- Копирует доступные `hwcomposer.m7332.so`, `gralloc.m7332.so`, `tv_input.m7332.so` и ограниченный набор библиотек-кандидатов на компьютер через `adb pull`; печатные строки анализируются локально.
- Копии библиотек сохраняются на ПК внутри папки отчёта, на телевизор файлы не передаются.

### 16.4. Запуск и ожидаемый результат
На Windows из корня репозитория:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\MEMC\collect_m7332_deep_audit.ps1
```

Главный выходной файл — `M7332_DEEP_MEMC_AUDIT.txt`; ZIP-архив содержит отчёт и локально скопированные библиотеки. Сначала достаточно прислать текстовый отчёт; ZIP нужен, если потребуется углублённый разбор строк/библиотек.

Все операции на телевизоре ограничены чтением ADB и `adb pull`. Не выполняются `settings put`, `setprop`, `adb push`, root-команды, sysfs/NVRAM-записи, изменение Factory Menu, установка APK или прошивки.

**Критерий прогресса:** доказать наличие аппаратного ME/MC engine и документированного API/драйвера, затем отдельно подтвердить прохождение через этот блок Android video, встроенного YouTube и физического HDMI Xbox. Простое наличие HIDL, PQ-библиотеки, строки `MEMC` или scaler не закрывает эти требования.

Статус этапа: сборщик и инструкции добавлены в репозиторий; сам новый сбор на устройстве ещё не выполнен. Результаты будут добавлены после получения отчёта с телевизора.
## 17. Внешняя техническая зацепка: MEMC plane в другой открытой MediaTek TV-платформе

В открытом ядре `TCLOpenSource/mt9653` найден пример device tree `arch/arm64/boot/dts/mediatek/mt5870.dtsi`, в котором задано `VIDEO_MEMC_NUM = <0x01>; /* number of HW MEMC */`. Рядом перечислены `VIDEO_PLANE_NUM`, `VIDEO_MGW_NUM` и `VIDEO_DMA_SCL_NUM`. В соответствующем `drivers/gpu/drm/mediatek/MTK_TV/mt5870/mtk_tv_drm_kms.c` код читает свойство `VIDEO_MEMC_NUM` из device tree как число MEMC-видеоблоков.

Это доказывает, что в другой открытой MediaTek TV-платформе существует явная модель MEMC-ресурса в display pipeline. **Это не доказывает наличие такого блока на TESLA MT9602/M7332**: MT5870/MT9653 — другая платформа/ветка ПО, а само свойство нельзя переносить на плату 9K53G без совпадающего device tree, драйвера и аппаратного описания.

Практическое применение этой зацепки: при анализе дампа TESLA отдельно искать device-tree узлы/свойства и бинарные строки `VIDEO_MEMC_NUM`, `VIDEO_PLANE_NUM`, `VIDEO_MGW_NUM`, `VIDEO_DMA_SCL_NUM`, а также DRM/HWC-код, который читает/использует такие параметры. Отсутствие этих имён в Android userspace не исключает закрытую MStar XC/PQ реализацию.

Источники для сравнительного анализа:
- `mt5870.dtsi`: https://github.com/TCLOpenSource/mt9653/blob/85db067ea371bb87753370ab99ced1e1f8ced3d8/arch/arm64/boot/dts/mediatek/mt5870.dtsi
- `mtk_tv_drm_kms.c`: https://github.com/TCLOpenSource/mt9653/blob/85db067ea371bb87753370ab99ced1e1f8ced3d8/drivers/gpu/drm/mediatek/MTK_TV/mt5870/mtk_tv_drm_kms.c
- M7332 Linux platform tree (для поиска реализации конкретных MStar-компонентов, не как доказательство MEMC): https://github.com/TCLOpenSource/mt9221/tree/master/drivers/mstar2/hal/m7332

Статус: косвенная архитектурная зацепка из родственного класса TV SoC; точная применимость к MT9602/M7332 не установлена.

## 20. Дополнение к SurfaceFlinger и MediaMetrics: состояние Smart Video и декодирование AVC

Получен следующий фрагмент разделов 09–15 первичного отчёта SYSTEM_MEMC_AUDIT.txt от 2026-11-29.

### SurfaceFlinger / Smart Video
- `Smart 90 for video detection: off`.
- В Scheduler также указано `Smart video mode: off`.
- VSYNC period: `16666666 ns`, то есть номинально около 60 Гц.
- Refresh-rate counter показывает накопленное время работы режима 60 fps: `0d09:01:03.261`; это статистика времени режима, а не подтверждение того, что MEMC генерирует 60/90/120 уникальных кадров.
- `TimeStats miniDump: Number of tracked layers is 0`.
- Список SurfaceFlinger layers и ранее присланный дамп показывают домашний экран `com.gathin.tvhome` в качестве активного слоя на момент снимка, а не активное воспроизведение фильма.

Поэтому данный SurfaceFlinger-снимок характеризует состояние интерфейса и режимов системы, но не является измерением видеопотока или тестом интерполяции. Значение `Smart video mode: off` фиксирует выключенное состояние этой функции на момент аудита; пока не установлено, является ли она OEM-автодетектором кадровой частоты, частью MEMC или отдельным режимом.

### MediaCodec / MediaMetrics
- `dumpsys media.codec` вернул `Can't find service: media.codec`. Это означает, что сервис недоступен под таким именем для данной команды/сборки Android, но не означает отсутствия MediaCodec.
- `dumpsys media.metrics` содержит запись о `OMX.MS.AVC.Decoder`, `mode=video`, `mime=video/avc`, размерах 1920×1080, для процесса `net.gtvbox.videoplayer` (ViMu).
- В тех же записях указаны `maxwidth=1920` и `maxheight=1080`. Это параметры конкретной сессии/сообщённые метрики кодека, не доказательство максимального разрешения всего SoC.
- Наличие декодера подтверждено; его использование для интерполяции кадров не подтверждено. MediaMetrics здесь не содержит измерений количества синтезированных кадров, ME/MC загрузки или MEMC latency.

### Интерпретация
Подтверждено: MStar AVC decoder был запущен в сессии ViMu для AVC 1080p. Не подтверждено: включённый MEMC, реальное удвоение/утроение частоты кадров, качество интерполяции и прохождение через MEMC в YouTube или HDMI Xbox.

Следующий тест должен выполняться во время намеренного воспроизведения тестового видео известной частоты кадров (например, 24 fps), а не на домашнем экране. Снимать одновременно `dumpsys media.metrics`, `dumpsys SurfaceFlinger`, доступные vendor/PQ параметры и MStar HAL status до/во время воспроизведения; повторить отдельно для ViMu, YouTube и HDMI Xbox. В лог заносить точные временные метки и не приписывать глобальные накопительные frame counters отдельной сессии.


## 21. MJC, Utopia PQ и найденные MStar display/video-библиотеки

Получены дополнительные фрагменты глубокого аудита от 2026-11-29.

### 21.1. Настройка MJC в TV Settings

В доступном `/vendor/etc/tv-settings-configs.xml`, внутри группы `<item name="advanced_video">`, присутствуют:

- `tv_picture_video_di_film_mode`
- `tv_picture_advanced_video_MJC`
- `tv_picture_video_game_mode`
- `tv_picture_video_allm`
- другие параметры обработки изображения.

Это **самая сильная на текущий момент программная зацепка** для исследования motion processing: в настройках прошивки предусмотрен отдельный пункт MJC в разделе расширенного видео. В документации других телевизионных платформ MJC описывается как Motion Judder Cancelling/Control, с управлением Effect, Deblur и Dejudder; это подтверждает общую семантику названия, но не доказывает, что конкретная сборка TESLA использует тот же backend или реально синтезирует промежуточные кадры.

В `feature.xml` и `feature_default.xml` отдельный MJC capability/compiler flag не обнаружен в приведённом содержимом. Это не доказывает отключение MJC: конфигурация меню и фактические backend-возможности могут задаваться в других библиотеках/сервисах.

`tv_picture_video_di_film_mode` — отдельный параметр film-mode/cadence обработки. Его нельзя автоматически отождествлять с MJC или полнокадровой ME/MC-интерполяцией.

**Статус MJC:** присутствие пункта MJC в конфигурации меню подтверждено; соответствие MJC аппаратному ME/MC engine и доступность на конкретном источнике сигнала пока не подтверждены.

### 21.2. Utopia PQ/видеомодули

В `/vendor/etc/utopia.conf` найдены включённые записи:

- `MODULE_XC = 1`
- `MODULE_PQ = 1`
- `MODULE_MVOP = 1`
- `MODULE_VDEC_EX = 1`
- также `MODULE_DIP`, `MODULE_PNL`, `MODULE_ACE`, `MODULE_DLC`, `MODULE_GOP` и другие.

Это подтверждает, что Utopia-конфигурация этой прошивки перечисляет XC, PQ, MVOP и расширенный видеодекодер как активированные программные модули. Это важное подтверждение присутствия соответствующей MStar TV software stack, но само по себе не раскрывает набор PQ алгоритмов и не подтверждает отдельный MEMC accelerator.

В `/vendor/etc/VendorPlayer.cfg` перечислены `libmtkcmpb.so` и `libmtkstrm_player.so`; их роль в цепочке воспроизведения следует проверять отдельно.

### 21.3. Дополнительно найденные библиотеки

В `/vendor/lib` обнаружены:

- `libOMX.MStar.so`
- `libutopia.so`
- `libdtv_common.so`
- `libdtv_osai.so`
- `mstar.hardware.mmdisp@1.0-impl.so`
- `mstar.hardware.mmdisp@1.0.so`
- `vendor.mediatek.tv.mtktvapi@1.0.so` и cwrapper
- `vendor.mediatek.tv.mtktvfactory@1.0.so` и реализация
- `vendor.mediatek.tv.mtkmtalservice@1.0.so`
- `vendor.mediatek.tv.mtkrm@1.0_vendor.so`
- `vendor.mediatek.tv.mtkdmservice@1.0_vendor.so`
- `vendor.mediatek.tv.mtktvapicustom@1.0` и implementation/cwrapper
- `vendor.mediatek.tv.Mm.Mm.mtktvfapicustom@1.0.so`.

Это задаёт конкретный набор бинарных целей для анализа интерфейсов, строк и экспортируемых символов. В частности, нужно сопоставить `IMmDisp`, `IMtkTvApi`, `IMtkTvFApiDisplay` и custom API с реальными методами, не вызывая изменяющих операций.

### 21.4. Sysfs и platform-классы

Поиск обнаружил:

- `/sys/class/scaler/scaler`
- `/sys/class/mik/mik!video`
- `/sys/class/video4linux`
- `/sys/class/teeshm/mstar_share_resource`
- `/sys/devices/platform/Mstar-localdimming.0`
- ранее найденные `Mstar-fb.0` и `Mstar-fbdev.0`.

Названия указывают на существующие scaler/MIK/video и local-dimming узлы, но назначение каждого атрибута необходимо установить чтением содержимого и связей driver/sysfs. До такой проверки нельзя считать `/sys/class/scaler/scaler` интерфейсом MEMC.

### 21.5. Результат попытки сканирования извлечённых библиотек

`adb pull` сообщил об успешном копировании ряда файлов, включая `hwcomposer.m7332.so`, `gralloc.m7332.so`, `tv_input.m7332.so`, `libOMX.MStar.so`, `libutopia.so` и MStar MMDISP библиотеки. Однако локальный этап сканирования каждого файла завершился сообщением `[SCAN ERROR]` с текстом успешного вывода adb pull (например, `1 file pulled, 0 skipped`). Поэтому нельзя считать, что строки библиотек реально были прочитаны и проанализированы. Вероятная причина — обработка stderr/stdout нативной команды PowerShell при `$ErrorActionPreference = Stop`; сборщик требует исправления: запуск adb pull с раздельным перенаправлением stdout/stderr через `Start-Process`, проверкой ExitCode и независимой последующей проверкой локального файла.

ZIP-архив, если он сохранён с папкой `vendor_binaries`, может уже содержать пригодные для анализа бинарные копии; содержимое необходимо проверить отдельно.

## 22. Интерпретация новых признаков и следующий этап

### Подтверждено
- Конфигурация TV Settings содержит отдельный пункт `tv_picture_advanced_video_MJC` в `advanced_video`.
- Utopia-конфигурация включает `MODULE_XC`, `MODULE_PQ`, `MODULE_MVOP` и `MODULE_VDEC_EX`.
- На устройстве присутствуют MStar MMDISP libraries/service, OMX MStar, Utopia library и MediaTek TV API/Factory/MTAL/RM libraries.
- Найдены scaler/MIK/video sysfs-классы.

### Не подтверждено
- Что MJC на этой точной прошивке активирует Motion Estimation + Motion Compensation, а не только cadence/другую обработку.
- Что в M7332 существует выделенный ME/MC аппаратный блок.
- Что MMDISP или конкретный IMtkTv API экспортирует MEMC методы.
- Что промежуточные кадры создаются и выводятся с частотой выше исходной.
- Что MJC доступен одновременно для встроенных приложений, YouTube и HDMI Xbox.

### Следующие действия
1. Исправить локальный binary scanner; не повторять полный сбор, если ZIP уже содержит копии.
2. Проанализировать из ZIP `libutopia.so`, `libOMX.MStar.so`, `mstar.hardware.mmdisp@1.0-impl.so`, `mstar.hardware.mmdisp@1.0.so`, `vendor.mediatek.tv.mtktvapi@1.0.so`, `vendor.mediatek.tv.mtktvfactory@1.0.so`, custom API libraries и, если доступны, `kdrv_xc.ko` / `kdrv_alg.ko`.
3. Read-only исследовать содержимое `/sys/class/scaler/scaler` и `/sys/class/mik/mik!video`, их symlink/driver и доступные атрибуты.
4. Найти, где Android TV Settings хранит значения MJC, как UI формирует диапазоны/варианты и какая библиотека/служба получает изменение. Пока не выполнять `settings put`, HIDL setter, ioctl или sysfs writes.
5. Установить точный MJC call chain до Utopia/XC/PQ и только после этого решить, действительно ли можно включить hardware ME/MC для Android video и HDMI.



## 23. Полный результат второго глубокого аудита M7332 (2026-11-29, 04:44 +05:00)

Получен повторный полный отчёт TESLA 55S906BUS / MStar M7332 - DEEP READ-ONLY PQ/MEMC AUDIT. Серийный номер в отчёте был замаскирован. Все команды на ТВ были read-only; конфигурация, sysfs, NVRAM и прошивка не изменялись.

### 23.1. MJC — подтверждено присутствие пункта в конфигурации расширенного видео

В /vendor/etc/tv-settings-configs.xml, профиль customer=mtk, группа advanced_video содержит ключ:

- tv_picture_advanced_video_MJC

В профиле customer=funai группа advanced_video содержит пункт MJC (рядом с Effect).

Это подтверждает, что конфигурация TV Settings знает самостоятельный пункт MJC. Но XML не показывает enum-значения, значения по умолчанию, диапазон, backend-вызов или факт активности алгоритма. Наличие пункта в общей конфигурации mtk также не гарантирует, что OEM-экран TESLA отображает этот пункт пользователю: это зависит от реализации меню и customer profile.

Семантическая проверка по руководствам телевизоров, использующих термин MJC: производители описывают MJC как обработку, делающую движение более плавным; в некоторых моделях доступны Effect, Deblur и Dejudder. Это позволяет считать motion smoothing наиболее вероятной семантикой данного ключа, но не доказывает идентичную реализацию в TESLA M7332. См.:
- Sony Support — https://www.sony.com/electronics/support/televisions-projectors-oled-tvs-android-/k-55a60/articles/00407194
- Vestel TV manual — https://www.manualslib.com/manual/4170213/Vestel-43ug9750.html?page=128

### 23.2. Сопоставление с отдельной прошивкой M7632: найден vendor property vendor.mtk.mjc

В публичном дампе прошивки Xiaomi Mi TV A2 / Tarzan обнаружены одновременно:
- /vendor/build.prop: ro.board.platform=m7632, ro.product.board=tarzan;
- /vendor/etc/tv-settings-configs.xml: тот же ключ tv_picture_advanced_video_MJC в advanced_video и пункт MJC в Funai profile;
- /vendor/etc/selinux/vendor_property_contexts: запись vendor.mtk.mjc u:object_r:vendor_mtk_system_prop:s0.

Ссылки:
- tv-settings-configs.xml (M7632 dump): https://github.com/andreock/mi_tv_a2_tarzan/blob/1308d69c82b7e00a78616c3da2617d3036a63d40/firmware_dump/vendor/etc/tv-settings-configs.xml
- vendor_property_contexts (M7632 dump): https://github.com/andreock/mi_tv_a2_tarzan/blob/1308d69c82b7e00a78616c3da2617d3036a63d40/firmware_dump/vendor/etc/selinux/vendor_property_contexts
- vendor/build.prop (M7632 dump): https://github.com/andreock/mi_tv_a2_tarzan/blob/1308d69c82b7e00a78616c3da2617d3036a63d40/firmware_dump/vendor/build.prop

**Критически важное ограничение:** это M7632, а не M7332. Совпадение ключа MJC и наличие SELinux-контекста vendor.mtk.mjc в другой MediaTek TV-прошивке — хорошая зацепка для поиска общего TV-framework, но не доказательство, что свойство vendor.mtk.mjc существует, используется или имеет то же значение на TESLA S906. Запись в vendor_property_contexts назначает SELinux-контекст имени свойства; сама по себе она не подтверждает чтение свойства кодом или включение алгоритма.

### 23.3. M7332 VINTF: какие публичные HIDL-интерфейсы реально объявлены

В /vendor/etc/vintf/manifest.xml объявлены TV HIDL API, включая:
- vendor.mediatek.tv.mtktvapi@1.0: IMtkTvApi и специализированные интерфейсы, среди которых IMtkTvApiConfig, IMtkTvApiInputSrc, IMtkTvApiMultiview и другие;
- vendor.mediatek.tv.mtktvfactory@1.0: IMtkTvFApiDisplay, IMtkTvFApiDisplayTest, IMtkTvFApiManager, IMtkTvFApiTv и другие;
- vendor.mediatek.tv.mtktvapicustom@1.0: IMtkTvApiCustom;
- vendor.mediatek.tv.Mm.Mm.mtktvfapicustom@1.0: IMtkTvFApiCustom;
- mstar.hardware.mmdisp@1.0: IMmDisp;
- vendor.mediatek.tv.mtkmtalservice@1.0: IMtkMediaPluginService, IMtkPhotoService, IMtkVssService;
- vendor.mediatek.tv.mtkrm@1.0: IMtkRm;
- vendor.mediatek.tv.mtkdmservice@1.0: IMtkDmCommon.

В manifest **нет отдельного HAL с именем MEMC/MJC**. Это не исключает MJC: настройка может быть частью общего IMtkTvFApiDisplay, IMtkTvApiConfig, custom TV API или закрытого Utopia C API. Само объявление интерфейса подтверждает наличие service contract, но не раскрывает его методы и не означает, что любой Android-процесс имеет к нему доступ.

### 23.4. Инициализация MStar TV stack и важные потоки ядра

/vendor/etc/init/init.fusion.rc содержит ссылки на запуск dtv-svc, настройку доступа к /dev/video* и загрузку kdrv_xc.ko и xcker.ko. В ps -A присутствуют активные OEM-службы vendor.mediatek.tv.mtktvapi@1.0-service, ...mtktvfactory..., ...mtkmtalservice..., ...mtkrm..., а также mstar.hardware.mmdisp@1.0-service.

В Linux thread list обнаружены:
- VDEC_EX_Task, VDEC_CALLBACK_T, MTGVDECEX_Callb;
- XC_MMA_CONTROL (два потока);
- DISP_MON, DISP_PQ_Delay_M, DISP_DMS_MON;
- DMS_SetMVOP_Tas, DMS_SetDS_Task;
- Trick_Bob_Main, Trick_Bob_Sub;
- MTGVDO_Callback, MTGVDO_ApplySet;
- HDMI Rx task и связанные HDMI/HDCP-потоки.

Это существенно усиливает подтверждение работающего MStar TV/video/PQ тракта и активной подсистемы XC/MVOP/VDEC. Но имена потоков сами по себе не дают права объявлять Trick_Bob, DMS или XC_MMA_CONTROL реализацией MEMC: нужны исходный код/символы или однозначное сопоставление с бинарными функциями.

### 23.5. Кодеки и видеоплеер

/vendor/etc/media_codecs.xml объявляет OEM-декодеры OMX.MS.*, включая AVC, HEVC, VP9, AV1, MPEG2 и другие форматы; для части кодеков есть secure-варианты. media_codecs_performance.xml содержит измеренные performance-профили, в том числе строки для 1080p и 4K. Они описывают декодирование кодека, а не частоту обновления панели и не количество кадров, сгенерированных MEMC.

dumpsys media.metrics снова содержит сессии OMX.MS.AVC.Decoder для net.gtvbox.videoplayer, 1920×1080, MIME video/avc. Это подтверждает запуск OEM AVC decoder в ViMu. Поле hardware-accelerated в предоставленных метриках отсутствует, поэтому не использовать эти строки как самостоятельное доказательство аппаратного ускорения; механизм и активный путь требуется проверять отдельно.

Отдельное уточнение: ps -A показывает процесс media.codec, хотя команда dumpsys media.codec отвечает Can't find service: media.codec. Это означает, что данный dump-service не зарегистрирован/не доступен под этим именем, а не что процесс MediaCodec или аппаратный видеодекодер отсутствует.

### 23.6. Display/SurfaceFlinger: предел текущих выводов

В Android Display Manager объявлен только один режим 1920×1080 @ 60.000004 Hz. В MStar HAL dump логический Android display 1920×1080 выводится на timing/panel 3840×2160; для OSD/Home зафиксировано масштабирование источника 1920×1080 в destination 3840×2160. Это подтверждает UHD timing/scaling в HAL snapshot, но не 120 Hz, не кадровую интерполяцию и не обязательно всю цепочку декодированного видео.

SurfaceFlinger снят в состоянии launcher/Home, Smart video mode = off. Снимок не фиксирует активный видеопоток, выходную частоту после возможного MJC или промежуточные кадры. Исторические Buffering stats для Lampa/ViMu не заменяют синхронный playback capture.

### 23.7. Проверка sysfs-классов

Поиск повторно обнаружил /sys/class/scaler/scaler, /sys/class/mik/mik!video, /sys/class/video4linux, /sys/class/teeshm/mstar_share_resource, /sys/devices/platform/Mstar-localdimming.0, /sys/devices/platform/Mstar-fb.0 и /sys/devices/platform/Mstar-fbdev.0. Наличие класса/узла не является доказательством его отношения к MEMC. Следующая проверка должна получить readlink, uevent, modalias, driver, список атрибутов и значения только тех атрибутов, которые доступны для чтения.

### 23.8. Ошибка локального string scan

Повторный отчёт содержит успешные сообщения adb pull (1 file pulled, 0 skipped), но вместо результата извлечения строк печатает [SCAN ERROR] с самим сообщением adb. Следовательно, файлы, вероятно, скопированы на ПК, но этот отчёт **не содержит результата анализа strings**. Не делать выводов об отсутствии MJC-строк в бинарниках.

Нужно отдельно проверить exit code adb, наличие и ненулевой размер локального файла, затем запускать чтение локальных файлов отдельным этапом, не трактуя progress/error stream adb pull как исключение. При повторном запуске не нужно заново снимать весь телевизор, если локальные копии библиотек/ZIP уже доступны.

## 24. Обновлённая оценка доказательств

### Доказано на TESLA S906 / M7332
1. В конфигурации TV settings присутствует ключ MJC tv_picture_advanced_video_MJC.
2. Utopia-конфиг включает MODULE_XC, MODULE_PQ, MODULE_MVOP, MODULE_VDEC_EX.
3. Загружены kdrv_xc, kdrv_alg, utpa2k и остальные MStar TV-модули; работают MStar/MediaTek TV services.
4. Объявлены общие TV display/factory/custom HIDL interfaces и MStar MMDISP HAL.
5. В ядре запущены XC/PQ/display/video декодерные и MVOP-related потоки.
6. Используется OEM OMX.MS.AVC.Decoder в зафиксированных ViMu 1080p AVC сессиях.

### Сильные, но косвенные признаки
1. MJC вероятно является motion-smoothing функцией в смысле Motion Judder Cancellation/Control.
2. Один из общих интерфейсов MediaTek TV display/config или закрытый Utopia API может предоставлять управление MJC.
3. Реализация может быть доступна через MStar XC/PQ/display stack, но конкретный ME/MC модуль и API пока не найден.

### По-прежнему не доказано
1. Наличие выделенного ME/MC аппаратного блока в конкретном M7332 SKU.
2. Что MJC в этой сборке реально делает motion-compensated frame interpolation, а не менее сложную обработку движения/cadence.
3. Что MJC сейчас активен, какие у него значения Effect/Deblur/Dejudder и доступен ли он для Android video/YouTube/HDMI Xbox.
4. Что панель или тракт принимает/выводит 100/120 кадров/с. Android framework сообщает только 60 Hz; физический panel timing требует отдельного подтверждения.
5. Что можно безопасно и универсально включить MJC из пользовательского приложения или ADB.

## 25. Следующий этап: безопасно найти реальное MJC управление в M7332

План дальнейшей проверки:

1. Снять read-only значения getprop для vendor.mtk.mjc, persist.vendor.mtk.mjc, ro.vendor.mtk.mjc и все свойства с mjc, motion, pq, picture, display. Сопоставить с vendor_property_contexts, если файл доступен на этом устройстве. Значения не менять.
2. Прочитать списки и атрибуты /sys/class/scaler/scaler, /sys/class/mik/mik!video, /sys/class/video4linux и Mstar-localdimming.0; определить реальный driver/symlink и читать только существующие узлы.
3. Снять settings list system, settings list global, settings list secure и отфильтровать MJC/PQ/picture keys. Это read-only; никаких settings put.
4. Проверить пути APK для com.smartdevice.livetv, com.android.tv.settings, com.mediatek.tvinput и com.mediatek.tv.agent, чтобы определить, какая программа реально содержит TV picture UI. Выяснить, какому приложению принадлежат строки MJC.
5. Исправить/разделить извлечение бинарников и анализ локальных файлов. Приоритет: libutopia.so, libOMX.MStar.so, kdrv_xc.ko, kdrv_alg.ko, mstar.hardware.mmdisp@1.0-impl.so, vendor.mediatek.tv.mtktvapi@1.0.so, vendor.mediatek.tv.mtktvfactory@1.0.so и custom API библиотеки.
6. Найти экспортируемые символы, строки MJC/Motion/Judder/Deblur/Dejudder и связи функций UI → HIDL/Utopia → XC/PQ. До идентификации метода не вызывать setter/транзакции, не выполнять ioctl и не писать в sysfs/NVRAM.
7. Только после определения корректного API спланировать отдельный тест с видео и HDMI. Проверить частоту источника и реального выхода раздельно; не использовать Android SurfaceFlinger FPS как единственное доказательство MEMC.

**Безопасность:** все проверки этого этапа остаются read-only. Не трогать Factory Menu/PQ COM, NVRAM, неизвестные ioctl, register access или firmware. Никакие команды включения MJC пока не предлагаются.

## 26. Проверка FRC-R2 в открытом исходном коде именно M7332

Проверены SoC-specific исходники TCLOpenSource/mt9221, revision 098aa173622fa59a5531b9b01d8f9fc3b0e539f8:

- drivers/mstar2/hal/m7332/r2/mhal_r2.c
- drivers/mstar2/hal/m7332/r2/mhal_r2_reg.h
- drivers/mstar2/hal/m7332/mbx/mhal_mbx_interrupt_reg.h
- drivers/mstar2/hal/m7332/mbx/mhal_mbx_interrupt.c
- drivers/mstar2/hal/m7332/mbx/mhal_mbx.c
- drivers/mstar2/drv/mbx/mdrv_mbx.c
- drivers/mstar2/drv/mbx/mdrv_mbx.h

### 26.1. FRC mailbox присутствует, но не доказывает интерполяцию

В M7332 HAL описан mailbox между Host0 и frc_r2 (Host1): FRC interrupt registers, FRC CPU interrupt registers и роль E_MBX_ROLE_FRC / E_MBX_CPU_R2FRC. В общем mailbox-драйвере предусмотрены отдельная отправка сообщений в роль FRC, обработка FRC IRQ и отображение FRC register aperture при CONFIG_MP_PLATFORM_FRC_MAPPING.

Это доказывает, что в открытом дереве есть инфраструктура обмена сообщениями с FRC-R2. Само наличие этой инфраструктуры не доказывает, что FRC-R2 является MEMC-движком конкретного телевизора, что соответствующая опция включена в его сборке или что этот блок генерирует промежуточные кадры.

### 26.2. Критическое ограничение: R2 HAL M7332 прямо сообщает «Chip not support»

В drivers/mstar2/hal/m7332/r2/mhal_r2.c функции MHal_FRC_R2_Disable(void) и MHal_FRC_R2_Enable(U32 u32Addr) содержат только вызов MHAL_R2_DEBUG("Chip not support.\n").

Следовательно, открытая SoC-specific реализация M7332 не предоставляет рабочего метода запуска/остановки FRC-R2: эти методы являются заглушками. Это сильное отрицательное свидетельство именно против попытки включать MEMC через FRC-R2 API. Нельзя вызывать generic mailbox-команды или писать в регистры на основании одного наличия FRC mailbox.

### 26.3. Что этот результат НЕ исключает

Заглушка FRC-R2 не доказывает отсутствие любого motion processing на M7332. MJC может быть реализован другим путём в XC/PQ/scaler/TV stack, например через kdrv_xc, kdrv_alg, Utopia или закрытый vendor TV API. В доступных проверенных исходниках точный MJC setter, его параметры и соответствие аппаратному ME/MC пока не установлены.

### 26.4. Чужой пример MEMC не переносить на TESLA

В открытом дереве другого SoC TCLOpenSource/mt9653 найден отдельный DRM FRC/MEMC implementation (mtk_tv_drm_video_frc.c) с pqu_send_cmd, MEMC modes и уровнями. Это полезно только как пример архитектуры на другом поколении/SoC. Его command IDs, структуры, firmware mailbox и режимы нельзя применять к M7332/S906 без независимого подтверждения совместимости.

## 27. Решение по активации и безопасный следующий шаг

1. Не использовать FRC-R2 Enable/Disable, generic FRC mailbox, произвольные register writes, неизвестные ioctl, sysfs/NVRAM или команды из MT9653.
2. Подтверждённый на TESLA ключ меню tv_picture_advanced_video_MJC остаётся наиболее прямой доступной точкой входа. В первую очередь проверять наличие MJC в штатном TV Picture / Advanced Video UI при обычном режиме изображения. Если пункт отображается, менять его только штатным меню телевизора и проверять, меняется ли визуальное поведение; Game/PC/ALLM режимы могут ограничивать обработку движения.
3. Для программной активации сначала требуется найти реальную цепочку TV Settings UI → vendor HIDL/Utopia setter → XC/PQ. Сейчас конкретный setter на M7332 не найден. Поэтому безопасной и подтверждённой ADB-команды активации пока нет.
4. Приоритет дальнейшего реверс-инжиниринга — строки и символы kdrv_xc.ko, kdrv_alg.ko, libutopia.so, vendor.mediatek.tv.mtktvapi@1.0.so, vendor.mediatek.tv.mtktvfactory@1.0.so, custom TV API библиотеки и APK штатных TV Settings/Live TV. Искать MJC effect, motion/judder, deblur/dejudder, PQ/XC setters и вызовы из приложения настроек. Только после установления точной сигнатуры и диапазона параметров рассматривать ограниченный тест.
5. Никаких команд активации не выполнять до идентификации API: неизвестный mailbox или register write способен зависить видеотракт, вывести изображение из строя или вызвать нестабильность.

**Итог на текущем уровне доказательств:** MJC-пункт конфигурации на TESLA подтверждён; общий FRC-R2 mailbox в открытом M7332 BSP обнаружен; но FRC-R2 enable/disable для M7332 — заглушки «Chip not support». Полноценная аппаратная MJC-интерполяция через отдельный XC/PQ путь остаётся возможной, но ещё не доказана, а рабочий setter не найден.


## 28. Адресное исследование цепочки MJC → TV Settings → HIDL/Utopia → XC/PQ (2026-11-29)

### 28.1. Повторная проверка семантики MJC на независимом дампе

В публичном дампе Xiaomi Mi TV A2 / Tarzan (платформа M7632, не M7332) в `vendor/etc/tv-settings-configs.xml` обнаружен тот же ключ `tv_picture_advanced_video_MJC` внутри `advanced_video`; в профиле Funai есть отдельный пункт `MJC` рядом с `Effect`. Это подтверждает, что ключ используется MediaTek TV Settings framework и является отдельной настройкой раздела улучшения видео. Однако файл не раскрывает её backend или способ генерации кадров.

В том же чужом дампе `vendor/etc/selinux/vendor_property_contexts` есть запись `vendor.mtk.mjc`. Это только SELinux property context: он разрешает/классифицирует свойство, но не доказывает, что свойство читается кодом или включает MEMC. Платформа — M7632; переносить наличие/значение property на M7332 нельзя.

Источники:
- https://github.com/andreock/mi_tv_a2_tarzan/blob/1308d69c82b7e00a78616c3da2617d3036a63d40/firmware_dump/vendor/etc/tv-settings-configs.xml
- https://github.com/andreock/mi_tv_a2_tarzan/blob/1308d69c82b7e00a78616c3da2617d3036a63d40/firmware_dump/vendor/etc/selinux/vendor_property_contexts

### 28.2. Что уже известно именно о TESLA M7332

- `tv_picture_advanced_video_MJC` действительно присутствует в локальном `/vendor/etc/tv-settings-configs.xml`, профиль `customer=mtk`, раздел `advanced_video`.
- В профиле `customer=funai` присутствует UI-пункт `MJC` рядом с `Effect`.
- `utopia.conf` включает `MODULE_XC=1`, `MODULE_PQ=1`, `MODULE_MVOP=1`, `MODULE_VDEC_EX=1`.
- Загружены `kdrv_xc`, `kdrv_alg`, `utpa2k`; запущены MediaTek TV API / Factory / MTAL / RM services и MStar MMDISP service.
- В init configuration указана загрузка `kdrv_xc.ko`; это связывает XC-драйвер с реальной инициализацией TV stack.
- В VINTF нет отдельного HAL с именем MJC/MEMC. Возможный метод управления может быть частью общего TV Display/Config/Custom API или закрытого Utopia API.
- В открытом SoC-specific M7332 BSP реализация FRC-R2 Enable/Disable — заглушки `Chip not support`; этот маршрут для включения MEMC исключён из безопасных кандидатов.

### 28.3. Новая гипотеза и ограничения

Проверить, используется ли на M7332 property `vendor.mtk.mjc`, но только чтением `getprop` и проверкой локального `vendor_property_contexts`. Нельзя создавать/менять это свойство на основании чужого M7632 дампа. Также нужно найти, как штатный Android TV Settings формирует MJC preference и какой TV API получает значение. Совпадение XML-ключа само по себе не раскрывает тип значения, default, enum, setter, разрешения доступа или область действия (встроенное видео / HDMI).

### 28.4. Исправленный адресный сборщик

Создан `MEMC/collect_mjc_xc_pq_probe.ps1`. Он выполняет адресный read-only сбор:
- значения MJC/PQ/motion system properties и property contexts;
- только чтение списков Android Settings system/global/secure;
- пути APK штатных TV Settings / Live TV / TV Input;
- TV HIDL services, XC/MiK/video sysfs metadata;
- бинарные копии Utopia, OMX MStar, XC/ALG kernel modules, MMDISP, TV API/Factory/custom API и APK штатных приложений;
- извлечение ASCII/UTF-16 строк из локальных копий с сохранением совпадений и SHA256.

Сборщик сохраняет отчёт и ZIP на ПК. Он не выполняет `settings put`, `setprop`, `service call`, ioctl, root, sysfs/NVRAM writes, Factory Menu, adb push или flashing. Pull-файлы нужны для анализа на ПК; они не устанавливаются на телевизор.

Запуск из PowerShell:
```powershell
adb connect 192.168.1.102:5555
powershell -NoProfile -ExecutionPolicy Bypass -File .\MEMC\collect_mjc_xc_pq_probe.ps1 -Serial 192.168.1.102:5555
```

### 28.5. Критерий перехода к включению

Не вызывать неизвестный property setter, HIDL transaction, ioctl или регистр. Следующий проверяемый результат должен связать UI preference с конкретным методом TV API/Utopia/XC/PQ и допустимыми значениями. Только после этого возможен ограниченный toggle test. Даже обнаружение `vendor.mtk.mjc` на TESLA будет лишь промежуточным результатом, пока не найден consumer этого property и не подтверждена связь с ME/MC interpolation.

**Текущий вердикт:** сильная и конкретная точка входа для дальнейшего реверс-инжиниринга найдена — MJC preference в штатном TV Settings и связанный XC/PQ stack. Подтверждённой безопасной ADB-команды активации пока нет; утверждать, что MEMC уже включён или что он выдаёт промежуточные кадры, нельзя.


## 29. Наблюдение из сервисного меню: строка «MEMC LD LED run OFF» (2026-11-29)

Пользователь сообщил, что в сервисном меню TESLA 55S906BUS присутствует строка/графа с текстом:

`MEMC LD LED run OFF`

Это новое прямое наблюдение на самом экземпляре телевизора. Оно повышает приоритет исследования MJC/MEMC-пути: теперь MEMC упоминается не только в vendor-настройках и исследовательских материалах по платформе, но и в интерфейсе сервисного меню этого телевизора.

### Что можно и нельзя заключить

- Наличие надписи подтверждено сообщением пользователя, но пока нет фотографии/скриншота, координат строки, названия страницы, соседних полей и точной структуры элемента.
- Нельзя пока уверенно определить, является ли `OFF` текущим значением параметра `MEMC`, общим статусом строки `MEMC LD LED run`, статусом тестовой процедуры или состоянием одного из соседних блоков.
- `LD` может обозначать Local Dimming в телевизионной терминологии, но конкретное значение сокращения в этом меню пока не подтверждено.
- Эта строка сама по себе не доказывает, что M7332 реально содержит доступный ME/MC-интерполятор, что он поддерживает активный firmware path, или что переключение `OFF` в `ON` является безопасным и включает генерацию промежуточных кадров.
- Не менять этот пункт, не нажимать Apply/Save и не переключать соседние поля до идентификации меню и назначения элемента. Неверная запись заводских параметров может нарушить работу обработки изображения/подсветки или калибровки.

### Дальнейший адресный шаг

1. Идентифицировать по фото точную страницу/строку и соседние элементы меню, понять, это toggle, read-only state или режим проверки.
2. Сопоставить UI-поле с локальной реализацией TV Settings и сервисами MTK TV API / Factory / Custom API, а также с Utopia XC/PQ.
3. Использовать новый скрипт `MEMC/collect_mjc_xc_pq_probe.ps1` для локального поиска фактических строк и ссылок в штатных APK, библиотеках и драйверах.
4. Прежде чем обсуждать изменение значения, подтвердить backend setter, допустимые значения, применимость к M7332 и последствия для разных входов (встроенный плеер и HDMI).

**Текущий статус:** наблюдение «MEMC LD LED run OFF» — важнейшая новая зацепка; функциональная семантика строки ещё не установлена. Безопасного подтверждённого способа активации пока нет.


## 30. Разбор полного DEEP READ-ONLY аудита M7332 (2026-11-29)

Источник: пользователь передал полный файл `TESLA 55S906BUS / MStar M7332 - DEEP READ-ONLY PQ/MEMC AUDIT`, сбор около 04:44:59 +05:00. Проверяемая платформа: Tesla S906 / SW4H / M7332, Android 10, fingerprint `Tesla/SW4H_Tesla/SW4H:10/QTG3.200617.002/20220523:user/release-keys`.

### 30.1. Подтверждённые точки входа MJC/PQ

- `/vendor/etc/tv-settings-configs.xml`: профиль `customer="mtk"`, раздел `advanced_video` содержит `tv_picture_advanced_video_MJC`. В отдельном профиле `customer="funai"` есть UI пункт `MJC`. Это доказывает наличие MJC preference в штатной конфигурации Settings, но не доказывает, что текущая модель/панель разрешает эту функцию.
- `/vendor/etc/utopia.conf`: `MODULE_XC=1`, `MODULE_PQ=1`, `MODULE_MVOP=1`, `MODULE_VDEC_EX=1`; также перечислены DIP/ACE/DLC и другие TV-модули.
- `/proc/modules`: загружены `kdrv_xc`, `kdrv_alg`, `mdrv_ldm`, `utpa2k`, `mik`, `mstar_fbdev_mi`, `dtv_driver`. `kdrv_xc` имеет зависимости от `mdrv_ldm`, `utpa2k`, `kdrv_dolby_vision`, `kdrv_alg`.
- Init-конфигурация загружает `/vendor/lib/modules/kdrv_xc.ko` и `xcker.ko`. Работают MStar MMDISP и MediaTek TV API / Factory / MTAL / RM HAL processes.
- Найдены `libutopia.so`, `libOMX.MStar.so`, MStar MMDISP implementation и MediaTek TV API/Factory/custom API библиотеки; найдены `fwVPU.bin` и `fwVPU_VLC.bin`.
- В kernel thread inventory есть `DISP_PQ_Delay_M`, `DMS_SetMVOP`, `XC_MMA_CONTROL`, `VDEC_EX_Task`, `VDEC_CALLBACK_T`, `Trick_Bob_Main`, `Trick_Bob_Sub`. Это показывает активные display/PQ, scaler/MVOP и decode subsystems. Названия потоков не являются доказательством MEMC: `Trick_Bob` нельзя приравнивать к motion-compensated interpolation.
- VINTF содержит общие MTK TV API / Factory / Custom / MTAL / RM и MStar MMDISP interfaces, но не отдельный HAL с именем MJC/MEMC. Setter может находиться внутри общего TV Display/Config/Custom API или Utopia.
- В конфигурации `VendorPlayer.cfg` перечислены `libmtkcmpb.so` и `libmtkstrm_player.so`; сами имена и комментарии о player plugins не устанавливают связь с MEMC.
- В Android property inventory не найдено отдельного значения MJC/MEMC/motion; это не исключает приватный HAL/Utopia путь или свойство с другим именем.

### 30.2. Почему текущий отчёт не подтверждает активную интерполяцию кадров

- Android Display Manager показывает только 1920x1080 @ 60 Hz. MStar HAL dump отдельно показывает timing/panel 3840x2160 и масштабирование OSD 1920x1080 -> 3840x2160. Это не доказательство 120 Hz панели или включённого MEMC.
- SurfaceFlinger был снят с Home screen, не под активным видеороликом. В нём `Smart 90 for video detection: off`, `Smart video mode: off`, refresh 60 Hz. Эти поля не доказывают и не опровергают MJC во время воспроизведения.
- Media metrics подтверждает использование ViMu кодека `OMX.MS.AVC.Decoder` для AVC 1920x1080. Это vendor hardware decode, не frame interpolation.
- Codec XML содержит MStar AVC/HEVC/VP9/AV1 decoder entries и performance limits. Декодирование и измеренная производительность не равны ME/MC-построению промежуточных кадров.
- SurfaceFlinger missed-frame counters накоплены на протяжении работы системы; это не измерение задержек конкретного ролика.
- `dumpsys media.codec` вернул `Can't find service`, хотя процесс `media.codec` виден в `ps -A`; данная ошибка не означает отсутствия codec daemon.
- `/sys/class/scaler/scaler`, `/sys/class/mik/mik!video`, framebuffer и local dimming platform nodes найдены, но текущий аудит не извлёк их управляющие атрибуты.
- Все прежние локальные string-scan записи в отчёте содержат `[SCAN ERROR]` одновременно с сообщением adb pull об успешной передаче файла. Это не достоверное отсутствие совпадений, а ошибка самого этапа сканирования/обработки stdout. Результаты scan пока не использовать как отрицательное доказательство.

### 30.3. Важное различие названий

`tv_picture_advanced_video_MJC` — штатный UI preference идентификатор. Надпись `MEMC LD LED run OFF` в сервисном меню — отдельное пользовательское наблюдение. Пока не установлена связь между этими двумя сущностями. Не считать, что `OFF` у сервисной строки равен значению preference MJC или общему MEMC enable.

### 30.4. Следующий исследовательский шаг

Приоритет — провести адресный read-only probe из `MEMC/collect_mjc_xc_pq_probe.ps1` и исследовать строки штатных TV Settings APK, TV API/Factory/Custom API, MMDISP, Utopia и XC/PQ libraries. Пробник читает свойства, Android Settings lists, service inventories, sysfs metadata, копирует отдельные бинарники на ПК и извлекает ASCII/UTF-16 строки с SHA256. Он не изменяет TV: никаких `settings put`, `setprop`, `service call`, ioctl, sysfs/NVRAM writes, root или flash.

---

## 31. Проверка M7332 FRC-R2 пути в открытом BSP (2026-11-29)

Проверен исходный код именно каталога `drivers/mstar2/hal/m7332/r2/` в репозитории `TCLOpenSource/mt9221`, commit `098aa173622fa59a5531b9b01d8f9fc3b0e539f8`.

Файл `mhal_r2.c` содержит реализации:
```c
#if defined(CONFIG_MSTAR_FRC_R2)
void MHal_FRC_R2_Disable(void)
{
    MHAL_R2_DEBUG("Chip not support.\\n");
}
void MHal_FRC_R2_Enable(U32 u32Addr)
{
    MHAL_R2_DEBUG("Chip not support.\\n");
}
#endif
```

То есть FRC-R2 Enable/Disable путь для M7332 в этом открытом BSP является заглушкой: при вызове он только пишет `Chip not support.` и не выполняет аппаратную настройку. `mhal_r2.h` только объявляет эти методы, а `mhal_r2_reg.h` добавляет базовый адрес FRC при включённом `CONFIG_MSTAR_FRC_R2`/platform mapping; это не отменяет заглушку в реализации.

Исходники:
- https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/hal/m7332/r2/mhal_r2.c
- https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/hal/m7332/r2/mhal_r2.h
- https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/hal/m7332/r2/mhal_r2_reg.h

**Ограничение вывода:** это исключает только данный публичный FRC-R2 путь как готовый механизм включения MEMC. Это не доказывает, что MJC не реализован отдельно внутри закрытого MStar XC/PQ/Utopia/MediaTek TV stack. Не пытаться «разблокировать» R2 простым включением CONFIG или записью FRC-регистров.

---

## 32. Текущая задача: разобраться с заблокированной строкой сервисного меню

Пользователь уточнил, что строка сервисного меню `MEMC LD LED run OFF` не переключается на `ON`, и отдельно потребовал именно разблокировать её.

Цель следующего этапа — не подменить надпись и не принудительно записать неизвестный параметр, а найти причину блокировки и установить, относится ли строка к:
1. реальному MEMC/MJC enable;
2. диагностической команде/статусу `run`;
3. LED/Local Dimming test path;
4. полю, которое блокируется по chassis/panel/project ID или отсутствию аппаратного feature flag.

Нельзя пока заявлять, что строка является переключателем frame interpolation. Нужна идентификация страницы меню, соседних пунктов и реального setter/backend в штатных APK/HAL. До установления этого не менять NVRAM/PQ data, service menu values, sysfs, vendor properties или регистры. Следующая безопасная точка исследования — targeted MJC probe и анализ локально извлечённых строк/метаданных; после этого можно выяснить, где и почему UI блокирует пункт.


---

## 33. Результаты адресного MJC/XC/PQ probe на TESLA S906 (2026-11-29)

Файл-источник: `MEMC/MJC_PROBE_COMPACT.txt`, получен с устройства SW4H / M7332.

### Подтверждено дампом

1. В Android Settings database присутствуют:
   - `tv_picture_advance_video_mjc_effect=0`
   - `tv_picture_video_mjc_demo_partition=0`

   Это реальные сохранённые ключи MJC-related Settings. Значение `mjc_effect=0` означает, что в базе сейчас сохранён ноль. Пока не доказано, что этот ключ управляет физическим MEMC engine, что его можно изменить штатным UI на этой модели или что значение не используется только как настройка эффекта/демо.

2. В `/vendor/etc/tv-settings-configs.xml` найдены ключ `tv_picture_advanced_video_MJC` (строка 97) и элемент `<pref>MJC</pref>` (строка 386). Это подтверждает наличие MJC preference/config entry, но не доказывает активную интерполяцию или доступность пункта для текущего customer/project profile.

3. В HIDL/VINTF обнаружены общие интерфейсы:
   - `IMtkTvApiConfig`
   - `IMtkTvFApiDisplay`
   - `IMtkTvFApiDisplayTest`
   - `IMtkTvApiCustom`
   - `IMmDisp`

   Процессы `mstar.hardware.mmdisp@1.0-service`, `vendor.mediatek.tv.mtktvapi@1.0-service` и `vendor.mediatek.tv.mtktvfactory@1.0-service` активны. Отдельный MJC/MEMC HAL в списке не показан. `IMtkTvFApiDisplayTest` — обоснованное направление для исследования сервисного пункта, но название интерфейса не раскрывает смысл команды `MEMC LD LED run`.

4. Инвентаризация обнаружила `/vendor/lib/modules/kdrv_xc.ko`. Его получение через `adb pull` не удалось по всем проверенным путям. Следовательно, модуль существует по крайней мере в файловой инвентаризации, но его бинарное содержимое пока не исследовано. Не записывать это как отсутствие XC-драйвера.

5. В строках `libutopia.so` присутствуют экспортированные API семейства `MApi_XC_ACE_*`, в том числе `MApi_XC_ACE_DNR_GetMotion`, `MApi_XC_ACE_DNR_Init_Motion`, `MApi_XC_ACE_SendPQCmd` и `MApi_XC_ACE_ReadPQCmdValue`. Первые относятся к ACE/DNR motion/noise-reduction обработке; generic PQ command APIs не являются доказанным MEMC setter. Не вызывать их с неизвестными аргументами.

### Что пока не установлено

- Нет доказанного вызова, который включает motion-estimation / motion-compensation блок.
- Не установлено, что `tv_picture_advance_video_mjc_effect` непосредственно связан с Factory Menu строкой.
- Не установлено, означает ли `LD` local dimming, и является ли `run led` тестовой командой/LED-статусом, а не MEMC enable.
- Краткий файл `MJC_PROBE_COMPACT.txt` содержит только первые 300 совпадающих строк отчёта; его широкий фильтр преимущественно вывел XC/ACE символы из Utopia. Отсутствие MEMC-строк в этом ограниченном фрагменте не является отрицательным доказательством по всем APK/библиотекам.
- Четыре попытки `adb pull` для `kdrv_xc.ko`/`kdrv_alg.ko` завершились ошибкой; причина (путь, права или SELinux) не подтверждена stderr-анализом.

### Следующий безопасный этап

1. Сопоставить `tv_picture_advance_video_mjc_effect` и `tv_picture_video_mjc_demo_partition` с ресурсами/обработчиками штатного `TvSettingsPlus.apk` и TV Factory API; только читать ресурсы, strings, package metadata и интерфейсные декларации.
2. Выяснить имена и сигнатуры доступных методов `IMtkTvFApiDisplayTest` и `IMtkTvFApiDisplay` по установленным vendor interface declarations / соответствующим библиотекам. Не вызывать неизвестные методы и не посылать PQ COM-команды.
3. Отдельно идентифицировать страницу Factory Menu, сфотографировав всю страницу с пунктом `MEMC LD LED run OFF` и соседними строками.
4. До появления документированного setter и подтверждённого назначения пункта не менять Android settings, system properties, Factory values, sysfs, PQ/NVRAM или регистры.

**Текущий вывод:** прошивка содержит MJC-related preference keys и общий заводской DisplayTest API. Это более конкретная зацепка для поиска обработчика, чем ранее имевшиеся общие признаки XC/PQ, но аппаратный MEMC backend и безопасный setter пока не подтверждены.


---

## 34. Сопоставление MJC key с MTK TV middleware (2026-11-29)

В публичном проекте YiHoooong/Mimonitor_Toolbox найдено явное сопоставление того же ключа:
- `tv_picture_advance_video_mjc_effect` объявлен как `MEMC_SETTINGS_KEY` / `primarySettingKey`;
- JNI/backend key указан как `g_video__vid_mjc_effect`;
- соседний ключ `tv_picture_video_mjc_demo_partition` в стороннем дампе описан как переключатель split-screen демонстрации MJC.

Источники:
- https://github.com/YiHoooong/Mimonitor_Toolbox/blob/96b9724a97d848df4f3c43619e21557d8aeb3f37/macos/Sources/MimonitorPresetCore/MemcSupport.swift
- https://github.com/YiHoooong/Mimonitor_Toolbox/blob/96b9724a97d848df4f3c43619e21557d8aeb3f37/tools/mtk_direct/MtkDirectTool.java
- https://github.com/d2e/my-wifi-docs/blob/f9033cd3c007d8b9a9fb2f5f65ca822c30d3dce8/mitv_hidden_services_and_hardware_matrix.md

**Оценка применимости:** это важное подтверждение семантики имени `tv_picture_advance_video_mjc_effect` в MTK Android TV middleware; теперь его можно считать сильным кандидатом на пользовательский MJC/MEMC level key, а не просто случайной preference. Но сторонний проект не является прошивкой TESLA и использует собственную схему JNI/settings; нельзя переносить на TESLA значения picture-mode enum, списки ограничений, game MEMC keys, JNI calls или sequence записи без подтверждения ABI/версии. Для TESLA пока наблюдалось только сохранённое значение `0`; работа аппаратного MEMC engine не проверена.

**Разделение двух объектов:** ключ `tv_picture_advance_video_mjc_effect` — кандидат на обычную настройку MJC/MEMC эффекта. Строка Factory Menu `MEMC LD LED run OFF` остаётся отдельным неидентифицированным пунктом; найденное соответствие не доказывает, что это один и тот же переключатель. Интерфейс `IMtkTvFApiDisplayTest` подтверждён как factory display-test service, но его методы по открытым декларациям пока не восстановлены.

Следующий безопасный шаг — только read-only запросить отдельно в namespaces system/global/secure значения `tv_picture_advance_video_mjc_effect` и `tv_picture_video_mjc_demo_partition`, затем исследовать Java/native wrapper установленной версии без вызова setters. Не менять значения и не вызывать `g_video__vid_mjc_effect` до подтверждения сигнатуры и цепочки TV Settings → TVNative.

## 35. Углублённая проверка FRC-R2 и открытого M7332 BSP (2026-11-29)

Проверен не только HAL-файл M7332, но и общий R2 driver path в публичной ветке `TCLOpenSource/mt9221`, commit `098aa173622fa59a5531b9b01d8f9fc3b0e539f8`.

### 35.1. Два compile-time флага по умолчанию выключены

В `drivers/mstar2/drv/r2/Kconfig`:
- `MSTAR_R2` — `default n`;
- вложенный `MSTAR_FRC_R2` — также `default n`.

Это означает, что generic R2 driver не включается конфигурацией по умолчанию этого открытого BSP. Фактический `.config` приватной сборки TESLA не получен, поэтому нельзя утверждать, что этот флаг выключен именно в установленном firmware kernel.

### 35.2. Что делает generic driver, если FRC-R2 включён

В `drivers/mstar2/drv/r2/mdrv_r2.c` есть 1 MiB буфер для firmware `_pFRC_R2_BIN`, структура FRC-R2 info и boot argument `FRC_R2_INFO`. При enable flag драйвер пытается найти раздел `frc`, скопировать его в локальный буфер и при resume вызывает `MHal_FRC_R2_Enable(physical_address)`. Это загрузка/запуск отдельного R2 firmware image, а не Android MJC setting.

### 35.3. Для M7332 последний HAL вызов не включает hardware

В `drivers/mstar2/hal/m7332/r2/mhal_r2.c` функции `MHal_FRC_R2_Enable/Disable` при `CONFIG_MSTAR_FRC_R2` содержат только `MHAL_R2_DEBUG("Chip not support.\n")`. Нет записи в FRC registers, настройки clock или запуска R2 core. Следовательно, даже если generic driver на этой платформе был бы скомпилирован и прочитал boot arg/firmware partition, этот публичный M7332 HAL не даёт ему реального start/stop backend.

Для сравнения, в соседних SoC implementation, например `m7642/r2/mhal_r2.c` и `m7622/r2/mhal_r2.c`, тот же API содержит реальные операции с FRC registers и clock. Эти register sequences относятся к другим SoC и не должны переноситься на M7332.

### 35.4. В открытом дереве нет исходников XC/PQ video implementation

Полный recursive tree публичного BSP содержит каталог `drivers/mstar2/drv/xc/`, но в нём обнаружен только `Kconfig`, без `.c/.h` реализации XC/PQ. В Kconfig есть символ `MSTAR_FRC_SOFTWARE_TOGGLE` (`default n`), но в индексируемой части этого репозитория не найден соответствующий код обработчика. В самой TESLA при этом реально загружен закрытый бинарный `kdrv_xc.ko`, и имеются Utopia/PQ библиотеки. Значит, открытый BSP помогает отсечь R2-вариант, но не раскрывает закрытый XC/MJC путь.

### 35.5. Вывод

- FRC-R2 generic driver в открытом BSP отключён по умолчанию;
- M7332-specific FRC-R2 HAL — заглушка `Chip not support`;
- это сильное исключение конкретного R2 route для данной SoC-ветки;
- оно **не доказывает отсутствие отдельной MJC реализации в закрытых `kdrv_xc` / `kdrv_alg` / Utopia / Factory TV stack**;
- не включать CONFIG, bootargs `FRC_R2_INFO`, partition `frc` или регистры вручную.

Источники:
- https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/drv/r2/Kconfig
- https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/drv/r2/mdrv_r2.c
- https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/hal/m7332/r2/mhal_r2.c
- https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/drv/xc/Kconfig
- Сравнение только для понимания различий SoC (не переносить регистры): `hal/m7642/r2/mhal_r2.c`, `hal/m7622/r2/mhal_r2.c` в той же ветке.
## 36. Полный разбор дополнительных MEMC/FRC exports в libutopia.so (2026-11-29)

Успешно прочитан полный 3.9-МБ blob `MEMC/001_libutopia.so.matches.txt` через GitHub blob API. В дампе найден новый набор MEMC-aware FRC/PQ symbols:
- `MDrv_FRC_IsByPass_MEMC` — кандидат на bypass-state getter; сигнатура/return semantics/call sites не восстановлены.
- `MDrv_FRC_ByPass_Enable` — потенциальная функция изменения bypass; не вызывать. Bypass не равно MEMC enable.
- `MDrv_FRC_Init`, `MDrv_FRC_IPM_Init`, `MDrv_FRC_OPM_Init`, `MDrv_FRC_SetMemoryAddress`, `MDrv_FRC_UpdateMDE` — инфраструктура FRC/frame buffer/output pipeline.
- `MDrv_PQ_GetDelayTimeByMemc` / `_U2` — MEMC-aware PQ delay getter.
- `MDrv_PQ_SetFastPlaybyMemcDbg`, `_u16PQProcfsFastPlayByMemc` — debug/fast-play interface.
- `MDrv_PNL_Is_SupportFRC` — panel FRC support check, не доказанный MEMC capability flag.
- `MDrv_PQ_ChangeMemConfigFor3D` — 3D memory config, не MEMC setter.

Найдены строки `MEMC_FIRSTFRAMEOUT`, `MemcPerFrame`, `pFRCInfo->u32FRC_MEMC_MemAddr`, `pFRCInfo->u32FRC_MEMC_Memsize`, `XC_PQ_FRC_MEMC_BYPASS_RW_DIFF_COUNT` и `Memcdelay:MEMC_FIRSTFRAMEOUT`. Они показывают, что библиотека содержит MEMC-specific delay/buffer/bypass bookkeeping. Это существенно усиливает наличие MEMC-aware software path в общей библиотеке, но не доказывает, что ME/MC hardware path поддерживается и включён на Tesla M7332/9K53G.

Ложные совпадения отделены: ACE/DNR motion — шумоподавление, MADi motion — motion-adaptive deinterlacing, HVD slow motion — codec trick-play, VDEC/FRC functions — frame timing/rate control. Ни одно из них нельзя автоматически считать MEMC.

Полный разбор и список следующего статического анализа: [LIBUTOPIA_FULL_SYMBOL_REVIEW_RU.md](LIBUTOPIA_FULL_SYMBOL_REVIEW_RU.md). Анализатор расширен новыми symbol targets: [analyze_utopia_memc.py](analyze_utopia_memc.py).
## 37. MJC UI и OEM PictureManager/Factory bridge подтверждены в установленных APK dumps (2026-11-29)

Проверены полные printable-string dumps трёх файлов, сохранённых в корне репозитория:
- `013_TvSettingsPlus.apk.matches.txt` — 6 105 393 байта;
- `014_OceanusLiveTv.apk.matches.txt` — 16 185 988 байт;
- `015_MtkTvInput.apk.matches.txt` — 1 150 725 байт.

### 37.1. Штатный MJC settings fragment

В TvSettingsPlus найдены `MJCActivity`, `MJCFragment`, `MJCActivity$SettingsFragment`, `MenuMjcDemoDialog`, preferences `AdvanceVideoMJCPref`, `AdvanceVideoMJCEffectPref`, `AdvanceVideoMJCDemoPref`, `AdvanceVideoMJCDemoPartitionPref`, resource files `partner_mjc.xml` и `partner_menu_mjc_demo.xml`. То есть MJC UI-код реально включён в эту сборку Settings. Его видимость на конкретной панели/board может быть ограничена runtime profile.

### 37.2. Native config IDs

Найдены идентификаторы `CFG_VIDEO_VID_MJC_DEMO`, `CFG_VIDEO_VID_MJC_DEMO_STATUS`, `CFG_VIDEO_VID_MJC_EFFECT`, `CFG_VIDEO_VID_MJC_FUNC`, `CFG_VIDEO_VID_MJC_MODE`, а также native keys `g_video__vid_mjc_demo`, `g_video__vid_mjc_effect`, `g_video__vid_mjc_func`, `g_video__vid_mjc_mode`, `g_video__vid_mjc_status`. Новая версия read-only collector запрашивает значения этих ключей через `TVNative` getter.

### 37.3. OEM MEMC enum / FRC model / feature gate

В APK strings присутствуют `E_MTK_FAPI_DISP_MEMC_LEVEL_OFF/LOW/MID/HIGH`, `EnumMemcLevel`, `E_MTK_FAPI_DISP_PICTURE_PARAM_TYPE_MEMC_LEVEL`, `MtkTvFApiDisplayWrapper`, callback `getFrcDeviceInfoCb`, `MtkTvFApiDispExtFrcDeviceInfo`, HIDL type `vendor.mediatek.tv.mtktvfactory.V1_0.MtkTvFApiDispExtFrcDeviceInfo`, `u32ExtFrcModel` и `E_MTK_FAPI_KEY_TYPE_SYS_BOARD_EXT_FRC_TYPE`.

Это указывает на OEM API модель уровней MEMC и board/external-FRC feature identification. В строках также найдены `MJC_EXT_TYPE== 6`, `getFrcflag`, `getFrcflag_native`, `getIsFrcEnable`, `hasMemc`, `getFrcConnectStatus`, `getFrcDeviceInfo`. Смысл точного `MJC_EXT_TYPE` числового значения пока не установлен; текст `== 6` фиксируется как diagnostic string, не как доказанный ID или enum mapping.

### 37.4. Oceanus PictureManager MJC API

В OceanusLiveTv присутствуют `TLOceanus.Tv.Service.PictureManager.PictureManager`, enum types `EN_MEMC_EFFECT_MODE` (`OFF`, `LOW`, `MIDDLE`, `HIGH`, `INVALID`) и `EN_MEMC_DEMO_PARTITION` (`NORMAL`, `DEBLUR_ONLY`, `FILE_ONLY`, `INVALID`), методы `getMemcEffectMode`, `setMemcEffect`, `getMemcDemoPartition`, `setMemcDemoPartition`, `getCurrentMemcEffect`, `getCurrentMemcDemoPartitionMode`, а также `transToMtkMemcEffectMode` / `transToSkyMemcEffectMode` и соответствующий demo partition mapping.

Это означает, что middleware содержит vendor-mapping MTK ↔ Skyworth для MJC. Но strings dump не раскрывает bodies/signatures/call sites и не доказывает, что API реально возвращает поддержку или что setters работают на конкретной Tesla. `setMemcEffect`/`setMemcDemoPartition` остаются изменяющими методами — не вызывать до подтверждения capability и ABI.

### 37.5. Новый helper в collector

`collect_mjc_native_backend_audit.ps1 -EnableNativeGetter` теперь делает metadata inspection классов `MtkTvFApiDisplay`, `MtkTvFApiDisplayWrapper`, `EnumMemcLevel`, `MtkTvFApiDispExtFrcDeviceInfo`, `MJCActivity`, `MJCFragment`, `MJCActivity$SettingsFragment`, `MenuMjcDemoDialog`, Oceanus `PictureManager` и его два enums, а также `TVNative`. Он печатает signatures методов и имена relevant fields/enum constants без создания display wrapper instance и без вызова MJC/FRC методов. Затем он вызывает только `TVNative.getConfigValue_native` / `getMinMaxConfigValue_native` для MJC/dejudder keys.

Встроенный Java helper повторно проверен локально: `javac -source 8 -target 8` успешно собрал класс, а `jar` сформировал исполняемый helper JAR. PowerShell script и runtime на Tesla ещё не выполнялись; classpath/SELinux/TVNative availability остаются непроверенными.

Подробный разбор: [INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md](INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md).
## 38. Дополнительные feature-gate identifiers из TvSettingsPlus

В полном dump `013_TvSettingsPlus.apk.matches.txt` обнаружены `isSupportMJC`, `DispoutConfig:m_u32SupportExtFrcType`, `$DispoutConfig:m_u32SupportExtFrcType`, `E_MTK_FAPI_KEY_TYPE_SYS_BOARD_EXT_FRC_TYPE`, а также `APP_CFG_CUST_CMD_VID_MJC_EFFECT_MMD`, `APP_CFG_CUST_CMD_VID_MJC_MODE_MMD`, `APP_CFG_CUST_CMD_VID_MJC_DEMO_MMD`, `MODE_BYPASS`, `UNDEFINE_MJC` и resources `mjc_left/mid/right`. Это указывает на отдельную поддержку/выбор display/FRC type для MJC UI. Значения и назначение этих custom IDs не восстановлены; не пробовать их через settings, generic PQ setter или Factory API.
## 39. Расширенный read-only runtime getter probe

Collector `-EnableNativeGetter` now includes exact whitelist of no-argument getters for `IMtkTvFApiDisplay` / wrapper, `Oceanus PictureManager`, MJC support fragment and `TVNative`: `getFrcConnectStatus`, `getFrcDeviceInfo`, `getFRCVersion`, `getFrcflag`, `getFrcflag_native`, `getIsFrcEnable`, `getMEMC`, `hasMemc`, `isSupportMJC`, `getMemcEffectMode`, `getMemcDemoPartition`, `getCurrentMemcEffect`, `getCurrentMemcDemoPartitionMode`. It tries a static zero-argument `getInstance()` only; skips getters requiring arguments/callbacks or instance availability. Returned DTO primitive/enum/string fields are reported, so `u32ExtFrcModel` may become visible. It also reflects `MtkTvFApiDisplayTypes$DispoutConfig` fields. No `set*`, HIDL setter, Utopia write or bypass call is made. Local Java helper compilation and JAR packaging succeeded; on-device runtime still pending.
## 40. Сопоставление Factory Menu пункта `MEMC LD run led` с родственным Skyworth (2026-11-29)

Найдено публичное обсуждение Skyworth G2A на 4PDA. Пользователь описывает ровно такую же строку Factory Menu: `MEMC LD run led`. В его случае переключение `Off → On` не добавляло плавности и не открывало новые пункты MEMC в обычном меню; после отключения питания статус возвращался в `Off`. В том же обсуждении автор упоминает, что официальное MEMC 120Hz, по его прочтению руководства, было доступно лишь для некоторых регионов.

Это важное наблюдение, но аппаратная конфигурация обсуждаемого Skyworth G2A другая: MT5891 и Android 7/8, а не TESLA MT9602/M7332 на Android 10. Поэтому оно не доказывает назначение поля в Tesla. Однако точное совпадение необычного текста меню и отсутствие эффекта в родственной OEM-среде подтверждают, что пункт `MEMC LD run led` нельзя считать доказанным переключателем motion interpolation. Возможны диагностический LED/run status или project/region-gated флаг. Эти толкования остаются гипотезами.

В связи с этим `MEMC LD run led` оставляем неизменным. Не выполняем `settings put`, Factory service setter, NVRAM/EEPROM update, UART/PQ COM, sysfs/ioctl и не пробуем региональный сброс/переключение по аналогии с чужой платформой.

Источник: https://4pda.to/forum/index.php?showtopic=917584&st=1120 (сообщение #1128 от 23.01.2019; Skyworth G2A thread, в шапке указана платформа MT5891 и Android 7/8).

---

## 2026-12-09 — Проверка возможности ROOT без ПК (Tesla S906 / SW4H_Tesla)

### Идентификация платформы
- Устройство: Tesla S906, product `SW4H_Tesla`, device `SW4H`.
- SoC/platform: MStar M7332.
- Android 10 / API 29.
- Build fingerprint: `SW/SW4_TG/SW4H:10/QTG3.200617.002/20220523:user/release-keys`.
- Kernel: `4.19.79+`, ARM64 (вывод uname показывал armv8l), сборка 31.05.2022.
- Android security patch: `2022-04-05`.
- Kernel compiler: Android clang 9.0.3.

### Подтверждённое состояние привилегий и загрузки
- Текущая ADB shell-сессия: `uid=2000(shell)`, SELinux context `u:r:shell:s0`.
- `su` и Magisk не найдены; `su -c id` завершился ошибкой `su: inaccessible or not found`.
- `ro.debuggable=0`, `ro.secure=1`, `ro.adb.secure=1`; `service.adb.root` пуст.
- SELinux: `Enforcing`.
- Boot state: `ro.boot.vbmeta.device_state=locked`, `ro.boot.verifiedbootstate=green`, `ro.boot.veritymode=enforcing`.
- AVB: `ro.boot.avb_version=1.1`, `ro.boot.vbmeta.avb_version=1.0`.
- `ro.oem_unlock_supported` пуст; `settings get global oem_unlock_allowed` вернул `null`.
- Проверка SUID в доступных каталогах не выявила подходящего SUID-бинарника; `run-as` не является setuid и не дал повышения привилегий.
- Прямое чтение разделов `MBOOT`, `boot`, `recovery`, `vbmeta` из shell завершилось `Permission denied`. Повторять эти попытки не требуется.

### Kernel config и доступ к устройствам
- `/proc/config.gz` читается.
- Подтверждены параметры: `CONFIG_SECCOMP=y`, `CONFIG_MODULES=y`, `CONFIG_OVERLAY_FS=y`.
- Эти параметры сами по себе НЕ дают root и не доказывают право shell загружать kernel modules.
- `/proc/sys/kernel/perf_event_paranoid` = `3`.
- `/proc/sys/kernel/unprivileged_userns_clone` недоступен/не найден; отсутствие строки в выборочном grep не считать доказательством отсутствия соответствующей опции.
- `/sys/kernel/security` существует, но пуст для текущего доступа; SELinux sysfs смонтирован, изменить политику shell не может.
- MStar-устройства `/dev/MBOOT` и `/dev/MPOOL` имеют права `crw------- root root`; доступ shell закрыт.
- Разделы расположены на `/dev/block/mmcblk0pN`; ключевые: `MBOOT=p1`, `MPOOL=p2`, `vbmeta=p3`, `recovery=p9`, `boot=p10`, `dtbo=p14`, `super=p32`, `userdata=p37`. Список разделов уже собран; повторять его сбор не нужно.

### Вывод на текущем этапе
- ROOT не получен.
- На основании собранных данных нельзя честно выдать рабочую однострочную команду повышения привилегий.
- `CONFIG_MODULES=y` и `CONFIG_OVERLAY_FS=y` не являются эксплойтами.
- Не применять наугад `su`, `adb root`, `setprop`, `insmod`, команды записи в MBOOT/boot/vbmeta или отключения SELinux.
- Не прошивать и не менять разделы без проверенного образа именно для Tesla S906 / SW4H и подтверждённого способа восстановления.

### Ограничения пользователя и дальнейший план
- Работа строго БЕЗ ПК: все дальнейшие пользовательские команды, если они действительно понадобятся, должны выполняться непосредственно в интерактивной shell-сессии телевизора; не давать инструкции для PowerShell/Windows/ПК и не добавлять префикс `adb` к командам внутри shell.
- Не повторять уже выполненные проверки и не трогать исправные компоненты.
- Следующий этап — исследовать доступные firmware-артефакты и MStar M7332 boot chain/возможные подтверждённые уязвимости, отделяя факты именно для SW4H от данных по другим M7332-моделям. Архив прошивки из репозитория ранее был обнаружен как набор RAR-частей, но полнота архива и содержимое boot/MBOOT ещё не подтверждены.
- Никакой найденный метод не считать рабочим, пока не доказана применимость к этой модели/сборке и не проверен безопасный путь восстановления.

## 2026-12-09 — Дополнение: проверка публичных Android kernel EoP CVE

- Официальный Android Security Bulletin за апрель 2022 указывает, что SPL `2022-04-05` должен включать исправления всех перечисленных уязвимостей этого и предыдущих бюллетеней.
- В разделе Kernel components перечислены EoP: `CVE-2021-0707` (dma-buf), `CVE-2021-39801` (ION use-after-free) и `CVE-2021-39802` (Memory Management / permissions bypass). Для `CVE-2021-39801` OSV указывает фиксированный SPL `2022-04-05`.
- Устройство сообщает `ro.build.version.security_patch=2022-04-05`. Поэтому эти CVE нельзя считать доступным эксплойтом на данном телевизоре только по версии ядра. SPL — заявленная прошивкой дата; фактическое наличие backport-патчей в vendor kernel пока не проверено.
- Для подтверждения применимости нужно сопоставить исходники/бинарный kernel именно этой сборки и фактические конфигурации ION/dma-buf с исправлениями. Такого доказательства пока нет.
- Dirty Pipe (`CVE-2022-0847`) не подходит по версии: уязвимость относится к Linux 5.8+, а устройство работает на kernel 4.19.79+.
- Исследованные публичные инструкции MStar подтверждают наличие подписывания/аутентификации boot и recovery и формат firmware upgrade, но не дают готового безопасного ROOT-метода для Tesla SW4H. Материалы по другим M7332-моделям нельзя автоматически переносить на этот телевизор.
- Практический результат этапа: ни одна публичная CVE/команда пока не подтверждена как рабочая на Tesla S906 SW4H. Не запускать случайные PoC и не трогать загрузочные разделы.

Источники исследования:
- Android Security Bulletin April 2022: https://source.android.com/docs/security/bulletin/2022-04-01
- Android kernel fix для ION CVE-2021-39801: https://android.googlesource.com/kernel/common/+/504e1d6ee65d
- Описание CVE-2021-0707: https://osv.dev/vulnerability/ASB-A-155756045
- MStar firmware structure / boot authentication background: https://4pda.to/forum/index.php?showtopic=847902&st=40
