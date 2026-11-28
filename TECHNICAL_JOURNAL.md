# Технический журнал TESLA S906 / 55S906BUS

**Дата последнего обновления:** 2026-11-29 (добавлен раздел 18: уточнение T-CON и повторная сверка Metz/MEMC)  
**Источник фотографий:** `l3xtownbeats/TESLA-55BUS906`, ветка `main`  
**Ветка журнала:** `docs/tesla-s906-technical-journal`  
**Статус фоторазбора:** **32 из 32 исходных JPG прочитаны визуально**, дополнительно повторно учтены системные PNG и небольшой JPG.

## 1. Идентификация конкретного телевизора

| Поле | Значение | Источник |
|---|---|---|
| Модель | Tesla S906 | AIDA64 / System; Android «Об устройстве» |
| Коммерческая модель | TESLA 55S906BUS | Паспорт Tesla |
| Производитель платформы / OEM | Skyworth; OEM в сервисном меню — METZ CONSUMER ELECTRONICS GMBH | AIDA64 / System; Factory Menu |
| Brand | Tesla | AIDA64 / System; Factory Menu |
| Плата (AIDA64) | SW4 | AIDA64 / System |
| Device (AIDA64) | SW4H | AIDA64 / System |
| Product (AIDA64) | SW4H_Tesla | AIDA64 / System |
| Hardware / Platform (AIDA64) | m7332 | AIDA64 / System |
| Core / Board (Factory Menu) | 9K53G / 55G7A | Factory Menu → Detail Info & Order |
| Семейство SoC | MediaTek MT9602 | Сервисное ПО / ветка прошивки 9602; сверка CPU/GPU; внешняя перекрёстная документация |
| Идентификатор платы / HashKey | `23381cad93ea3cbd17cca896ae1e5934_475C-M96028-4620_V001` | Factory Menu |
| Android | Android 10 (Q), API 29 | AIDA64 / Android; «Об устройстве» |
| System Version | `A.10.0.0_9602_H_EU_0.0.1` | Factory Menu |
| Build | `QTG3.200617.002` | AIDA64 / Android; Factory Menu |
| Build fingerprint | `Tesla/SW4H_Tesla/SW4H:10/QTG3.200617.002/20220523:user/release-keys` | AIDA64 / Android; Factory Menu |
| Build incremental | `20220523` | AIDA64 / Android |
| Build time | Tue May 31 22:52:28 CST 2022 | Factory Menu |
| Регион прошивки | AP/EU | Factory Menu |
| Ядро Linux | `4.19.79+` | AIDA64 / Android; «Об устройстве» |
| Сборка ядра | `#1 Tue May 31 22:19:42 CST 2022` | «Об устройстве» |
| Обновление безопасности | 2022-04-05 | AIDA64 / Android; «Об устройстве» |
| Android build type | user | AIDA64 / Android |
| Build tags | release-keys | AIDA64 / Android |
| Root-доступ | Нет (на момент снимка) | AIDA64 / Android |
| Factory Menu | V0.0.6 | Factory Menu |

### 1.1. Как соотносятся обозначения m7332 и MT9602

Это не обязательно противоречие:
- AIDA64 показывает `m7332` в полях **Аппаратура** и **Платформа**.
- Сервисное меню / системная ветка прошивки содержит `MTK9602` / `9602`.
- Зафиксированные CPU (4 × Cortex-A53), GPU (Mali-G52) и предел памяти (2 ГБ) совпадают с официальными характеристиками MediaTek MT9602.
- В перекрёстной технической документации для плат MT9602 обозначения **Chipset: MT9602** и **Platform: M7332** встречаются вместе.

Рабочая идентификация для проекта: **MediaTek MT9602, платформенный код M7332, Android device SW4H, плата SW4 / Core Board 9K53G-55G7A**. Это сильное подтверждение по системным данным и совпадающим параметрам, но не фотография маркировки самого корпуса SoC. Точный суффикс микросхемы (например, заводской part number) по этим снимкам не установлен.

## 2. Процессор, архитектура и ABI — данные AIDA64

| Параметр | Значение |
|---|---|
| CPU | 4 × ARM Cortex-A53 |
| Ревизия ядер | r0p4 |
| Частотный диапазон, показанный AIDA64 | 1150–1550 МГц |
| Частота каждого ядра в момент снимка | 1150 МГц |
| Governor | `ondemand` |
| ISA процессора | 64-bit ARMv8-A |
| Режим Android userspace | 32-битный |
| Architecture, показанная Android | `armv8l` |
| Поддерживаемые ABI | `armeabi-v7a`, `armeabi` |
| Поддерживаемые 32-bit ABI | `armeabi-v7a`, `armeabi` |
| AES | Поддерживается |
| ASIMD / NEON | Поддерживается |
| PMULL | Поддерживается |
| SHA1 / SHA2 | Поддерживается |

MediaTek указывает для MT9602 четыре ядра Cortex-A53, 64-bit ISA и максимальную частоту 1,5 ГГц. AIDA64 на конкретном ТВ показывает верхнюю доступную ступень 1550 МГц; это не следует путать с паспортным округлением 1,5 ГГц.

**Практический вывод для RAM Cleaner:** приложение на Java/Kotlin может работать как обычно, но если в APK будут нативные библиотеки JNI, нужен `armeabi-v7a`. На снимках нет признака 64-битного Android userspace; собирать приложение только под `arm64-v8a` нельзя.

## 3. Оперативная память и накопитель

### 3.1. Системные показания AIDA64

| Параметр | Значение |
|---|---:|
| Паспортная RAM модели | 2 ГБ |
| Total Memory в AIDA64 | 1684 МБ |
| Available Memory в момент снимка | 793 МБ |
| Total Internal Storage в AIDA64 | 11,39 ГБ |
| Свободно во внутреннем хранилище | 9787 МБ |

1684 МБ — объём памяти, который AIDA64 показывает как общий системный пул в этом снимке. Это не опровержение паспортных 2 ГБ: часть физической RAM может резервироваться платформой, графикой и прошивкой. По этим данным нельзя точно разделить резерв GPU, CMA и прочие низкоуровневые области.

11,39 ГБ — отображённая AIDA64 доступная ёмкость внутреннего хранилища. Это не противоречит паспортным 16 ГБ eMMC/flash: паспортная ёмкость и пользовательское пространство после системных разделов — разные величины. Разметка разделов по фото не определяется.

### 3.2. Показание экрана очистки памяти

На `photo_2026-11-28_23-11-23.jpg` видно отдельное показание приложения очистки:
- занято — 841 МБ;
- свободно — 843 МБ;
- индикатор приложения — «Очищен 100%».

Сумма занято/свободно — 1684 МБ, что совпадает с общим пулом, показанным AIDA64. Это два снимка / состояния мониторинга, а не одна и та же временная выборка. Надпись «Очищен 100%» — собственная оценка приложения, а не доказательство, что вся неиспользуемая память физически освобождена.

### 3.3. Vulkan memory — не выделенная видеопамять

AIDA64 показывает для Vulkan устройства объём памяти **1 724 548 КБ** (около 1684,5 МБ). У Mali-G52 это нельзя трактовать как отдельную микросхему VRAM: GPU интегрирован в SoC и использует системную память. Значение близко к системному пулу RAM, поэтому в журнале оно учитывается как отчётный объём Vulkan/общей памяти, а не как независимая видеопамять.

## 4. Графика и дисплей

| Параметр | Значение |
|---|---|
| GPU | ARM Mali-G52 |
| Тип GPU | Встроенный |
| Производитель GPU | ARM |
| OpenGL ES | 3.2 |
| Строка OpenGL драйвера | `OpenGL ES 3.2 v1.r21p0-01rel0.Bifrost-20210708.87ac123` |
| Vulkan API | 1.1.117 |
| Vulkan driver | 21.0.0 |
| Vulkan library | `/system/lib/libvulkan.so` |
| Частота обновления в AIDA64 | 60 Гц |
| Android display mode в AIDA64 | 1920 × 1080 |
| xdpi / ydpi | 77 / 77 dpi |
| Ориентация | Альбомная |
| Паспортное разрешение панели модели | 3840 × 2160, UHD |
| Тип панели по паспорту | Direct LED |

**Важно о 1920 × 1080:** AIDA64 на снимке показывает разрешение Android display mode / системной поверхности 1920×1080. Паспорт Tesla заявляет native 4K 3840×2160. По одному экрану AIDA64 нельзя заключить, что физическая матрица Full HD: разрешение Android UI / текущего режима вывода и нативное разрешение LCD-панели — разные параметры. Для окончательной проверки 4K нужно проверить доступные display modes / EDID и фактический сигнал тестовым 4K-источником.

### 4.1. Идентификаторы панели и обработки изображения из Factory Menu

| Параметр | Значение |
|---|---|
| Panel Version | `7694-55G7A0-TB01_V003_20200813` |
| AQ Version | `SKY_55G7A_V0006_20200731` |
| PQ Version | `SKY_7694-55G7A0-TB01_V001_20200713` |
| EDID Version | `SKY_V001_20200704` |
| Overscan Version | `SKY_UD_V003_20200925` |
| CustomizationFunc Version | `SKY_EU_HBBTVON_V001_20201016` |
| Dolby Version | `SKY_89_77_0E0E_V001_20201021` |
| IR Version | `9K53G_55G7A_V001_20200921` |
| PID Version | `Q1S55G7AXX9K53G020_V0104` |
| OEM | METZ CONSUMER ELECTRONICS GMBH |
| NFX ESN | REFSKYWORTHODM4KT32 |
| OEM ID | ATV00105522 |

Это версии конфигураций панели/обработки изображения и прошивки. Они не являются полной физической маркировкой LCD-матрицы.

### 4.2. Данные OpenGL ES

Фотографии `000149`, `000211`, `000220`, `000230`, `000244`, `000253` показывают список расширений OpenGL ES 3.2. Среди видимых:
- `GL_OES_EGL_image_external`, `GL_OES_EGL_image_external_essl3`, `GL_ANDROID_extension_pack_es31a`;
- `GL_OES_texture_npot`, `GL_OES_texture_3D`, `GL_OES_texture_storage_multisample_2d_array`;
- `GL_OES_vertex_array_object`, `GL_OES_mapbuffer`, `GL_EXT_buffer_storage`, `GL_EXT_external_buffer`;
- ASTC: `GL_OES_texture_compression_astc`, `GL_KHR_texture_compression_astc_ldr`, `GL_KHR_texture_compression_astc_hdr`, `GL_KHR_texture_compression_astc_sliced_3d`;
- ETC1: `GL_OES_compressed_ETC1_RGB8_texture`;
- `GL_EXT_YUV_target`, `GL_EXT_texture_sRGB_decode`, `GL_EXT_sRGB`;
- `GL_EXT_multisampled_render_to_texture`, `GL_OES_sample_shading`, `GL_EXT_shader_pixel_local_storage`;
- `GL_EXT_tessellation_shader`, `GL_EXT_geometry_shader`, `GL_EXT_gpu_shader5`, `GL_EXT_texture_buffer`.

Расширения говорят о доступных графических API-функциях; это не бенчмарк скорости и не описание видеодекодера.

