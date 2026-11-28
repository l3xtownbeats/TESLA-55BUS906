# Системная MEMC для TESLA 55S906BUS — аппаратная реализация с низкой нагрузкой

## Цель

Нужна настоящая MEMC на уровне телевизионного видеотракта. Телевизор анализирует движение, вычисляет векторы движения и формирует промежуточные кадры до вывода на LCD. Требуемый интерфейс: **Изображение → MEMC**, ползунок 0–10 и режимы **Выкл. / Слабая / Средняя / Сильная**.

## Главный приоритет — минимальная нагрузка

Основной путь — выделенный аппаратный ME/MC-блок в SoC/display/PQ engine или отдельный scaler/MEMC ASIC.

- Не выполнять покадровый motion search на Cortex-A53.
- Не копировать кадры в приложение для GPU optical flow.
- Не использовать постоянный CPU/GPU optical flow как основную MEMC.
- Использовать штатные аппаратные кадровые буферы и video/display pipeline.
- Ползунок должен менять параметры аппаратного backend.
- В режиме Off сохранять исходный видеопуть без интерполяционной задержки.

Если на плате нет аппаратного ME/MC и отдельного совместимого scaler/MEMC-чипа, одновременно лёгкую, качественную и глобальную MEMC программным способом на MT9602 обещать нельзя.

## Идентификация TESLA

По материалам проекта:

- TESLA 55S906BUS / Tesla S906.
- Android TV 10, API 29; firmware `A.10.0.0_9602_H_EU_0.0.1`.
- Factory software prefix: `MTK9602`.
- Factory Menu Core/Board: `9K53G / 55G7A` (directly visible in repository screenshot `Screenshot_2026-11-28_222457.png`).
- Factory Menu Board Version: `9K53G_55G7A_V001_20200921` (visible in the same factory information screen).
- Panel Version: `7694-55G7A0-TB01_V003_20200813`.
- PQ Version: `SKY_7694-55G7A0-TB01_V001_20200713`.
- Модель заявлена как 4K, нативный режим панели — 60 Hz. Точные open-cell и T-CON этой сборки пока не подтверждены физической маркировкой.

## Известные аппаратные свидетельства

1. Публичная спецификация MediaTek MT9602 перечисляет Cortex-A53 ×4, Mali-G52, 4K60 decode/display и AI-PQ/AI-AQ, но не заявляет отдельную MEMC-функцию.
2. Близкая, но не идентичная платформа Skyworth `9K54B-55G7A / MT9602_G7A` в сервисной спецификации прямо имеет `MEMC: No`. Это сильный отрицательный признак, но не доказательство именно для TESLA `9K53G/55G7A`.
3. Для MT9612 MediaTek отдельно заявляет 4K60 MEMC. Его возможности нельзя переносить на MT9602.
4. Руководство некоторых Metz Android TV содержит системный пункт MEMC. Связь OEM-семейства Metz/Skyworth с частью номеров плат TESLA — повод исследовать vendor software, но не доказательство наличия backend в TESLA.
5. На снимке Factory Menu V0.0.6 `Screenshot_2026-11-28_222828.png` видна строка `MEMC LD run led — Off`. Она не подтверждена как управление интерполяцией; не менять её.

## Дополнительная сверка по официальной спецификации TESLA 55S906BUS

В опубликованном производителем листе спецификаций для TESLA 55S906BUS (документ от 24.12.2020) указаны:

- Android TV 10, 2 ГБ RAM, 16 ГБ storage, Cortex-A53 Quad Core 1.5 GHz и Mali-G52;
- Native Refresh Rate — 60 Hz;
- в перечне функций изображения перечислены Noise Reduction и MPEG Reduction, но отдельная MEMC не указана.

Официальная страница MediaTek MT9602 также указывает Max Refresh Rate 60 Hz, 4K60 decode, AI-PQ и AI-AQ, но не перечисляет MEMC как функцию этого SoC. Отсутствие функции в рекламной спецификации не является доказательством отсутствия скрытого/неактивированного блока; это лишь снижает вероятность штатного MEMC backend. Поэтому решение принимается только после проверки exact BSP, vendor-компонентов и аппаратной ревизии.

### Неоднозначность номера шасси

