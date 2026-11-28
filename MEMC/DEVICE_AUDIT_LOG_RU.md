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