## 5. Vulkan — подтверждённые AIDA64 свойства GPU

### 5.1. Идентификация устройства

| Поле | Значение |
|---|---|
| Vulkan device | Mali-G52 |
| Device type | Встроенный GPU |
| Device ID | `000013B5-74021000` |
| Vulkan memory report | 1 724 548 КБ |
| Max 1D image | 16 384 |
| Max 2D image | 8192 × 8192 |
| Max 3D image | 4096 × 4096 × 4096 |
| Max cube image | 8192 × 8192 |
| Max image array layers | 256 |
| Max sampler anisotropy | 16 |
| Max framebuffer | 8192 × 8192 |
| Max color attachments | 8 |
| Max viewports | 1 |
| Max compute shared memory | 32 КБ |
| Max compute work-group invocations | 384 |
| Max compute work-group size | X=384, Y=384, Z=384 |
| Discrete queue priorities | 2 |

### 5.2. Видимые Vulkan features

В AIDA64 отмечены как поддерживаемые, в частности:
- ETC2 / EAC texture compression;
- ASTC LDR и ASTC HDR texture compression;
- geometry shader и tessellation shader;
- fragment stores and atomics;
- full draw index Uint32;
- robust buffer access;
- sample rate shading;
- precise occlusion query;
- shader image gather extended;
- shader Int16;
- dynamic indexing для sampled image, storage buffer, storage image и uniform buffer arrays;
- storage image extended formats, read without format и write without format.

В снимках отмечены как неподдерживаемые некоторые функции:
- dual-source blend operations;
- logic operations;
- multi-draw indirect;
- multi-viewport;
- pipeline statistics query;
- point/wireframe fill modes;
- sparse binding и sparse residency;
- shader Float64 и Int64;
- shader clip/cull distance;
- часть расширенных geometry/tessellation point-size функций.

Это список возможностей драйвера Vulkan по отчёту AIDA64, а не гарантия работы любого графического приложения.

### 5.3. Vulkan extensions

Видны, среди прочих:
`VK_KHR_swapchain`, `VK_KHR_surface`, `VK_KHR_android_surface`, `VK_GOOGLE_display_timing`, `VK_KHR_incremental_present`, `VK_KHR_shared_presentable_image`, `VK_KHR_16bit_storage`, `VK_KHR_8bit_storage`, `VK_KHR_bind_memory2`, `VK_KHR_create_renderpass2`, `VK_KHR_dedicated_allocation`, `VK_KHR_depth_stencil_resolve`, `VK_KHR_external_memory`, `VK_KHR_external_semaphore`, `VK_KHR_get_memory_requirements2`, `VK_KHR_multiview`, `VK_KHR_sampler_ycbcr_conversion`, `VK_KHR_shader_float16_int8`, `VK_EXT_astc_decode_mode`, `VK_EXT_texture_compression_astc_hdr`, `VK_ANDROID_external_memory_android_hardware_buffer`.

Instance extensions включают Android surface, surface capabilities, swapchain colorspace, debug report и внешние fence / memory / semaphore capabilities.

### 5.4. OpenCL / CUDA / PCI и подключённые устройства

В одном из снимков AIDA64 пишет:
- камер не обнаружено;
- USB-устройства не обнаружены;
- OpenCL-устройства не обнаружены;
- CUDA-устройства не обнаружены;
- PCI-устройства не обнаружены.

Это результат инвентаризации обнаруженных устройств в конкретном сеансе. Это **не** означает, что у телевизора отсутствуют USB-порты: системные feature flags включают `android.hardware.usb.host`, а паспорт модели указывает 2 порта USB 2.0. Аналогично feature flags камеры не означают, что камера физически подключена.

## 6. Сеть и беспроводные интерфейсы — снимок состояния

AIDA64 показывает в момент съёмки:
- Wi-Fi разрешён и включён;
- подключение на частоте **5785 МГц** (диапазон 5 ГГц);
- скорость соединения **300 Мбит/с**;
- уровень сигнала **−59 дБм**, оценка приложения — «очень хороший»;
- Wi-Fi Direct — поддерживается;
- Wi-Fi Aware — не поддерживается;
- SSID и BSSID скрыты/замаскированы системой AIDA64; сетевые адреса не публикуются в этом журнале.

Feature flags также включают Ethernet, Wi-Fi, Wi-Fi Direct и Wi-Fi Passpoint. Это не замер пропускной способности Ethernet и не доказательство максимальной скорости Wi-Fi адаптера: 300 Мбит/с — negotiated link rate в одном конкретном соединении.

## 7. Android runtime и software environment

| Параметр | Значение |
|---|---|
| Android | 10 (Quince Tart), API 29 |
| Root | Нет на момент снимка |
| Kernel architecture | armv8l |
| Kernel version | 4.19.79+ |
| Android Runtime | Android Runtime 0.9 |
| Java VM | ART 2.1.0 |
| Java VM heap size (AIDA64) | 192 МБ |
| OpenSSL | 1.1.0 (compatible; BoringSSL) |
| Zlib | 1.2.11 |
| ICU CLDR | 34.0 |
| ICU library | 63.2 |
| Unicode | 11.0 |
| Google Play services | 21.42.18 (080306-410302452) |
| Язык системы на момент снимка | русский (Россия) |
| Часовой пояс на момент снимка | Екатеринбург, UTC+05:00 |
| Uptime на момент снимка | 08:29:54 |

AIDA64 показывает поле bootloader как `123456789`; это выглядит как заглушка/неинформативное значение и не должно использоваться для вывода о состоянии загрузчика. Android ID и сетевые адреса намеренно не копируются в публичный журнал.

## 8. Кодеки MediaCodec / OMX, зарегистрированные в Android

Это один из самых полезных наборов снимков. AIDA64 показывает зарегистрированные OMX компоненты и MIME-типы. Список доказывает, что компоненты объявлены системой, но сам по себе не показывает профиль/уровень, максимальное разрешение, битность и флаг аппаратного ускорения каждого компонента. Поэтому ниже указано **«зарегистрирован»**, а не «гарантированно декодирует любой файл аппаратно».

### 8.1. Видео — vendor namespace `OMX.MS.*`

| Компонент | MIME |
|---|---|
| `OMX.MS.AV1.Decoder` | `video/av01` |
| `OMX.MS.AVC.Decoder` | `video/avc` |
| `OMX.MS.FLV.Decoder` | `video/flv` |
| `OMX.MS.H263.Decoder` | `video/3gpp` |
| `OMX.MS.HEVC.Decoder` | `video/hevc` |
| `OMX.MS.MJPG.Decoder` | `video/x-motion-jpeg` |
| `OMX.MS.MPEG2.Decoder` | `video/mpeg2` |
| `OMX.MS.M4V.Decoder` | `video/mp4v-es` |
| `OMX.MS.VC1.Decoder` | `video/VC1` |
| `OMX.MS.VP8.Decoder` | `video/x-vnd.on2.vp8` |
| `OMX.MS.VP9.Decoder` | `video/x-vnd.on2.vp9` |
| `OMX.MS.WMV3.Decoder` | `video/x-ms-wmv` |

### 8.2. Видео — Google OMX components

Зарегистрированы:
- `OMX.google.h264.decoder` — `video/avc`;
- `OMX.google.h263.decoder` — `video/3gpp`;
- `OMX.google.hevc.decoder` — `video/hevc`;
- `OMX.google.mpeg4.decoder` — `video/mp4v-es`;
- `OMX.google.vp8.decoder` — `video/x-vnd.on2.vp8`;
- `OMX.google.vp9.decoder` — `video/x-vnd.on2.vp9`.

Также в снимке перечислены Google encoder components для H.264, H.263, MPEG-4 и VP8. Google namespace обычно служит программной реализацией / fallback, однако конкретный флаг ускорения в данных снимках не показан.

### 8.3. Аудио

Видны декодеры:
- AAC (`audio/mp4a-latm`);
- AMR-NB (`audio/3gpp`) и AMR-WB (`audio/amr-wb`);
- FLAC (`audio/flac`);
- G.711 A-law / μ-law;
- MP3 (`audio/mpeg`);
- Opus (`audio/opus`);
- raw PCM (`audio/raw`);
- Vorbis (`audio/vorbis`);
- AC-3 (`audio/ac3`) и E-AC-3 (`audio/eac3`);
- ADPCM IMA / MS.

Vendor components `OMX.MS.AC3.Decoder`, `OMX.MS.ADPCM.Decoder`, `OMX.MS.FLAC.Decoder`, `OMX.MS.AAC.Decoder`, `OMX.MS.MP1.Decoder`, `OMX.MS.MP2.Decoder`, `OMX.MS.MP3.Decoder`, `OMX.MS.VORBIS.Decoder` отображены в списке AIDA64. Также перечислены Google AAC/AMR/FLAC/MP3/Opus/Vorbis/G.711/raw components.

В AIDA64 присутствуют encoder components Google AAC, AMR-NB, AMR-WB, FLAC, а также video encoders H.264, H.263, MPEG-4 и VP8.

### 8.4. Что это значит для фильмов 20–30 ГБ

У телевизора в Android зарегистрированы vendor OMX декодеры для HEVC/H.265, AVC/H.264, AV1, VP9, MPEG-2, VC-1 и других форматов. MT9602 по спецификации MediaTek рассчитан на декодирование до 4K60 10-bit для перечисленных производителем семейств кодеков, включая AV1, AVS2, HEVC, VP9, H.264 и SHVC.

Размер файла 20–30 ГБ сам по себе не определяет сложность воспроизведения. Важны codec/profile/level, битность, разрешение, кадровая частота, битрейт, HDR, контейнер и аудиодорожка. Снимки AIDA64 не содержат полного списка профилей и предельных битрейтов. Фактическое воспроизведение надо проверять на конкретных файлах.

## 9. Особые оговорки по некорректным / противоречивым показаниям

### 9.1. «Батарея»

Фото AIDA64 / Battery показывает заряд 100%, состояние «заряжается», Li-ion, 42,4 °C, 45,000 V, 80 мА·ч и 1,60 мА. Эти значения не согласуются с сетевым телевизором и выглядят как некорректный / фиктивный battery provider. Их нельзя использовать для вывода о реальном аккумуляторе, питании, температуре SoC или потреблении телевизора.

### 9.2. Dolby Vision

В сервисном меню есть строка версии Dolby `SKY_89_77_0E0E_V001_20201021`. Однако в опубликованных Tesla листах спецификации 55S906BUS обнаружено расхождение: один документ указывает Dolby Vision Yes, другой — No. Наличие версии Dolby в Factory Menu не доказывает включение Dolby Vision на данном экземпляре. Статус HDR10/HLG подтверждён паспортом; Dolby Vision для этого телевизора оставлен как **не проверенный на воспроизведении**.

### 9.3. Разрешение 1080p в AIDA64

AIDA64 показывает 1920×1080 в системном разделе отображения, но паспорт модели указывает панель 3840×2160. Это отмечено как различие текущего Android display mode и native panel resolution, а не как доказательство Full HD матрицы.

## 10. Выводы и параметры для RAM Cleaner