В открытой ремонтной базе для модели TESLA 55S906BUS опубликована запись \`9K53K\` с панелью \`RDL550WY\`. В материалах этого проекта по заводскому экрану указано \`9K53G / 55G7A\` и модуль \`7694-55G7A0-TB01\`. Запись ремонтного каталога не является официальным сервисным документом и может описывать другую ревизию/партию. Не заменять заводскую идентификацию на \`9K53K\` без проверки наклейки mainboard, маркировки PCB и шлейфа панели. В отчёте аудита нужно зафиксировать все обнаруженные идентификаторы, не сводя их к одному предположительному варианту.

Источники:
- TESLA 55S906BUS official specification sheet: https://tesla.info/wp-content/uploads/2021/04/Tesla-TV-55S906BUS-specifications-ENG.pdf
- MediaTek MT9602 product specification: https://www.mediatek.com/products/pentonic/mt9602
- Third-party repair-catalog entry for TESLA 55S906BUS / chassis 9K53K: https://remont-aud.net/dump/lcd_pdp_tv/po_shassi/tesla_55s906bus_shassi_main_board_9k53k/335-1-0-150809

## План реализации

### Этап A — доказать наличие аппаратного backend
- Собрать read-only сведения именно с TESLA: system/vendor properties, services, display modes, SurfaceFlinger, MediaCodec, vendor libraries/HAL, platform/sysfs node names, kernel modules.
- Найти точный BOM и сервисный документ для платы `9K53G / 55G7A` и LCD-модуля `7694-55G7A0-TB01`.
- Уточнить open-cell, T-CON, наличие отдельного scaler/MEMC ASIC и схему mainboard → scaler/T-CON → panel.
- Найти документированный OEM API/driver управления ME/MC.
- Имя библиотеки с `pq`, AI-PQ, надпись `120Hz` или строка Factory Menu не считаются доказательством MEMC.

### Этап B — тонкая системная интеграция
Если dedicated engine и OEM API подтверждены:
- создать системный adapter/service для штатного backend;
- читать capabilities и фактическое состояние;
- применять значения 0–10 только через документированный API;
- встроить ползунок и пресеты в штатное меню изображения;
- подтвердить обработку Android video, DRM video и HDMI тем же backend.

### Этап C — проверка качества
Готовность подтверждается только после тестов:
- реальные промежуточные кадры, а не AFR, резкость или шумоподавление;
- низкая дополнительная нагрузка CPU/GPU;
- ровные панорамирования в фильмах LAMPA/ViMu/TorrServe;
- отдельно проверить YouTube и HDMI;
- отсутствие заметных двоений, ряби, разрывов контуров и скачков на склейках;
- отсутствие пропусков кадров, перегрева и A/V рассинхронизации;
- ползунок 0–10 действительно меняет параметры аппаратного блока.

## Ограничения и безопасность

- APK / внешний плеер — не системная MEMC.
- ViMu AFR — согласование частоты, не интерполяция.
- OpenGL/GPU optical flow — не dedicated MEMC и не соответствует требованию лёгкой глобальной обработки.
- Не менять неизвестные Factory Menu values, NVRAM, PQ COM, UART, sysfs или T-CON registers.
- Не прошивать чужие Metz/Skyworth firmware.
- Не обещать 120 Hz: доступные данные указывают на 60-Hz панель, пока не доказано обратное.

## Дополнительная OEM-зацепка: MEMC в Metz Android TV

В официальном общем руководстве Metz Android TV `U1899_40139_05`, страница 17, есть отдельный раздел **8.2.5 Motion Compensation (MEMC)**. В нём MEMC прямо раскрывается как Motion Estimation / Motion Compensation; меню находится по пути:

`MENU` во время LIVE TV → `More` → `Settings` → `TV Settings` → `Advanced Video` → `MEMC`.

Это подтверждает, что в части Android TV на OEM-платформе Metz существовал пользовательский MEMC-пункт. Это важная зацепка для исследования семейства Skyworth/Metz, но не доказательство, что он встроен в TESLA 55S906BUS или связан с аппаратным ME/MC на ревизии 9K53G/55G7A.

Связь OEM-платформы обоснована родственными обозначениями 9K53G, 55G7A и модулями 7694-55G7A0; в каталогах для родственного Skyworth 55G3A встречается mainboard 5800-A9K53G-0P20 с MT9602. При этом сервисный документ соседнего проекта 9K54B-55G7A/MT9602 прямо указывает MEMC No. Общий OEM-поставщик и похожий номер платы не гарантируют одинаковую ревизию, панельную электронику или прошивку PQ.

**Безопасная проверка на TESLA без ADB и без Factory Menu:** на обычном LIVE TV нажать MENU и проверить путь Metz выше. Если пункт MEMC есть, сфотографировать его список настроек и отдельно проверить работу на LAMPA/ViMu, YouTube и HDMI. До тестов не считать его глобальным: доступность может зависеть от входа, HDR, частоты и игрового режима. Если пункта нет, это исключает только данный путь пользовательского меню, но не доказывает отсутствие скрытого vendor backend.

## METZ MUC7 как ближайший OEM-донор 9K53G

Найден более конкретный кандидат для изучения системного ПО: **METZ 55MUC7000Z**.

- Каталоги запчастей указывают для него mainboard 5800-A9K53G-0P20, дополнительную маркировку 9K53G-01HC00-0108S.
- Официальный техлист METZ 55MUC7000Z указывает Android 10, 4K, Picture technology 800Hz SMO и частоту панели 50/60 Hz. Сам документ не раскрывает SMO как MEMC и не подтверждает конкретный ME/MC backend.
- Официальный общий Android TV manual METZ содержит MEMC UI, но не идентифицирует 55MUC7000Z в качестве точной модели.
- Официальный MUC7 Quick Start Guide и инструкция разборки 55MUC7000Z доступны, но бинарный firmware package или сервисная схема с описанием MEMC для этой ревизии в официальной зоне загрузок не найдены.
- Родственный Skyworth 55G3A также использует плату 5800-A9K53G-0P20 VER00.08 с MT9602FAATFO; это подтверждает семейство платформы, но не совпадение платы, open-cell и прошивки PQ с TESLA.

Поэтому METZ MUC7 — **кандидат для сравнения OEM ПО**, а не готовая прошивка для установки. Если удастся получить официальный пакет именно для платы 5800-A9K53G-0P20 и подтвердить совпадение аппаратной ревизии, исследовать его следует только офлайн: извлечь vendor/system образы, сопоставить библиотеки, HAL, сервисы и PQ-конфигурацию. Ничего не прошивать на TESLA до проверки board ID, panel ID, T-CON, EDID и разделов.

Ремонтный eMMC-дамп чужого 55G3A не считается безопасным firmware package: он снят с конкретного телевизора и содержит его уникальные идентификаторы и DRM-ключи. Не использовать его для записи на TESLA.

Подробная фиксация источников, ограничений и плана сравнения: [METZ_DONOR_RESEARCH_RU.md](METZ_DONOR_RESEARCH_RU.md).

Источники:
- METZ 55MUC7000Z official data sheet: https://metzblue.com/fileadmin/Datasheet/MUC7000/55MUC7000Z_Data__Sheet_EN.pdf
- METZ official MUC7 quick-start guide: https://metzblue.com/fileadmin/Support/Download/User_Manual/MUC7000/MUC7_BDA_EN.pdf
- METZ 55MUC7000Z disassembly instructions: https://metzblue.com/fileadmin/Support/Download/Demontage/Outside_DACH/U2199_40223_00_Disassembly_55MUC7000Z.pdf
- METZ 55MUC7000Z board/T-CON set listing: https://tvonderdelen.nl/en/5800-a9k53g-0p20-2150011me-58-t55lv1-9p20-55muc7000z (lists board 5800-A9K53G-0P20, T-CON 58-T55LV1-9P20 and model 55MUC7000Z; its guidance requires matching the sticker and revision).
- GES METZ parts catalogue: https://www.ges.cz/metz/ (lists the 55MUC7000Z mainboard as 5800-A9K53G-0P20).
- Related SKYWORTH 55G3A board/SoC listing: https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55g3a_shassi_main_board_5800_a9k53g_0p20_ver00_08/350-1-0-121041

## Сверка AIDA64 с заводской идентификацией

В репозитории уже есть AIDA64-отчёт с fingerprint `Tesla/SW4H_Tesla/SW4H:10/QTG3.200617.002/20220523:user/release-keys`, Android 10 и строкой платформы `m7332`. Ранее выполненный аудит сопоставил fingerprint со скриншотом «Об устройстве» TESLA S906 и заводским экраном:

- System Version: `A.10.0.0_9602_H_EU_0.0.1`;
- Software prefix: `MTK9602`;
- Core/Board: `9K53G / 55G7A`;
- Panel Version: `7694-55G7A0-TB01_V003_20200813`;
- PQ Version: `SKY_7694-55G7A0-TB01_V001_20200713`.

Поэтому `m7332` сохраняется как дополнительный идентификатор Android-платформы и не должен сам по себе переопределять заводскую идентификацию MTK9602. Показание AIDA64 `1920×1080` относится к Android/display mode и само по себе не опровергает физическую панель 3840×2160. Для точной сверки нужны `wm size`, `dumpsys display`, SurfaceFlinger и EDID/данные панели.

Источник Metz: https://metzblue.com/fileadmin/Support/Download/User_Manual/U1899_40139_05_Android_GB.pdf (раздел 8.2.5, стр. 17).
Сверка идентификаторов и AIDA64 сохранена в `MEMC/SPECIFICATION_AUDIT_RU.md` основной ветки.

## Текущий статус

`hardware_backend_unconfirmed`

Системная низкоресурсная MEMC **ещё не реализована**. Сначала нужен read-only аудит с TESLA и точная аппаратная документация. Если dedicated ME/MC отсутствует, лёгкая глобальная MEMC через APK/обычный Android API недостижима; понадобится совместимый аппаратный scaler/MEMC-путь либо платформа, где производитель подтверждает MEMC.
## Источники и уровень уверенности

- MediaTek MT9602 product page (4K60, Cortex-A53, Mali-G52, до 2 GB; MEMC не заявлена в перечне): https://www.mediatek.com/products/pentonic/mt9602
- Skyworth 9K54B-55G7A / MT9602_G7A service specification (в п. 2.12 указано MEMC No; это соседняя, не точная ревизия TESLA): https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- Плата SKYWORTH 55G3A 5800-A9K53G-0P20 VER00.08 с MT9602 — подтверждает родство семейства плат, но не тождество BOM/прошивки: https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55g3a_shassi_main_board_5800_a9k53g_0p20_ver00_08/350-1-0-121041
- Важное различие: документация 9K54B не является точным сервисным документом 9K53G/55G7A. До проверки установленной ревизии нельзя ставить окончательный диагноз.

Каталог ремонта и сторонний дамп eMMC не заменяют сервисную схему/BOM. Не использовать чужие дампы прошивки: они могут содержать персональные и DRM-ключи другого телевизора.
