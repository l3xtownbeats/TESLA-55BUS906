# OEM-донор METZ MUC7 для исследования системной MEMC TESLA S906

Дата проверки: 29.11.2026

## Зачем исследуется METZ

У TESLA S906 заводской экран показывает:
- Core/Board: 9K53G / 55G7A;
- Board Version: 9K53G_55G7A_V001_20200921;
- SoC/software family: MTK9602;
- Android 10;
- Panel Version: 7694-55G7A0-TB01_V003_20200813;
- PQ Version: SKY_7694-55G7A0-TB01_V001_20200713.

У METZ 55MUC7000Z в нескольких каталогах запчастей указана основная плата 5800-A9K53G-0P20, а дополнительная маркировка платы содержит 9K53G-01HC00-0108S. Это указывает на близкую OEM-платформу и делает METZ MUC7 разумным донором для исследования ПО. Но обозначение платы из каталога запчастей не доказывает тождество PCB revision, состава компонентов, панели и прошивки конкретного TESLA.

## Что подтверждено документами

### 1. Совпадение семейства платы

Сторонние каталоги запчастей для METZ 55MUC7000Z показывают:
- Main board: 5800-A9K53G-0P20;
- дополнительные обозначения: SK705TQKPL061 / 9K53G-01HC00-0108S.

Отдельная запись по SKYWORTH 55G3A указывает 5800-A9K53G-0P20 VER00.08 и SoC MT9602FAATFO. Это ещё одно подтверждение, что данное семейство 9K53G применялось в MT9602-телевизорах.

Ссылки:
- TVonderdelen METZ 55MUC7000Z complete set listing: https://tvonderdelen.nl/en/5800-a9k53g-0p20-2150011me-58-t55lv1-9p20-55muc7000z (the product card names mainboard `5800-A9K53G-0P20`, T-CON `58-T55LV1-9P20` and model `55MUC7000Z`; its own guidance says to check the board sticker, revision and connectors).
- GES METZ parts catalogue: https://www.ges.cz/metz/ (lists mainboard for Metz 55MUC7000Z as `5800-A9K53G-0P20`).
- SKYWORTH 55G3A 5800-A9K53G-0P20 VER00.08 / MT9602FAATFO: https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55g3a_shassi_main_board_5800_a9k53g_0p20_ver00_08/350-1-0-121041

Уровень вывода: сильная OEM/ODM-зацепка, но не доказательство полного совпадения платы TESLA и платы METZ.

### 2. 800Hz SMO в METZ 55MUC7000Z

Официальный техлист METZ 55MUC7000Z от 11.11.2020 указывает:
- Android 10.0;
- разрешение 3840×2160;
- Picture technology: 800Hz SMO;
- Display refresh rate: 50/60 Hz.

Техлист не расшифровывает SMO как конкретный ME/MC-алгоритм и не говорит прямо, что в модели есть управляемая MEMC. Поэтому 800Hz SMO нельзя автоматически приравнивать к интерполяции кадров.

Источник:
https://metzblue.com/fileadmin/Datasheet/MUC7000/55MUC7000Z_Data__Sheet_EN.pdf

### 3. MEMC в общем руководстве METZ Android TV

В официальном общем руководстве METZ Android TV U1899_40139_05 есть отдельный раздел 8.2.5 Motion Compensation (MEMC). В нём MEMC описывается как Motion Estimation / Motion Compensation. Для открытия меню указан путь:

MENU во время LIVE TV → More → Settings → TV Settings → Advanced Video → MEMC.

Источник:
https://metzblue.com/fileadmin/Support/Download/User_Manual/U1899_40139_05_Android_GB.pdf

Важно: руководство общее. В доступном тексте PDF нет точной модели 55MUC7000Z. Следовательно, оно доказывает наличие такого интерфейса у части Android TV METZ, но не доказывает его присутствие в конкретном MUC7000Z или TESLA S906.

### 4. Что реально доступно на официальном портале METZ

Официальная страница загрузок METZ содержит пользовательские руководства, краткие руководства, спецификации и инструкции по разборке. Для MUC7000 опубликован Quick Start Guide с названием G3A-9K5_G MUC7; это 13-страничный краткий документ, а не полный сервисный мануал и не пакет системного ПО.