Конкретная конфигурация:
- Android TV 10 / API 29;
- платформа MediaTek MT9602 / M7332;
- 4 × Cortex-A53 до 1,5–1,55 ГГц;
- Mali-G52, OpenGL ES 3.2, Vulkan 1.1.117;
- паспортные 2 ГБ RAM, системный объём AIDA64 1684 МБ;
- Android userspace 32-bit, ABI `armeabi-v7a`;
- ядро 4.19.79+;
- внутренний накопитель 16 ГБ по паспорту; AIDA64 показывает 11,39 ГБ доступной внутренней ёмкости.

### Рекомендации для реализации

1. Нативные библиотеки RAM Cleaner — собирать под `armeabi-v7a`; не предполагать наличие 64-битного Android userspace.
2. Сохранять MediaCodec / OMX, SurfaceFlinger, AudioFlinger, mediaserver/media provider и графические/композитные пути. Не завершать процессы декодирования, рендеринга и звука при активном видео.
3. Во время фильма защищать сам плеер, текущий источник/передачу и необходимые сервисы LAMPA / TorrServe / ViMu.
4. Не отключать системные компоненты Bluetooth, Audio, Wi-Fi, Ethernet, HDMI-CEC, Live TV/tuner, USB host или TV input только потому, что отдельные плитки приложений можно остановить.
5. Приложения CastPlayTV, MEDIA и Bluetooth Audio могут рассматриваться только как пользовательские кандидаты на очистку в фоне после проверки их package name, UID state и отсутствия активной задачи. Плитка на домашнем экране не доказывает, что процесс запущен.
6. AIDA64 в момент снимка не видит root-доступ. Для привилегированных команд опираться на Shizuku/ADB-права, не предполагать root.
7. Нельзя убивать неизвестные system/vendor процессы, службы MediaTek, SurfaceFlinger, системное аудио, графический стек, системные сетевые сервисы или процессы активного воспроизведения.
8. Если использовать `am kill`, выбирать только подтверждённые cached процессы с безопасным UID state, после команды перепроверять список процессов и свободную RAM.
9. Снимки дают системный пул 1684 МБ и пример свободной памяти 793–843 МБ. Цель 900–1100 МБ свободной RAM — желаемая, но не абсолютная гарантия. Остановка очистки должна зависеть от состояния воспроизведения и доступной памяти; нельзя принудительно убивать важные процессы только ради цифры 1100 МБ.
10. Не очищать данные приложений и не удалять APK; не выполнять `force-stop` или disable system packages как общий метод оптимизации.

## 11. Полный реестр 32 исходных JPG — все прочитаны

Все 32 исходных снимка имеют размер 4624×3472. Для визуальной проверки создавались только уменьшенные копии 1800×1352; оригинальные файлы в репозитории не изменялись. Суммарный размер исходных JPG: **177 962 583 байта**. Временный набор просмотра включал четыре контактных листа и манифест с SHA-256.

| Файл | Blob SHA (Git) | Что прочитано на снимке |
|---|---|---|
| `IMG_20261129_000058.jpg` | `f51f8c9b485397e007eb0dc0b6fa2c1a7c11ca9a` | AIDA64 System: Tesla S906, Skyworth, SW4/SW4H, hardware/platform m7332, RAM 2 ГБ / 1684 МБ system pool / 793 МБ available, internal 11,39 ГБ / 9787 МБ free, Bluetooth 4+ |
| `IMG_20261129_000112.jpg` | `9aebbca4a93aedc0440dfc4805f09bad9567c8f0` | Android hardware features: audio output, Bluetooth/LE, camera.any/external, Ethernet, gamepad, HDMI-CEC, USB host, OpenGL AEP, Vulkan, Wi-Fi, Wi-Fi Direct/Passpoint, television |
| `IMG_20261129_000125.jpg` | `6c5906e0ea43348c3a2cb0f029762a35e53d4865` | Android software features: Leanback, Live TV, picture-in-picture, adoptable storage, backup, file-based encryption, WebView, verified boot, input methods, voice recognizers, Google TV feature flags |
| `IMG_20261129_000137.jpg` | `6e6912c824a612ceafebc57bcb4aacf5031ba61f` | CPU: 4× Cortex-A53 r0p4, 1150–1550 МГц, ondemand, ARMv8-A in 32-bit mode, armeabi-v7a/armeabi, AES/NEON/PMULL/SHA |
| `IMG_20261129_000149.jpg` | `7fa024d458606ab5033c5592c5087d4cfa0e6316` | Display/GPU: Android display mode 1920×1080, 60 Гц, Mali-G52, OpenGL ES 3.2, Bifrost driver string |
| `IMG_20261129_000211.jpg` | `f336a6b38a07a389b6d47bd9819e436b8bda29cb` | OpenGL extensions: EGL external images, NPOT, ETC1, ASTC LDR/HDR/3D, texture features |
| `IMG_20261129_000220.jpg` | `e9f214d8b744c3918adfa2d6e1ad99acbcb6fcda` | OpenGL extensions: ASTC, multisample render-to-texture, shader pixel local storage, ARM framebuffer fetch, YUV/texture features |
| `IMG_20261129_000230.jpg` | `8cd096ebb97f7abe9b893af537f1c284511ddf27` | OpenGL extensions: sRGB, texture storage/buffers, geometry and tessellation shaders, multiview, GPU shader5 |
| `IMG_20261129_000244.jpg` | `a40516946d5bcd7d104880d8459b83028629bfd6` | OpenGL extensions: Android ES 3.1 extension pack, geometry/tessellation, GPU shader5, buffer and copy-image functions |
| `IMG_20261129_000253.jpg` | `d14bad70723b00831760af0b90695cdc2fe356ef` | OpenGL extensions: shader/color buffer formats, YUV target, multiview, protected textures, external buffer/EGL image array |
| `IMG_20261129_000304.jpg` | `4cfbe6f747653e315e05504a5b8677a500e338ab` | Wi-Fi state: 5 ГГц, 5785 МГц, 300 Мбит/с, −59 дБм, Wi-Fi Direct later confirmed |
| `IMG_20261129_000317.jpg` | `b76297c8cade0ee60fffbb75891c25158b5a3d22` | Second Wi-Fi screen: same 5 ГГц / 300 Мбит/с state; Wi-Fi Direct supported, Wi-Fi Aware unsupported |
| `IMG_20261129_000333.jpg` | `656f2d159990e38476542041df730e6b4ada7230` | AIDA64 Battery screen; implausible Li-ion/45 V values flagged as non-reliable for this mains-powered TV |
| `IMG_20261129_000347.jpg` | `8fa13a9d41e27bb2b9182ab741f19f91d9598e48` | Android 10/API29, patch 2022-04-05, root absent, build QTG3.200617.002, fingerprint, ART 2.1.0, 192 МБ VM heap, kernel 4.19.79+ |
| `IMG_20261129_000357.jpg` | `84664ede3c162cb3c6f30da4fc16fe362e68ef07` | Android runtime continuation: OpenSSL, Zlib, ICU, Unicode 11, Google Play Services 21.42.18, Russian locale, Yekaterinburg UTC+5, uptime snapshot |
| `IMG_20261129_000427.jpg` | `b71c2cdc27949f8163b06b6835658336ac5de441` | Vulkan GPU identity: Mali-G52 integrated, device ID, reported memory 1724548 КБ, texture/framebuffer limits |
| `IMG_20261129_000456.jpg` | `793848061fb0d8a6180d51610b96f17398e210e1` | Vulkan descriptor, sampler, vertex input and resource limits |
| `IMG_20261129_000507.jpg` | `2f9910be45ce13249d7008ad93ea404da85fa31d` | Vulkan tessellation and geometry shader limits, fragment output limits |
| `IMG_20261129_000517.jpg` | `b66b0f12851b532f283c82cc0226607f0953852c` | Vulkan compute limits, max work group invocations/size, viewport and alignment limits |
| `IMG_20261129_000527.jpg` | `90a68c0473d831634de8ac8546594bf14b360293` | Vulkan framebuffer dimensions, layers, sample counts and alignments |
| `IMG_20261129_000536.jpg` | `ea7ece1e4342deb78a8adb77c684dc58daaa6973` | Vulkan sample counts, queue priorities, point/line ranges, alignment and driver version |
| `IMG_20261129_000547.jpg` | `f481a687c4a9f2a114a731686467e937f9e75f2d` | Vulkan driver 21.0.0, API 1.1.117, libvulkan.so; ASTC/ETC2 support and feature flags |
| `IMG_20261129_000555.jpg` | `c5638f4ded984e66f2bf3e4dd537aba1f227abee` | Vulkan feature booleans: geometry, full Uint32 index, robust buffer, sample shading, precise occlusion; unsupported blend/logic/multidraw/multiview items |
| `IMG_20261129_000606.jpg` | `4a9a563cb98d3768defd6c6adf41a869a774b26a` | Vulkan feature booleans: shader image gather/int16 and dynamic indexing; no float64/int64, sparse residency, etc. |
| `IMG_20261129_000616.jpg` | `26e462ce026d02032bc9b54a2c956c523f6d1c66` | Vulkan: sparse binding/residency features unavailable; standard sample locations and strict line rasterization supported |
| `IMG_20261129_000627.jpg` | `2431052330e84f3ac1f5065baab98aae1dafee29` | Vulkan tessellation shader supported; device extension list begins |
| `IMG_20261129_000638.jpg` | `f191d7b4634ec9227907c59747f39170faf81e98` | Vulkan extensions: external memory/fence/semaphore, maintenance, multiview, sampler YCbCr, etc. |
| `IMG_20261129_000648.jpg` | `06f74514f996d293f33a5818cfa8da1f405db34d` | Vulkan extensions: ASTC HDR, subgroup ballot/vote, Android hardware-buffer external memory, swapchain |
| `IMG_20261129_000657.jpg` | `b4710ada6e53cfe3928174be17e2ade7722925ea` | Vulkan instance extensions and AIDA64 scan results (no camera/attached USB/OpenCL/CUDA/PCI device detected) |
| `IMG_20261129_000714.jpg` | `b22b1b885b3b979d95227c89d8f1328275135828` | Audio codecs: AAC, AMR-NB/WB, FLAC, G.711, MP3, Opus, PCM, Vorbis; AC-3/E-AC-3, ADPCM, vendor audio OMX |
| `IMG_20261129_000724.jpg` | `da523336e9bbdce5020fe4d7fe553056d99ae3c4` | Vendor video codecs: AV1, AVC, FLV, H.263, HEVC, MJPEG, MPEG-2, MPEG-4, VC-1, VP8 |
| `IMG_20261129_000731.jpg` | `10918c434bce71f0922d0710391091648b47b424` | VP9 and WMV3 vendor decoders; Google software codec names; video encoder components |

## 12. Прочитанные дополнительные изображения

