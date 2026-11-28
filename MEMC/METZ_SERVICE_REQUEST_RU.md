# Запрос в сервис METZ: точная прошивка TESLA S906 / 9K53G-55G7A

## Почему обращение обосновано

На заводском экране конкретного TESLA S906 указаны:
- Brand: TESLA;
- Customer ID: METZ CONSUMER ELECTRONICS GMBH;
- Core/Board: 9K53G / 55G7A;
- Board Version: 9K53G_55G7A_V001_20200921;
- SoC family / software prefix: MediaTek MTK9602;
- System Version: A.10.0.0_9602_H_EU_0.0.1;
- Panel Version: 7694-55G7A0-TB01_V003_20200813;
- PQ Version: SKY_7694-55G7A0-TB01_V001_20200713;
- Android 10, build QTG3.200617.002.

Официальный отказ от ответственности METZ по ПО LCD/LED TV указывает, что соответствующее программное обеспечение можно получить через Kundenservice METZ: support-ce@metz-ce.de. Официальная контактная страница METZ указывает техническую горячую линию +49 911 9706 181 (пн–пт, 9:00–17:00).

Источники:
- https://metz-ce.de/support/downloads/software/haftungsausschluesse/haftungsausschluss-6-1-1
- https://metz-ce.de/kontakt

## Рекомендуемый запрос (английский)

**Subject:** Request for official service firmware / BSP information — TESLA S906, board 9K53G/55G7A, MTK9602

Dear METZ Support Team,

I own a TESLA S906 / 55S906BUS television. Its Factory Menu identifies METZ CONSUMER ELECTRONICS GMBH as the Customer ID and reports the following hardware and software identifiers:

- Core/Board: 9K53G / 55G7A
- Board Version: 9K53G_55G7A_V001_20200921
- SoC family: MediaTek MTK9602
- System Version: A.10.0.0_9602_H_EU_0.0.1
- Panel Version: 7694-55G7A0-TB01_V003_20200813
- PQ Version: SKY_7694-55G7A0-TB01_V001_20200713
- Android version: 10

Could you please confirm whether METZ has an official service firmware package, vendor BSP, or service documentation for this exact TESLA S906 / 9K53G/55G7A configuration?

I am specifically looking for:
1. The correct official USB/service firmware package for this exact board and panel revision, if one is available.
2. The matching release notes and compatibility matrix.
3. Documentation confirming whether this configuration contains a real hardware MEMC / Motion Estimation and Motion Compensation engine.
4. If MEMC is supported, the documented user-menu path and supported video input routes (Android video, protected streaming video, and HDMI).

I am not requesting firmware for a different METZ model to be installed on this TESLA. I will not flash a donor firmware image without explicit confirmation of exact hardware compatibility. An offline service package or documentation for analysis would be sufficient.

Thank you.

Best regards,

[Your name]

## Рекомендуемый запрос (немецкий)

**Betreff:** Anfrage zu offizieller Service-Firmware / BSP – TESLA S906, Mainboard 9K53G/55G7A, MTK9602

Sehr geehrtes METZ-Support-Team,

ich besitze einen Fernseher TESLA S906 / 55S906BUS. Im Factory Menu wird METZ CONSUMER ELECTRONICS GMBH als Customer ID angezeigt. Die Geräteinformationen lauten:

- Core/Board: 9K53G / 55G7A
- Board Version: 9K53G_55G7A_V001_20200921
- SoC-Familie: MediaTek MTK9602
- System Version: A.10.0.0_9602_H_EU_0.0.1
- Panel Version: 7694-55G7A0-TB01_V003_20200813
- PQ Version: SKY_7694-55G7A0-TB01_V001_20200713
- Android-Version: 10

Könnten Sie bitte bestätigen, ob es eine offizielle Service-Firmware, ein Vendor-BSP oder eine Service-Dokumentation für genau diese TESLA-S906-Konfiguration mit Mainboard 9K53G/55G7A gibt?

Besonders benötige ich:
1. Falls verfügbar, das passende offizielle USB-/Service-Firmwarepaket für genau diese Board- und Panel-Revision.
2. Die zugehörigen Versionshinweise und Kompatibilitätsinformationen.
3. Eine Bestätigung, ob diese Konfiguration über eine echte Hardware-MEMC-Funktion (Motion Estimation / Motion Compensation) verfügt.
4. Falls MEMC unterstützt wird: den dokumentierten Menüpfad und die unterstützten Signalwege (Android-Video, geschützte Streaming-Wiedergabe und HDMI).

Ich möchte keine Firmware eines anderen METZ-Modells auf diesem TESLA installieren. Ohne ausdrückliche Bestätigung der Hardware-Kompatibilität werde ich keine Fremd-Firmware flashen. Eine Service-Datei oder technische Dokumentation zur Offline-Analyse wäre ausreichend.

Vielen Dank im Voraus.

Mit freundlichen Grüßen

[Ihr Name]

## Что приложить

Приложить только заводские экраны Detail Info & Order Settings и About device, где видны board/software/panel/PQ версии. Перед отправкой скрыть Wi‑Fi MAC, LAN MAC, Customer ID, HashKey, NFX ESN, Android ID, серийный номер и другие уникальные сетевые/DRM идентификаторы. Не отправлять полный eMMC-дамп.

## Ожидаемый результат

Нужен ответ METZ о точной поддержке этой платы:
- если будет предоставлен официальный пакет — сначала проверить формат, подпись/контрольную сумму, разделы и board/panel IDs офлайн;
- если подтвердят MEMC — запросить сервисное описание engine/API и входных маршрутов;
- если MEMC аппаратно отсутствует — прекратить поиск программного «включателя», поскольку он не создаст недостающий ME/MC-блок.