Официальные страницы:
- User manuals: https://metzblue.com/support/downloads/user-manual
- Manuals: https://metzblue.com/support/downloads/manuals
- Disassembly instructions: https://metzblue.com/support/downloads/disassembly-instructions
- MUC7 Quick Start Guide: https://metzblue.com/fileadmin/Support/Download/User_Manual/MUC7000/MUC7_BDA_EN.pdf
- METZ 55MUC7000Z disassembly: https://metzblue.com/fileadmin/Support/Download/Demontage/Outside_DACH/U2199_40223_00_Disassembly_55MUC7000Z.pdf

В открытом официальном разделе загрузок не найден firmware image/package именно для 55MUC7000Z или платы 5800-A9K53G-0P20. Обновление через штатную OTA-функцию телевизора не является доступным для анализа бинарным файлом.

## Официальный механизм обновления METZ Android 10

Найдены две отдельные официальные сервисные инструкции Metz:

1. Инструкция OTA от 26.01.2022 прямо относится к Android 10 телевизорам серии MUC 7xxx, включая MUC7001 и MUC7111. В ней описано получение онлайн-пакета примерно 1,13 GB и указана контрольная дата ПО 25.12.2021. Это близкая серия, но документ не перечисляет 55MUC7000Z и тем более TESLA 55S906BUS как точные модели.
2. Общая инструкция USB-обновления Android 10 от 15.03.2021 сообщает, что пакет обычно передавался дилеру/сервисному технику службой Metz через WeTransfer. В документе указан пример архива MstarUpgrade_no_tvcerficatetvconfig_20210112 (1 069 238 KB), который после распаковки превращается в MstarUpgrade_no_tvcerficatetvconfig_20210112.bin (2 570 653 KB).

Эти документы показывают, что у Metz существовал закрытый сервисный канал выдачи крупных обновлений Android 10. Они **не содержат сам бинарный файл** и не доказывают, что пример пакета совместим с MT9602 или с платой TESLA 9K53G/55G7A. Название MstarUpgrade само по себе не является идентификатором совместимого SoC или платы.

Ссылки на официальные документы:
- MUC 7xxx Android 10 OTA procedure (MUC7001/MUC7111 series): https://metzblue.com/fileadmin/Support/Download/Handbuecher_EV/Android_10/A10_NFF_SW_pruefen_und_OTA-Update_25_Dez_2021.pdf
- METZ Android 10 USB update procedure and example package name: https://metzblue.com/fileadmin/Support/Download/Handbuecher_EV/Android_10/A10_Software-Update_ueber_USB.pdf

У TESLA Factory Menu на доступном скриншоте поле Customer ID показывает METZ CONSUMER ELECTRONICS GMBH, а Brand — TESLA. Это усиливает обоснованность обращения к Metz/Skyworth за точным сервисным пакетом по board version 9K53G_55G7A_V001_20200921 и firmware A.10.0.0_9602_H_EU_0.0.1. Но совпадение Customer ID не даёт разрешения запускать чужое обновление.

**Практическое решение:** искать у Metz/сервисного поставщика пакет строго для TESLA S906 / 9K53G / 55G7A / MT9602 / panel 7694-55G7A0-TB01 либо получить donor package MUC7 только для офлайн-извлечения и анализа после подтверждения совместимости. Не запускать найденный пример MstarUpgrade и не пытаться использовать его как универсальный образ.

## Почему нельзя просто прошить METZ в TESLA

Даже при близком номере шасси могут отличаться:
- ревизия mainboard и распиновка отдельных разъёмов;
- LCD open-cell, T-CON, тайминги и настройки V-by-One;
- PQ/AQ таблицы, EDID, overscan и региональные конфигурации;
- bootloader, разделы eMMC, Android build и DRM-компоненты;
- панельные и звуковые параметры.

У TESLA указана Panel Version 7694-55G7A0-TB01 и PQ Version SKY_7694-55G7A0-TB01_V001_20200713. Для METZ 55MUC7000Z сторонние карточки запчастей указывают RDL550WY, но точная open-cell и T-CON конкретного экземпляра по этим карточкам не подтверждены.

Поэтому нельзя использовать прошивку целиком, заводской eMMC-дамп или чужие T-CON/PQ данные как средство эксперимента. Полный eMMC-дамп SKYWORTH 55G3A, опубликованный в ремонтном архиве, содержит идентификаторы конкретного телевизора и DRM-ключи HDCP/Widevine; это не безопасный firmware package для TESLA.