| Файл | Что содержит |
|---|---|
| `Screenshot_2026-11-28_222216.png` | Главный экран и плитки приложений (включая LAMPA, TorrServe Matrix, ViMu, CastPlayTV, Bluetooth Audio, MEDIA) |
| `Screenshot_2026-11-28_222457.png` | Factory Menu Detail Info: System Version, Core/Board, версии панели/AQ/PQ/EDID/Dolby/IR, HashKey |
| `Screenshot_2026-11-28_222530.png` | Продолжение Detail Info: OEM, региональные/платформенные поля, ESN, Power On Mode |
| `Screenshot_2026-11-28_222828.png` | Factory Menu V0.0.6, системная версия и сведения о ПО |
| `Screenshot_2026-11-28_222853.png` | Android «Об устройстве»: Android 10, патч безопасности, ядро, сборка |
| `Screenshot 2026-11-28 at 22-37-06 Создание атласов ассетов (5).png` | Сводная таблица характеристик, скопированная из системных экранов |
| `photo_2026-11-28_23-11-23.jpg` | RAM Cleaner snapshot: 841 МБ занято / 843 МБ свободно |

## 13. Источники и границы достоверности

1. **Фотографии этого экземпляра** — главный источник полей AIDA64, Factory Menu и Android settings.
2. **Tesla product specification 55S906BUS** — коммерческие характеристики панели, памяти и интерфейсов:
   - https://tesla.info/wp-content/uploads/2021/04/Tesla-TV-55S906BUS-specifications-ENG-1.pdf
   - https://tesla.info/wp-content/uploads/2021/04/Tesla-TV-55S906BUS-specifications-ENG.pdf
3. **MediaTek MT9602 official specification** — CPU/GPU/память/возможности декодирования:
   - https://www.mediatek.com/products/pentonic/mt9602
4. **Cross-reference M7332 ↔ MT9602** (вторичные технические материалы, использовать как дополнительную сверку, не вместо фото платы):
   - https://www.kazmielecom.tech/el-mt9602-fg95-software/
   - https://kenotrontv.ru/topic/11371-haier-55-smart-tv-s1-problemy-s-emmc/

Tesla PDF версии ENG и ENG-1 расходятся по Dolby Vision. Поэтому этот пункт оставлен неразрешённым.

## 14. Итог

**Теперь все 32 JPG прочитаны и занесены в журнал по содержанию каждого снимка.** Наиболее ценные новые данные для будущей настройки RAM Cleaner: 32-битная Android-среда `armeabi-v7a`, системный пул RAM 1684 МБ, Cortex-A53 / Mali-G52, OpenGL ES 3.2, Vulkan 1.1.117 и фактический реестр OMX кодеков, включая AV1 / HEVC / VP9.

Журнал описывает то, что действительно видно на снимках. Непроверенные физические маркировки микросхем, реальная ускоренность каждого OMX компонента, полные пределы профилей видеокодеков, схема разделов eMMC, нативный режим панели и Dolby Vision на этом экземпляре не объявляются установленными без дополнительной проверки.


## 15. Дополнение: сводный отчёт AIDA64, предоставленный владельцем

Этот раздел сохраняет расширенную текстовую сводку AIDA64, переданную владельцем после первичного фоторазбора. Она служит дополнительной записью измерений и интерпретаций. Там, где формулировка отчёта сильнее, чем это позволяют доказать исходные экраны, ниже сохранена оговорка.

### 15.1. Краткая конфигурация

| Подсистема | Сводное значение |
|---|---|
| Устройство | Tesla S906 / Skyworth, Android TV |
| Плата / платформа | SW4 / SW4H; Platform `m7332` |
| ОС | Android 10 (Quince Tart), API 29 |
| Ядро | Linux 4.19.79+, `armv8l` |
| CPU | 4 × Cortex-A53 r0p4, 1150–1550 МГц |
| Режим userspace | 32-bit; `armeabi-v7a` / `armeabi` |
| RAM | Паспортные 2 ГБ; AIDA64 total 1684 МБ; available в снимке 793 МБ |
| Internal storage | AIDA64 11,39 ГБ total, около 9,8 ГБ свободно |
| GPU | ARM Mali-G52 |
| Графические API | OpenGL ES 3.2; Vulkan 1.1.117 |
| Display mode AIDA64 | 1920 × 1080, 60 Гц |
| Wi-Fi | 5 ГГц, 5785 МГц, negotiated link rate 300 Мбит/с, RSSI −59 дБм |
| Root | Не обнаружен AIDA64 на момент снимка |

### 15.2. Android hardware/software features

В сводке AIDA64 указано 44 feature flags: 21 аппаратная, 20 программных и 3 прочих. Среди обнаруженных перечислены:
- аппаратные: `android.hardware.audio.output`, Bluetooth / Bluetooth LE, Ethernet, gamepad, HDMI-CEC, location, microphone, USB host, Wi-Fi, Wi-Fi Direct, wake lock и другие;
- программные: app widgets, audio devices, backup, connection service, device admin, file-based encryption, home screen, input methods, Leanback, live wallpaper, picture-in-picture, print, voice recognizers, WebView и другие;
- прочие: verified boot и дополнительные flags.

Наличие feature flag означает, что прошивка объявляет эту возможность. Оно не гарантирует, что периферия физически подключена: например, `camera.any` / `camera.external` не означают наличие встроенной или подключённой камеры. Строка «USB devices not found» в AIDA64 относится к устройствам, найденным во время сканирования, а не к отсутствию USB host или USB-портов.

Сводка также указывает отсутствующие flags для Consumer IR, USB accessory, Live TV, MIDI и SIP. Не следует отключать службы ТВ-тюнера, ИК-пульта или ввода только на основании краткой сводки flags: сначала сопоставлять с реальными функциями конкретной прошивки.

**Netflix / NRDP:** в системных признаках упоминается `nrdp.modelgroup`. Это может быть следом интеграции Netflix/Netflix Runtime Device Platform, но само по себе не является доказательством сертификации Netflix, Widevine L1, HDR Netflix или успешного запуска конкретной версии приложения. Для проверки нужны Play Protect/DRM данные и статус приложения на телевизоре.

### 15.3. Дополнительные сведения CPU

В сводке отмечены инструкции NEON/ASIMD, AES, SHA1, SHA2 и CRC32. Процессор реализует ARMv8-A, но фактический Android userspace — 32-битный. Для RAM Cleaner с JNI нативный ABI должен включать `armeabi-v7a`; не выпускать сборку только с `arm64-v8a`.

### 15.4. OpenGL ES

Сводка владельца указывает 98 OpenGL ES extensions. В фоторазборе страниц расширений были видны, среди прочих:
- `GL_OES_EGL_image_external`, `GL_OES_EGL_image_external_essl3`;
- ASTC LDR/HDR, ETC1/ETC2;
- texture storage, texture buffer, texture view, cube-map arrays;
- geometry shader, tessellation shader, GPU shader5;
- YUV target, sRGB, multisampled render-to-texture;
- multiview и Android extension pack.

Полный перечень из 98 extensions следует хранить отдельным TXT/экспортом AIDA64, если он будет предоставлен; текущий журнал перечисляет группы и примеры, не утверждая, что каждый extension влияет на воспроизведение видео. OpenGL extensions не заменяют список MediaCodec декодеров.

### 15.5. Сеть

Состояние Wi-Fi в AIDA64 на момент снимка: разрешён и подключён, 5 ГГц / 5785 МГц / channel 117, 300 Мбит/с negotiated link rate, RSSI −59 дБм, Wi-Fi Direct поддерживается, Wi-Fi Aware не поддерживается. Скрытые SSID/BSSID и адреса сети в публичный журнал намеренно не копируются: они не нужны для настройки RAM Cleaner и могут раскрывать детали локальной сети. Результат не является тестом реальной пропускной способности TorrServe/SMB/NFS.

### 15.6. Battery provider / temperature

Сводка указывает, что устройство питается от сети и не имеет пользовательской батареи. AIDA64 при этом отображает фиктивные поля Li-ion, 100%, charging, 45,000 V, 80 мА·ч и 1,60 мА. Температура 42,4 °C появляется в том же Battery разделе.

**Статус температуры: не подтверждена как температура SoC или платы.** Возможно, прошивка отдаёт значение некоторого термодатчика в Battery provider, но без независимой сверки через thermal zones / `dumpsys thermalservice` / sysfs нельзя записывать 42,4 °C как достоверный нагрев платы. Не использовать это значение для температурных порогов RAM Cleaner.

### 15.7. Android и runtime

Дополнительная сводка подтверждает:
- Android 10 / API 29, Security Patch 2022-04-05;
- Build `QTG3.200617.002`, incremental `20220523`, codename `REL`, build type `user`, tags `release-keys`;
- fingerprint `Tesla/SW4H_Tesla/SW4H:10/QTG3.200617.002/20220523:user/release-keys`;
- ART 2.1.0, Android Runtime 0.9, VM heap size 192 МБ;
- kernel `armv8l`, 4.19.79+;
- Google Play Services 21.42.18; Huawei Mobile Services отсутствует;
- OpenSSL 1.1.0 (compatible; BoringSSL), ZLib 1.2.11, ICU 63.2, CLDR 34.0, Unicode 11.0;
- locale Russian (Russia), timezone Екатеринбург UTC+05:00, uptime снимка 08:29:54.

Уникальный Android ID и частные адреса сети опущены в публичной версии. Поле bootloader `123456789` считаем неинформативным / вероятной заглушкой, а не достоверной версией загрузчика.

### 15.8. Сводка OMX / MediaCodec и уровень подтверждения

В дополнительном отчёте vendor OMX компоненты `OMX.MS.*` классифицированы как аппаратные, а `OMX.google.*` — как программные. Журнал сохраняет оба факта: vendor-компоненты зарегистрированы; Google software components зарегистрированы. Однако **namespace производителя не является окончательным доказательством hardware acceleration**. Для окончательной классификации каждого кодека нужен запрос к `MediaCodecList` на самом устройстве и проверка `MediaCodecInfo.isHardwareAccelerated()` / `isSoftwareOnly()` (доступность зависит от API/OEM), затем тест реального выбора декодера плеером.

В сводке названы:
- vendor audio: AC-3, AAC/HE-AAC, MP3, Vorbis и др.;
- vendor video: AV1, H.263, HEVC, MPEG-2, MPEG-4, VC-1, VP8, VP9;
- Google audio/video software decoders и encoder components.

Особая запись `OMX.MS.AV1.Decoder` зарегистрирована с MIME `video/av01`; одна строка сводки дополнительно указывает `video/avc`, что является неоднозначностью/возможной ошибкой экспорта. Для AV1 использовать корректный MIME `video/av01` только после runtime-проверки capabilities и реального запуска файла. Вывод «аппаратный AV1» является вероятным по vendor namespace и характеристикам MT9602, но должен быть подтверждён флагом ускорения или тестом.

Список первых строк экрана кодеков частично обрезан. Поэтому количества 8 аудио vendor, 12 видео vendor, 16 software audio, 6 software video и 8 encoder записываются как счётчики в пользовательской сводке, а не как гарантированно полный реестр Android.

### 15.9. Vulkan — уточнение противоречий

AIDA64 снимки подтверждают Vulkan API 1.1.117, driver 21.0.0, Mali-G52 integrated GPU, device ID `000013B5-74021000`, memory report 1 724 548 КБ и указанные лимиты изображений/compute/resources.

В переданной сводке несколько отдельных Boolean features перечислены как поддерживаемые (в том числе dualSrcBlend, logicOp, pipelineStatisticsQuery), тогда как визуально прочитанные исходные страницы AIDA64 в предыдущем разборе показывают для некоторых из этих флагов противоположные значения. До повторной проверки конкретной строки на полном исходном экране эти спорные Boolean features не используются в выводах и не должны переноситься в программную конфигурацию.

