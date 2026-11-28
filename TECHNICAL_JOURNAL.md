# Технический журнал TESLA S906 / 55S906BUS

**Дата последнего обновления:** 2026-11-29  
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