## Официальный контакт METZ для получения ПО

На официальной странице отказа от ответственности по Software Update LCD/LED-TV METZ указывает, что соответствующее программное обеспечение можно получить через Kundenservice по адресу support-ce@metz-ce.de. Официальная контактная страница указывает техническую горячую линию +49 911 9706 181 (понедельник–пятница, 9:00–17:00).

Поскольку заводской экран TESLA S906 показывает Customer ID METZ CONSUMER ELECTRONICS GMBH, обоснованно запросить у METZ точный пакет/сервисную документацию именно для:
- TESLA S906 / 55S906BUS;
- 9K53G / 55G7A, Board Version 9K53G_55G7A_V001_20200921;
- MTK9602;
- A.10.0.0_9602_H_EU_0.0.1;
- Panel 7694-55G7A0-TB01_V003_20200813;
- PQ SKY_7694-55G7A0-TB01_V001_20200713.

Подготовлен отдельный шаблон запроса на английском и немецком: [METZ_SERVICE_REQUEST_RU.md](METZ_SERVICE_REQUEST_RU.md). В нём запрашивается не прошивка чужого MUC7000Z для установки, а подтверждение точной совместимости, сервисный пакет для этой TESLA и документация MEMC/ME/MC. К обращению достаточно приложить заводские экраны после скрытия уникальных MAC/HashKey/NFX ESN/serial/Android ID; полный eMMC-дамп отправлять не нужно.

Источники:
- Официальная информация METZ о предоставлении Software Update через Kundenservice: https://metz-ce.de/support/downloads/software/haftungsausschluesse/haftungsausschluss-6-1-1
- Официальный контакт METZ: https://metz-ce.de/kontakt

## Что именно нужно извлечь из донорской прошивки, если найдётся официальный пакет

Только после получения проверенного пакета для точной платы и без прошивки на TESLA:
1. определить формат package и таблицу разделов;
2. извлечь system/vendor, boot и device-tree образы офлайн;
3. сравнить список vendor-библиотек и HAL, init rc, Binder services, display/PQ config;
4. искать документированные MEMC/ME/MC capabilities, а не только слова PQ или AI-PQ;
5. сопоставить donor board ID, panel ID, refresh modes и input routes с TESLA;
6. если реальный engine подтверждён — реализовать provider через точный OEM API и проверить Android video, YouTube/DRM и HDMI отдельно.

Никакой донорский бинарный файл не должен записываться на телевизор в рамках такой разведки.

## Проверка на самом TESLA без Factory Menu

Общий METZ manual даёт безопасную пользовательскую проверку:
LIVE TV → MENU → More → Settings → TV Settings → Advanced Video → MEMC.

Если пункт существует в меню TESLA, это будет подтверждением наличия OEM MEMC UI в данной сборке. Само по себе меню ещё не докажет:
- что оно создаёт промежуточные кадры;
- что эффект работает в LAMPA/ViMu;
- что DRM YouTube проходит через тот же engine;
- что обрабатывается Xbox HDMI;
- что нагрузка CPU/GPU мала.

Пункт Factory Menu MEMC LD run led оставлять в исходном состоянии. В обсуждении родственной Skyworth G2A пользователь сообщал, что переключение этого пункта не добавило плавности и новых настроек. Это не тест TESLA, но подтверждает, почему его нельзя считать доказанным MEMC-переключателем.

## Текущий инженерный статус

| Вопрос | Статус |
|---|---|
| METZ MUC7 использует родственную 9K53G-платформу | Поддержано каталогами плат |
| METZ 55MUC7000Z имеет 800Hz SMO | Подтверждено официальным техлистом |
| 800Hz SMO точно означает hardware MEMC | Не подтверждено |
| В части Android TV METZ есть MEMC UI | Подтверждено общим руководством |
| MEMC UI присутствует на TESLA S906 | Не проверено |
| В TESLA 9K53G/55G7A есть dedicated ME/MC engine | Не подтверждено |
| Известен точный vendor API/driver TESLA | Не найден |
| Найден официальный бинарный firmware package MUC7000Z | Не найден |
| Системная MEMC включена на TESLA | Нет |

Следующий технический шаг — read-only сбор реальных vendor-компонентов и служб с TESLA, затем сравнение с документированным OEM-пакетом, если его удастся получить. До подтверждения backend не создаётся интерфейс, который ложно сообщает MEMC Enabled.