Счётчики 63 features (25 true / 38 false), 42 device extensions и 10 instance extensions сохранены как данные переданной сводки. Детальные Vulkan capabilities не являются прямыми оптимизационными переключателями RAM Cleaner: приложение очистки памяти не должно вмешиваться в графические API или GPU driver state.

### 15.10. Практическое значение для RAM Cleaner

- Устройство имеет Android 10 / API 29 и 32-bit userspace, поэтому проверять JNI ABI `armeabi-v7a`.
- Ориентироваться на 1684 МБ наблюдаемого Android memory pool, а не на маркетинговые 2 ГБ как объём, целиком доступный приложениям.
- Не считать 793 МБ из AIDA64 универсальной нормой свободной RAM: это моментальный снимок, меняющийся при запуске приложений, сервисов и декодера.
- Не ставить «AV1 поддерживается» равным «любой AV1 файл воспроизводится в hardware»: проверять codec capabilities/profile/level, битность, разрешение и реальный выбранный codec.
- Не использовать Battery provider temperature 42,4 °C как надёжный датчик температуры.
- Не использовать Bluetooth/сеть/Vulkan/OpenGL feature flags для завершения system processes.
- В рабочем режиме приоритет — непрерывное декодирование текущего фильма, звук и сеть; освободить память вторично, не ценой остановки плеера или аппаратного конвейера.


## 16. Расширенная сводка AIDA64, переданная владельцем (дополнение)

Владелец передал дополнительную сводную TXT-выжимку с уточнёнными группами функций, инструкциями CPU, кодеками и лимитами Vulkan. Ниже сохранены новые числовые итоги и подробности, не заменяющие исходные фотоснимки.

### 16.1. Итоги системных функций

- В сводке AIDA64 указано **44 feature flags**: 21 аппаратная, 20 программных, 3 прочие.
- Среди hardware flags названы audio output, Bluetooth / Bluetooth LE, Ethernet, gamepad, HDMI-CEC, USB host, Wi-Fi, Wi-Fi Direct, wake lock, camera-related features и другие.
- Среди software flags названы Leanback, app widgets, file-based encryption, picture-in-picture, WebView, backup, input methods, voice recognizers и другие.
- Владелец отмечает file-based encryption и verified boot как объявленные возможности прошивки.
- Указание `nrdp.modelgroup` может быть связано с интеграцией Netflix / Netflix Runtime Device Platform, но не является доказательством сертификации Netflix или наличия конкретного DRM-уровня.

Feature flags означают декларацию возможностей платформы, а не обязательное наличие подключённого устройства. Отсутствие `android.software.live_tv` в отчёте AIDA64 не доказывает отсутствие встроенного TV input в прошивке; фактические TV Input / tuner службы нужно определять по пакетам и сервисам.

### 16.2. Уточнение CPU

- CPU: 4 × Cortex-A53 r0p4.
- Диапазон в снимках: 1150–1550 МГц.
- ISA: ARMv8-A; Android userspace 32-bit (`armv8l`, `armeabi-v7a` / `armeabi`).
- Владелец дополнительно перечислил NEON, AES, SHA1, SHA2 и CRC32.
- Ядро 64-bit capable, но программная среда Android, показанная AIDA64, 32-битная.

### 16.3. OpenGL ES — счётчик расширений

Владелец сообщает **98 расширений OpenGL ES**. В расширенной выжимке упомянуты следующие группы:
- EGL images / external textures;
- ETC1, ETC2 и ASTC;
- texture storage, texture view, texture buffer, cube map arrays;
- geometry / tessellation shader и GPU shader5;
- YUV target, sRGB, multisampled render-to-texture;
- robustness, debug, protected textures, multiview и parallel shader compile.

Точный список 98 расширений следует считать приложением к TXT-отчёту AIDA64; в Markdown-журнале он не дублируется полностью, поскольку часть имён на фотографиях мелкая и требует проверки по экспортированному TXT.

### 16.4. Сетевые параметры

Дополнительная выжимка уточняет:
- Wi-Fi 5 ГГц, частота 5785 МГц, канал 117;
- negotiated link rate 300 Мбит/с;
- RSSI −59 дБм;
- Wi-Fi Direct поддерживается, Wi-Fi Aware не поддерживается;
- IPv4/IPv6, шлюз, DNS и DHCP присутствовали в интерфейсе AIDA64.

SSID, BSSID, IPv4/IPv6, шлюз и DNS опущены из публичного журнала как частные сведения локальной сети. Скорость 300 Мбит/с — скорость соединения PHY, а не измеренная полезная пропускная способность передачи фильма.

### 16.5. Battery provider и 42,4 °C

Владелец указывает, что у телевизора сетевое питание и нет аккумулятора, поэтому Li-ion / 100% / charging / 45 V / mAh показания являются фиктивными значениями battery provider.

Температура 42,4 °C отображалась в том же разделе. До подтверждения через thermal zones, `dumpsys thermalservice` или датчики sysfs она остаётся **непроверенной температурой**; использовать её для термозащиты или управления RAM Cleaner нельзя.

### 16.6. Сводный реестр кодеков владельца

Сводка указывает следующие счётчики:
- vendor / «аппаратные» аудио: 8;
- vendor / «аппаратные» видео: 12;
- software аудио: 16;
- software видео: 6;
- encoder components: 8.

Среди video компонентов указан `OMX.MS.AV1.Decoder` (`video/av01`), а также H.263, HEVC, MPEG-2, MPEG-4, VC-1, VP8 и VP9. Указание `video/avc` для AV1 в одной строке выжимки неоднозначно и не принимается как корректный MIME для AV1.

**Оговорка:** vendor namespace `OMX.MS.*` — веский признак платформенного компонента, но не окончательное доказательство аппаратного ускорения. Для подтверждения hardware/software статуса следует проверить `MediaCodecInfo.isHardwareAccelerated()` / `isSoftwareOnly()` и реальные capabilities (profiles/levels, размер, bitrate) на работающем Android 10. Первые строки списка в фотографиях частично обрезаны, поэтому количество и перечень могут быть неполными.

### 16.7. Vulkan — числовая сводка владельца

В дополнение записаны:
- Vulkan API 1.1.117, driver 21.0.0, integrated GPU Mali-G52;
- reported memory 1 724 548 КБ;
- image limits: 1D 16384; 2D 8192×8192; 3D 4096³; cube 8192×8192; layers 256;
- buffer limits: texel 65536; uniform 65536; storage 268435456; push constants 256 bytes; buffer-image granularity 4 KB;
- descriptors: max bound descriptor sets 4; per-stage samplers 128, uniform buffers 12, storage buffers 35, sampled images 16, storage images 8, input attachments 4; max per-stage resources 83;
- vertex: attributes 16, bindings 16, offset 2047, stride 2048, output components 128;
- tessellation: generation level 64, patch size 32, per-patch output 120, total control output 4096;
- geometry: invocations 32, output vertices 256, total output components 1024;
- fragment: input 128, output attachments 8, combined resources 51;
- compute: shared memory 32 KB, invocations 384, group limits 384×384×384;
- subpixel/subtexel/mipmap precision 8 bits;
- indexed index max 4294967295, indirect draw count 1, anisotropy 16×, max viewport 8192×8192, one viewport;
- alignments: memory map 64 B, texel buffer 256 B, uniform buffer 16 B.

Переданная сводка сообщает 63 Vulkan core feature flags (25 supported / 38 unsupported), 42 device extensions и 10 instance extensions. В перечне Boolean features есть противоречия с прочитанными снимками по отдельным строкам (например, dualSrcBlend, logicOp, pipelineStatisticsQuery). Поэтому счётчики и лимиты можно сохранить как сводные показания, а спорные Boolean значения требуют повторного чтения исходного экрана/полного AIDA64 export.

Vulkan properties не дают RAM Cleaner права вмешиваться в драйвер, GPU memory или медиаконвейер. Для очистителя они используются только как контекст аппаратной платформы.

### 16.8. Прочее оборудование и результат сканирования AIDA64

Снимок инвентаризации AIDA64 не обнаружил в момент проверки камеры, подключённые USB devices, OpenCL, CUDA или PCI devices. Это не означает отсутствие USB host: feature flag USB host и физические USB-порты указаны отдельно в спецификации телевизора.

### 16.9. Вывод для оптимизации

Эта сводка укрепляет профиль устройства: 32-битная Android 10 на 4× Cortex-A53, Mali-G52 с OpenGL ES 3.2 и Vulkan 1.1.117, наблюдаемый системный RAM pool около 1684 МБ, vendor OMX компоненты для современных видеокодеков. При оптимизации RAM приоритет неизменен: не трогать ViMu, LAMPA, TorrServe и процессы активного просмотра; не убивать TV Input / system UI / звук / MediaCodec / SurfaceFlinger / Bluetooth stack / сеть / OEM services; неизвестные состояния процессов трактовать как запрет на завершение.


## 17. Дополнение владельца: матрица BOE, T-CON и итоговая оценка MEMC (2026-11-29)

Этот раздел фиксирует последнюю сводку владельца по TESLA 55S906BUS и сопоставляет её с уже записанными сервисными идентификаторами. Данные ниже не заменяют фотографии Factory Menu/AIDA64 и сервисные документы точной ревизии.

### 17.1. Основная идентификация аппаратной платформы

| Узел | Значение | Статус |
|---|---|---|
| Модель | TESLA 55S906BUS / Series 9 / S906 | По паспорту |
| SoC | MediaTek MT9602 | Сервисная версия 9602, CPU/GPU cross-check |
| Mainboard | 5800-A9K53G-0P20 VER00.08 | По сводке и каталогам запчастей; физическую наклейку конкретной платы следует сверить |
| Core/Board в Factory Menu | 9K53G / 55G7A | По фото данного телевизора |
| Шасси 9K53K | Встречается в сторонней ремонтной записи Tesla 55S906BUS | Не совпадает с Factory Menu данного экземпляра; считать возможной другой ревизией или ошибкой базы |
| Android | 10 / API 29 | По фото |
| CPU/GPU | 4× Cortex-A53 до 1,5 ГГц / Mali-G52 | AIDA64 и спецификация |
| RAM | 2 ГБ паспортно; AIDA64 total 1684 МБ | По паспорту и снимку |

Номера 5800-A9K53G-0P20, Core/Board 9K53G/55G7A и шасси 9K53K нельзя смешивать в одно поле: они могут описывать разные уровни идентификации и/или отличающиеся ревизии. При ремонте приоритет имеют наклейка физической mainboard и сервисный экран именно этого экземпляра.

### 17.2. Матрица и T-CON

По последней сводке владельца основная ожидаемая комплектация:

| Параметр | Значение |
|---|---|
| LCD cell | BOE HV550QUB-F70 Rev.2.0 |
| Технология | a-Si TFT-LCD, ADS |
| Диагональ / разрешение | 55", 3840×2160 |
| Native refresh | 60 Гц |
| Типичная контрастность cell | 1200:1 |
| Отклик | около 8 мс GtG |
| Цвет | 8 bit + Hi-FRC (маркетингово 10 bit) |
| T-CON, указан владельцем | 5800-T55BF7-0P00 VER00.02 |

**Статус точной комплектации:** BOE HV550QUB-F70 Rev.2.0 — наиболее вероятная/основная версия по технической сводке и Panelook; точную open-cell конкретного экземпляра окончательно подтверждает только её заводская наклейка или BOM модуля. Номер T-CON 5800-T55BF7-0P00 VER00.02 добавлен как новое указание владельца; перед заказом детали необходимо сверить с маркировкой установленной платы и разъёмами. Ранее встречавшиеся номера 5800-T55LV1-9P20 и 5800-T55LV1-9P30 относятся к родственным SKYWORTH/METZ/RDL550WY конфигурациям и не должны автоматически подменять T-CON Tesla.

В предыдущих материалах встречались альтернативные обозначения RDL550WY и LG LC550EQC-SMA4. Их следует сохранять как варианты/сведения о родственных моделях, но не объявлять установленными в данном экземпляре вместо BOE HV550QUB-F70 без физической маркировки.

### 17.3. MEMC: текущий вердикт и доказательная база

**На текущей конфигурации TESLA 55S906BUS штатная пользовательская MEMC не обнаружена; работающий глобальный MEMC backend не подтверждён.**

В пользу отсутствия штатной MEMC на близкой платформе:
1. Официальная спецификация MT9602 подтверждает 4K60, Cortex-A53 и Mali-G52, но не перечисляет отдельную MEMC-функцию.
2. MediaTek явно указывает MEMC у некоторых SoC более высокого класса, например MT9638/MT9612; эту функцию нельзя переносить на MT9602 по аналогии.
3. Сервисная спецификация родственного SKYWORTH 9K54B-55G7A на MT9602 прямо указывает `MEMC No`. Это не та же ревизия, что Core/Board 9K53G/55G7A на конкретной Tesla, поэтому документ является сильным близким свидетельством, а не абсолютным доказательством для каждой платы 9K53G.
4. В меню изображения родственной SKYWORTH G3A в пользовательских сообщениях перечисляются Noise Reduction, MPEG NR, Adaptive Luma Control, Local Contrast Control и DI Film Mode; отдельный пункт Motion/MEMC владельцы не находят. Это пользовательские наблюдения, не OEM BOM.
5. На TESLA пользователь проверил предложенный Metz путь `MENU → More → Settings → TV Settings → Advanced Video → MEMC` и сообщил, что такого пункта **нет**. Следовательно, руководство Metz Android TV не переносится на прошивку Tesla автоматически.
6. В Factory Menu имеется строка `MEMC LD run led`, но её назначение как регулятора интерполяции кадров не подтверждено. Не переключать её и не записывать в NVRAM.

Официальный продукт-лист MT9602, отсутствие MEMC в спецификации и MEMC No на близком шасси в совокупности позволяют считать аппаратную MEMC маловероятной. Однако по открытым данным без точной схемы 9K53G/55G7A нельзя утверждать, что внутри абсолютно отсутствует любой отдельный motion circuit. Корректная формулировка: **штатная MEMC на этой плате не подтверждена и, вероятнее всего, не предусмотрена; программное меню или APK не добавит отсутствующий аппаратный тракт**.

### 17.4. Что не является MEMC

- **DI Film Mode** — режим обработки кино-каденции; сам по себе не доказывает motion estimation и синтез кадров.
- **Noise Reduction / MPEG NR** — шумоподавление, а не интерполяция движения.
- **AFR (Auto Frame Rate)** — переключение частоты дисплея под исходную частоту видео; не создаёт промежуточные кадры.
- **800Hz SMO** в рекламном листе родственного Metz — не доказательство реальной MEMC, пока производитель не раскрывает термин и алгоритм.
- **AI-PQ** — улучшение изображения, не равное MEMC.
- **Open-cell 120Hz (60Hz input) / Embedded MEMC Circuit** в Panelook — описание возможности отдельной модели LCD-cell/модуля, не доказательство, что конечный телевизор подключает и использует эту схему. Для близкого готового проекта SKYWORTH 9K54B-55G7A с BOE-модулем при этом заявлено MEMC No.

### 17.5. Профили и реальные альтернативы

| Сценарий | Практическая настройка/вывод |
|---|---|
| LAMPA + ViMu | Проверить доступные частоты дисплея и AFR в ViMu; только если режимы действительно доступны |
| LAMPA + TorrServe + ViMu | Аналогично, при условии, что финальный видеовывод идёт через ViMu |
| Встроенный YouTube | AFR ViMu не влияет; глобальная MEMC не подтверждена |
| Xbox HDMI | Android APK не может обработать физический HDMI; предпочтителен Game Mode и минимальная задержка |

**DI Film Mode:** можно отдельно проверить на обычном кинофрагменте 23.976/24 fps, но не маркировать как MEMC и не ожидать синтеза новых кадров.

**Внешняя Android-приставка RK3576 / Amlogic S905X4 с надписью AI-MEMC:** в отчёте владельца приведены как возможные варианты. На текущем этапе это не подтверждённые рекомендации: требуется проверка реального motion interpolation, поддержки 4K/HDR/HDCP, качества на выбранных частотах, задержки и того, какие приложения реально проходят через обработку. Надпись AI-MEMC в карточке продавца не является доказательством.
 
**ПК с SVP:** программная интерполяция с выводом HDMI — технически возможная альтернатива при достаточной производительности CPU/GPU. Требует проверки на конкретной системе; это обработка внешним ПК, не MEMC самого телевизора и не решение для физического HDMI Xbox, подключённого напрямую к Tesla.

### 17.6. Ограничения по производительности

Постоянная программная 4K-интерполяция силами телевизора с 4× Cortex-A53, Mali-G52 и 2 ГБ RAM не является обоснованным путём: не подтверждены производительность, кадровая стабильность, память буферов и задержка. Нельзя внедрять фоновый 4K MEMC-процесс в RAM Cleaner или вмешиваться в MediaCodec/SurfaceFlinger ради такого эксперимента.

Нельзя делать категорический вывод «CPU/GPU физически никогда не смогут интерполировать ни один кадр»: отдельные низкоразрешённые/низкокадровые вычислительные эффекты теоретически возможны. Но глобальный, устойчивый realtime 4K MEMC для всех входов этим не обеспечивается.

### 17.7. Что необходимо для окончательного аппаратного решения

1. Физическая наклейка mainboard с точной ревизией и PCB number.
2. Фото T-CON с маркировкой **5800-T55BF7-0P00 VER00.02** (если этот номер реально установлен).
3. Наклейка open-cell BOE HV550QUB-F70 и её Rev.2.0.
4. Сервисная схема exact board 9K53G/55G7A и документация на её PQ/scaler/video path.
5. Только если схема/драйвер покажут конкретный OEM MEMC control — разработка программного адаптера и проверка каждого источника отдельно.

Не включать UART/PQ COM и не записывать недокументированные sysfs/I²C/T-CON регистры. Не прошивать ПО SKYWORTH/METZ/Realme/других rebrand-моделей без полного совпадения платы, панели, ревизии, загрузчика и калибровки.

### 17.8. Сохранённые источники для дальнейшей сверки

- MediaTek MT9602: https://www.mediatek.com/products/pentonic/mt9602
- MediaTek MT9638 / MT9612 — для сравнения чипов, где производитель явно заявляет MEMC: https://www.mediatek.com/products/pentonic/mt9612
- SKYWORTH 9K54B-55G7A service document (п. 2.12 MEMC No): https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- BOE HV550QUB-F70: https://www.panelook.com/modeldetail.php?id=71450
- BOE HV550QUB-F70 Rev2.0: https://www.panelook.com/HV550QUB-F70_Rev2.0_BOE_55_CELL_parameter_71451.html
- TESLA 55S906BUS official specification: https://tesla.info/wp-content/uploads/2021/04/Tesla-TV-55S906BUS-specifications-ENG-1.pdf
- Metz generic Android TV MEMC manual — путь меню был проверен владельцем на Tesla, пункт не найден: https://metzblue.com/fileadmin/Support/Download/User_Manual/U1899_40139_05_Android_GB.pdf

**Итог раздела 17:** по последнему отчёту владельца основная ожидаемая панель — BOE HV550QUB-F70 Rev2.0 ADS 60 Hz, кандидатный T-CON — 5800-T55BF7-0P00 VER00.02, платформа — MT9602 / семейство SKYWORTH 9K53G. Пользовательский пункт MEMC в прошивке Tesla отсутствует. Реальный глобальный MEMC для LAMPA/ViMu, YouTube и Xbox HDMI на текущей плате не подтверждён; не создавать имитацию переключателя и не выдавать DI Film Mode/AFR/Noise Reduction за MEMC.


---

## 17. Полный дополнительный отчёт владельца: Tesla 55S906BUS / серия S906

**Дата записи:** 2026-11-29  
**Источник:** дополнительный отчёт владельца, собранный по русскоязычным и зарубежным ресурсам (Россия, Сербия, Черногория, США, сервисные каталоги).  
**Статус:** сохранён как отдельный исследовательский слой. Утверждения, которые пока не подтверждены маркировкой конкретного экземпляра или первичным документом, помечены как сведения из отчёта/рабочие версии.

### 17.1. Идентификация бренда и OEM

- Tesla Appliances — сербский бренд, связанный с Comtrade Group (Белград); не имеет отношения к Tesla, Inc. / электромобилям.
- Телевизоры S906 позиционируются как Android TV 10 с фронтальной звуковой панелью.
- В отчёте владельца фактическая ODM-платформа отнесена к Skyworth.
- Главный идентификатор платы, указанный в отчёте: **5800-A9K53G-0P20 VER00.08**, дата маркировки 02.09.2020, сопутствующие номера NO12406-000941-003/004.
- Для экземпляра TESLA ранее считан сервисный идентификатор **Core/Board 9K53G / 55G7A**, Panel Version **7694-55G7A0-TB01_V003_20200813**, PQ Version **SKY_7694-55G7A0-TB01_V001_20200713**.
- В одной сервисной базе для TESLA 55S906BUS указано шасси **9K53K**. Это расходится с прочитанным на конкретном телевизоре 9K53G/55G7A; сохраняем обе записи как потенциально разные ревизии/ошибки каталога, не сводим в одно обозначение.
- Skyworth приобрела телевизионное направление Metz; модели Metz MUC7 рассматриваются как полезные OEM-аналоги, но не как автоматические доноры прошивок.

### 17.2. Матрица и подсветка — версия из отчёта владельца

Основная указанная версия LCD-cell:
- **BOE HV550QUB-F70 Rev.2.0**;
- технология a-Si TFT-LCD / ADS (IPS-подобная, не VA);
- 55 дюймов, 3840×2160 RGB, 16:9;
- 60 Hz native;
- 10-bit with FRC / 1.07 billion colours (по приведённым спецификациям);
- цветовой охват около 73% NTSC;
- native contrast около 1200:1;
- response time около 8 ms GtG;
- viewing angles около 178°/178°;
- anti-glare haze ~1%, hard coating 3H;
- активная область около 1209.6 × 680.4 mm;
- CEDS 120-pin для Rev.2.0; в материалах по другим ревизиям встречается V-by-One;
- 6 source COF drivers.

**Ключевая поправка изготовителя:** HV550QUB-F70 относится к **BOE**, а не HKC. Если это точная ячейка установленной панели, корректно указывать BOE Technology Group. Но сам отчёт владельца — не фотография наклейки open-cell, поэтому точную ячейку TESLA всё ещё нужно подтвердить по BOM/маркировке конкретного экземпляра.

Предыдущие поиски выявили RDL550WY как альтернативный внутренний код сборки/семейства модуля. В других телевизорах RDL550WY может комплектоваться разными open-cell (в том числе LG LC550EQC-SMA4 или BOE HV550QUB-F70). Поэтому RDL550WY не является точной моделью стекла и не опровергает/не подтверждает BOE HV550QUB-F70 для TESLA без номера cell на наклейке.

Подсветка в отчёте:
- Direct LED;
- комплект/ветка **5800-W55000-GP00 VER02.00**, дата 27.05.2020;
- родственные модели/сборки: Skyworth 55A20, Panasonic TH-55HX750MF / TH-55JX650W, Chimei TL-55R700, Sanlux/Sampo SMT-55GA5, Metz 55MUC8001Z;
- упоминаются маркировки светополос LD0-70J и 5835-W55000-L/RP10;
- около 5 планок, 9 LED на планку, LED 3 V — по каталогам совместимых деталей, не как подтверждённая разборкой конфигурация конкретного экземпляра.

### 17.3. Видео, HDR и изображение

Владелец приводит следующие значения:
- UHD 3840×2160, 60 Hz;
- HDR10 и HLG; Dolby Vision не считать подтверждённым по финальной спецификации;
- яркость 350 cd/m² по финальному листу Tesla; ранний листинг Multicom упоминает 250 cd/m²;
- динамический контраст до 9788:1 в спецификации; native contrast open-cell около 1200:1;
- режимы User / Standard / Sport / Vivid / Game;
- ручные регулировки яркости, контраста, резкости, цвета, оттенка, температуры, размера изображения;
- Noise Reduction и MPEG Noise Reduction;
- масштабы Auto / 16:9 / 4:3 / Panorama / Zoom / P2P.

Разница между 9788:1 и 1200:1 объясняется тем, что первое — заявленный динамический контраст телевизора, а второе — типичный native-контраст LCD-cell. Это не взаимозаменяемые параметры.

### 17.4. Электроника и программное обеспечение

По отчёту владельца:
- CPU: 4 × ARM Cortex-A53 до 1.5 GHz;
- GPU: ARM Mali-G52;
- RAM: 2 GB;
- storage: 16 GB;
- SoC/платформа: MediaTek MT9602;
- Android TV 10 / API 29;
- Google Play Store / Games / Movies & TV, Chromecast built-in, Google Assistant;
- Bluetooth, Wi-Fi 802.11 a/b/g/n/ac, Miracast, DLNA, Ethernet;
- Time Shift, Hotel Mode, LCN, sleep timer, multi-language OSD;
- USB playback codecs/formats и NTFS read-only — по спецификациям/ритейл-листингам; наличие заявленного формата не гарантирует аппаратное ускорение любого файла/profile/bitrate.

Отдельное противоречивое маркетплейс-утверждение о Amlogic T968 у некоторых родственных Skyworth-моделей не переносится на TESLA: для данного телевизора сервисная идентификация и прошивка указывают MT9602, а спецификация Tesla — Cortex-A53 1.5 GHz / Mali-G52.

### 17.5. Звук, тюнеры и интерфейсы

В отчёте владельца записано:
- фронтальная интегрированная звуковая панель / soundbar;
- 2 × 12 W (24 W total) как финальная спецификация; ранние листинги указывали 2 × 10 W;
- Dolby Processing, DTS Studio Sound, EQ, Standard/Movie/Music/Sports;
- DVB-T/T2, DVB-C, DVB-S/S2, analog, RF + LNB, CI+;
- 3 × HDMI (2.0 согласно основной спецификации, отдельные листы указывают mixed 1.4/2.0), CEC, ARC;
- 2 × USB 2.0;
- LAN RJ-45, Wi-Fi 5, Bluetooth, optical SPDIF;
- headphone 3.5 mm jack по финальной спецификации отсутствует, несмотря на противоречивые магазины;
- composite AV есть, Component/VGA/SCART/USB 3.0 отсутствуют;
- VESA 200 × 200 mm;
- питание 100–240 V, 50/60 Hz; operating consumption до 150 W; standby <0.5 W;
- размеры около 1229 × 758 × 210 mm с подставкой; около 1229 × 749 × 75 mm без неё; вес около 12.3 kg; packaging 1336 × 828 × 150 mm.

### 17.6. Аналоги и платформенная семья, указанные владельцем

| Модель | Совпадение/родство из отчёта | Осторожность |
|---|---|---|
| Skyworth 55G3A / 50G3A | mainboard 5800-A9K53G-0P20, Android TV 10, MT9602 family | проверить точную ревизию PCB, panel и firmware |
| Skyworth 55A20 | корпус/саундбар и ветка подсветки | общая подсветка не доказывает общую основную плату |
| Metz 55MUC7111Z | заявлено совпадение платы 5800-A9K53G-0P20 | точные PCB revision, NAND/eMMC contents и panel variant проверять отдельно |
| Metz 55MUC7000Z | каталоги указывают 5800-A9K53G-0P20 и T-CON family | не смешивать модели MUC7000Z / MUC711Z / MUC7111Z |
| Realme RMV2005 | в отчёте указан 5800-A9K53G-0P20 | проверить PCB revision и panel/tuner BOM |
| Harper 58U770TS | смежная ревизия 5800-A9K53G-1PXX | 1PXX не равно 0P20 |
| Skyworth 55G2A | упоминается RDL550WY | mainboard/panel details отличаются |

Дополнительная связь Metz/Skyworth:
- Metz TV business перешёл к Skyworth;
- обнаружен совместный Quick Start Guide **G3A-9K5_G MUC7**;
- Metz 55MUC7000Z parts catalog lists **5800-A9K53G-0P20**;
- в карточке запчасти для Metz 55MUC711Z указываются LG LC550EQC-SMA4 + T-CON 5800-T55LV1-9P20;
- официальная спецификация Metz 55MUC7000Z указывает **800Hz SMO** при физической частоте 50/60 Hz; это не является само по себе доказательством MEMC.

### 17.7. Сервис и ремонт — ограничения взаимозаменяемости

В отчёте упомянуты recovery image около 919 MB для родственного шасси 9K53K, а также сервисные процедуры и PANEL SETTING на родственных платформах.

**Важное ограничение журнала:** утверждение, что прошивки и eMMC dumps Tesla/Skyworth полностью взаимозаменяемы, нельзя считать общим правилом. Перед любым ремонтом/прошивкой необходимо сверить:
- PCB part number и revision;
- SoC exact marking;
- panel module / open-cell;
- tuner, Wi-Fi/BT module, remote pairing;
- bootloader / partition layout;
- PQ/AQ/panel calibration;
- HDCP/Widevine keys, serials, MAC addresses.

Чужие eMMC dumps могут содержать индивидуальные ключи, серийные и сетевые идентификаторы и калибровки. Не записывать чужой dump в TESLA только по совпадению номера семейства платы.

### 17.8. MEMC — значение отчёта для текущей разработки

Новые данные владельца усиливают направление исследования SKYWORTH/METZ, но пока не дают основания включить MEMC без подтверждения реального backend.

1. Указанная LCD-cell **BOE HV550QUB-F70 Rev.2.0** имеет отдельные Panelook listings с упоминанием embedded MEMC circuit для 120 Hz from 60 Hz input. Это потенциальная возможность конкретной open-cell, не гарантия конечного телевизора.
2. Сервисная спецификация близкого SKYWORTH 9K54B-55G7A / MT9602_G7A указывает MEMC No. Это отрицательное свидетельство для соседнего проекта, но не точная TESLA 9K53G/55G7A ревизия.
3. Официальное общее руководство Metz Android TV содержит раздел 8.2.5 Motion Compensation (MEMC) и путь MENU → More → Settings → TV Settings → Advanced Video → MEMC. Пользователь проверил аналогичный путь на TESLA и сообщил, что такого пункта **нет**. Следовательно, Metz UI нельзя непосредственно использовать в текущей TESLA прошивке.
4. Metz 55MUC7000Z 800Hz SMO — не доказательство MEMC без расшифровки SMO и документации backend.
5. Следующие реальные доказательные шаги: подтвердить фактическую маркировку mainboard и T-CON TESLA; найти service manual/BOM exact 7694-55G7A0-TB01; проверить vendor PQ service/API и mapping video/HDMI pipeline. Все команды только read-only, пока не получена документация.
6. До обнаружения и теста backend UI не должен показывать MEMC On. Для Xbox приоритет — минимальная задержка; желаемый профиль по умолчанию MEMC Off.

### 17.9. Режимы, разъёмы и вторичные сведения — расхождения

Сохранены как конкурирующие значения, требующие сверки с официальным листом конкретного рынка:
- яркость 350 vs 250 cd/m²;
- звук 2×12 vs 2×10 W;
- 3 HDMI mixed 1.4/2.0 vs all 2.0 in some retailers;
- динамический contrast 9788:1 vs native 1200:1;
- Dolby Vision у раннего Multicom listing vs absence in final Tesla sheet;
- headphone mini-jack in selected retail listings vs “Headphone: No” in official sheet;
- chassis code 9K53K in one repair database vs 9K53G/55G7A in this unit’s service menu.

### 17.10. Основные источники, перечисленные в отчёте владельца

- Tesla official site/specification and S906 user manual: https://tesla.info/
- DNS product listings / DNS Club reviews: https://dns-shop.ru/ and https://club.dns-shop.ru/
- Multicom Montenegro: https://multicom.me/
- MediaTek MT9602: https://www.mediatek.com/products/pentonic/mt9602
- Panelook BOE HV550QUB-F70 Rev.2.0: https://www.panelook.com/
- SKYWORTH 9K54B-55G7A service data: https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- SKYWORTH LCM documents: https://www.scribd.com/document/813057560/Skyworth-1st-Order-2021-CX-55UD961-Panel-Specification-7694-55G3A0-KL02
- METZ Android TV MEMC manual: https://metzblue.com/fileadmin/Support/Download/User_Manual/U1899_40139_05_Android_GB.pdf
- METZ 55MUC7000Z datasheet: https://metzblue.com/fileadmin/Datasheet/MUC7000/55MUC7000Z_Data__Sheet_EN.pdf
- Repair/parts catalogues (Remont-AUD, AME, TVOnderdelen, MXMEE, Meryosab) — use as component leads, not as manufacturer BOM.

### 17.11. Итог записи

Этот отчёт добавлен как **полная дополнительная сводка владельца по TESLA 55S906BUS / S906**. Он расширяет журнал данными о бренде, OEM-производстве, плате 5800-A9K53G-0P20, BOE HV550QUB-F70 Rev.2.0, Direct LED, аудио, tuner, I/O, аналогах SKYWORTH/METZ/Realme/Harper и сервисных сведениях.

Вопрос MEMC остаётся открытым. Сочетание BOE panel listings, Metz MEMC manual и родственных SKYWORTH/METZ плат — основание продолжать поиск OEM-видеобэкенда, но не разрешение записывать чужие прошивки или неизвестные T-CON/UART registers.


---

## 18. Дополнение владельца: T-CON 5800-T55BF7-0P00 и повторная проверка Metz/MEMC

**Дата записи:** 2026-11-29  
**Основание:** дополнительный отчёт владельца и найденная карточка запчасти/каталог совместимости.  
**Статус:** каталожная идентификация; физическая маркировка платы в конкретном телевизоре пока не предъявлена.

### 18.1. Уточнённая связка компонентов

| Узел | Обозначение | Статус доказательности |
|---|---|---|
| Mainboard | `5800-A9K53G-0P20 VER00.08` | Указана в дополнительном отчёте; ранее сопоставлена с платформой Skyworth |
| Core/Board | `9K53G / 55G7A` | Считано из Factory Menu конкретного ТВ |
| T-CON | `5800-T55BF7-0P00 VER00.02` | Найден как совместимый/продаваемый для TESLA 55S906BUS; пока не подтверждён фото маркировки установленной платы |
| LCD open-cell | `BOE HV550QUB-F70` (Rev.2.0 — заявленная версия) | Указана в спецификационных/каталожных данных; наклейка самой open-cell конкретного экземпляра не проверена |

В найденной карточке запчасти T-CON номер `5800-T55BF7-0P00` связан с панелью HV550QUB-F70 и TESLA 55S906BUS. Это усиливает гипотезу о соответствующей связке, но карточка продавца не равна заводскому BOM и не доказывает, что именно эта ревизия установлена внутри конкретного телевизора.

**Для окончательного подтверждения:** фотография установленного T-CON целиком, крупно читаемая наклейка/шелкография с номером и VER, а также маркировка open-cell. Не вскрывать телевизор под напряжением; проверку выполнять только при безопасном отключении от сети и с соблюдением мер ESD.

### 18.2. Что не следует переносить с Metz на Tesla

- В общем руководстве Metz Android TV действительно описан пункт Motion Compensation (MEMC), но это руководство для семейства/вариантов Metz, а не доказательство наличия такой функции в прошивке TESLA.
- Владелец повторно проверил доступные меню Tesla и сообщил, что пункта MEMC нет.
- Совпадение или родство основной платы не гарантирует одинаковые прошивку, PQ/AQ-конфигурацию, набор лицензий, видеотракт или доступ к OEM API.
- Заявление Metz «800Hz SMO» нельзя трактовать как подтверждение MEMC без технической расшифровки SMO и доказательства реального motion-estimation / motion-compensation backend.

### 18.3. Вывод для разработки

Новые сведения уточняют кандидата T-CON, но **не меняют статус MEMC**:
- аппаратный и программный MEMC-backend именно на TESLA 9K53G/55G7A всё ещё не подтверждён;
- отсутствие пункта MEMC в меню Tesla зафиксировано со слов владельца;
- нельзя добавлять рабочий переключатель MEMC или сообщать «Вкл.», пока не найден документированный OEM-интерфейс и не подтверждён фактический эффект на изображении;
- нельзя прошивать Metz/Skyworth или менять T-CON только по сходству номера платы/панели;
- для Xbox HDMI Android-приложение телевизора не может самостоятельно обработать входной HDMI-видеопоток.

### 18.4. Следующие доказательные шаги

1. Сверить установленный T-CON по физической маркировке `5800-T55BF7-0P00 VER00.02`.
2. Сверить точную маркировку open-cell и ревизию панели.
3. Найти сервисную схему/BOM именно для платы и ревизии `9K53G / 55G7A`, а не соседней 9K54B.
4. Проверять vendor PQ/video services и доступные интерфейсы только read-only до появления официальной документации.
5. Не менять Factory Menu, NVRAM, T-CON registers, UART/PQ COM и системные свойства наугад.

**Итог раздела 18:** `5800-T55BF7-0P00 VER00.02` — новый обоснованный каталожный кандидат T-CON для TESLA 55S906BUS, но пока не физически подтверждённая деталь конкретного экземпляра. Новые данные не доказывают наличие MEMC и не отменяют ранее зафиксированные ограничения платформы.

---

## 19. Что необходимо для настоящей реализации MEMC

**Дата записи:** 2026-11-29  
**Основание:** дополнительное техническое заключение владельца по TESLA 55S906BUS.

### 18.1. Обязательная проверка точной аппаратной ревизии

Остаётся установить, присутствует ли скрытый аппаратный блок MEMC именно на ревизии **9K53G/55G7A** и доступен ли он из текущей прошивки. Для этого нужны:

1. Сервисная схема/BOM именно для платы и ревизии 9K53G/55G7A либо достоверная аппаратная документация производителя.
2. Точная физическая маркировка установленной mainboard и T-CON.
3. Read-only диагностический отчёт прошивки: vendor PQ/scaler services, библиотеки, драйверы, доступные OEM-интерфейсы и видеотракт.
4. Документированное подтверждение конкретного интерфейса управления MEMC и проверка его действия на реальном движении.

Обнаружение названий PQ/MEMC, библиотек или сервисов само по себе не доказывает наличие рабочего motion-estimation/motion-compensation блока. Нужны документация и практическая проверка результата.

### 18.2. Граница программной реализации

Если аппаратного motion-processing блока на этой ревизии нет, обычным Android-приложением добавить полноценную глобальную MEMC нельзя. Android-приложение не может самостоятельно встроиться в видеотракт телевизора так, чтобы обрабатывать все источники, включая встроенный YouTube и физический HDMI-вход Xbox.

Если аппаратный блок есть, но закрыт, потребуется документированный OEM-драйвер/API или разработка совместимого системного компонента с необходимыми привилегиями и поддержкой прошивки. Наличие только GPU Mali-G52 не подтверждает возможность устойчивой 4K60 MEMC.

Если аппаратного блока и поддерживаемого пути управления нет, остаётся аппаратная видеоплатформа с официально заявленной MEMC. Для сохранения обработки встроенного YouTube и Xbox HDMI такая замена должна охватывать соответствующий внутренний видеотракт; внешний HDMI-процессор не обрабатывает приложения, работающие внутри телевизора.

### 18.3. Что не делать до подтверждения

- Не выдавать AFR, DI Film Mode, шумоподавление, повышение резкости или программное сглаживание приложения за настоящую MEMC.
- Не создавать в интерфейсе действующий на вид переключатель MEMC, если backend не найден и не проверен.
- Не менять Factory Menu, пункт `MEMC LD run led`, UART/PQ COM, NVRAM, I²C-регистры T-CON и неизвестные sysfs-параметры.
- Не прошивать Tesla прошивками Metz/Skyworth/Realme только на основании родства платы.
- Не менять и не останавливать RAM CLEANER, LAMPA, TorrServe, ViMu или процессы MediaCodec в рамках исследования MEMC.

### 18.4. Итоговый статус

**Настоящая глобальная MEMC на TESLA 55S906BUS пока не реализована и не подтверждена.** Следующий обоснованный шаг — проверить наличие аппаратного блока и документированного OEM-интерфейса именно на ревизии 9K53G/55G7A. До такого подтверждения никакой программный переключатель не должен сообщать, что MEMC включена.

Цель проекта остаётся неизменной: добиться реальной компенсации движения, а не имитации функции.  
Исследование не должно менять Factory Menu, RAM CLEANER и настройки фонового запуска приложений.

---

## 20. Повторная сверка MEMC по первичной спецификации BOE и сервисному документу Skyworth

**Дата:** 2026-11-29  
**Задача:** проверить, подтверждает ли заявленная панель BOE HV550QUB-F70 наличие самостоятельного MEMC-блока.

### 20.1. Спецификация BOE HV550QUB-F70

Получена копия документа производителя Wuhan BOE Optoelectronics Technology Co., Ltd. **HV550QUB-F70 Product Specification, Rev.P2, 2020-05-21**. В доступном тексте описаны:
- ADS open-cell 3840×2160;
- цвет 8-bit + FRC;
- V-by-One input, 51-pin, с описанием V-by-One Rx / CEDS Tx;
- T-CON и сигнальные характеристики панели;
- тестовая таблица оптических параметров с условием 120 Hz, при этом время отклика оптимизируется при frame rate 60 Hz.

Документ не описывает блок motion estimation / motion compensation и не заявляет пользовательский режим MEMC. Упоминание 120 Hz в условии измерения не доказывает синтез промежуточных кадров.

### 20.2. Соседний проект Skyworth 9K54B-55G7A

В сервисном документе проекта **9K54B-55G7A / MT9602_G7A** прямо указано:
- open-cell: **BOE HV550QUB-F70**;
- supplier: BOE;
- refresh frequency: **50/60 Hz**;
- T-CON built in open-cell: **No**;
- пункт 2.12: **MEMC No**.

Это не точная плата TESLA 9K53G/55G7A, но близкая платформа MT9602/G7A с тем же обозначением BOE open-cell. Поэтому документ является сильным отрицательным аналогом, но не стопроцентной спецификацией конкретной ревизии TESLA.

### 20.3. Разрешение расхождения с Panelook

Panelook показывает для отдельных записей HV550QUB-F70 Rev2.0 строку «120Hz (60Hz Input): Embedded MEMC Circuit». На странице есть предупреждение, что значения внесены по datasheet и могут быть неточными. Эта вторичная запись не подтверждается MEMC-функцией в доступной спецификации BOE и противоречит product-level данным 9K54B-55G7A с тем же open-cell, где MEMC = No.

Рабочий вывод: Panelook-строку нельзя использовать как доказательство, что MEMC-контроллер физически установлен, подключён и управляется в TESLA 55S906BUS.

### 20.4. Статус проекта после новой проверки

- Глобальная MEMC по-прежнему не реализована.
- Доступный документ ближайшего Skyworth MT9602/G7A проекта указывает MEMC No.
- Доказательств MEMC engine в точной ревизии TESLA 9K53G/55G7A пока нет.
- Следующий необходимый вход — **PQ_BACKEND_REPORT.txt**, снятый read-only с самого телевизора, плюс точная OEM-спецификация LCM 7694-55G7A0-TB01.
- До подтверждения не писать настройки/регистры, не менять Factory Menu, UART/PQ COM, T-CON и не прошивать донорские образы.

**Итог:** найдено сильное отрицательное свидетельство по близкой платформе, но окончательный вердикт для точной ревизии TESLA требует её собственного диагностического отчёта. Подтверждённого безопасного программного пути включить глобальную MEMC на основании имеющихся файлов сейчас нет.

Источники:
- BOE HV550QUB-F70 Product Specification Rev.P2: https://www.scribd.com/document/717737452/HV550QUB-F70-Product-Spec-P2-20200521-1666592586-pdf
- SKYWORTH 9K54B-55G7A service manual: https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- Panelook HV550QUB-F70 Rev2.0 (secondary listing): https://www.panelook.com/HV550QUB-F70_Rev2.0_BOE_55_CELL_parameter_71451.html
