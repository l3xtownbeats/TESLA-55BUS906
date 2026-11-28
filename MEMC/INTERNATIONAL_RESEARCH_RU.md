# Международное исследование TESLA 55S906BUS / SKYWORTH / MEMC

Дата: 29 ноября 2026  
Объект: TESLA 55S906BUS / Tesla S906, Android TV 10, MT9602  
Цель: найти за пределами локальной документации данные об OEM-платформе, LCD-модуле, open-cell, T-CON и возможности настоящей MEMC.

> Объём исследования — найденные и проверенные открытые зарубежные источники (официальные страницы производителей, сервисные документы, Panelook, каталоги запчастей, ремонтные базы и материалы по rebrand-моделям). Формулировка «весь интернет» буквально невыполнима: закрытые сервисные порталы, платные BOM и неиндексированные документы могут содержать дополнительные сведения.

## 1. Идентификаторы именно этого телевизора

По данным сервисного экрана и отчёта пользователя:

| Поле | Значение |
|---|---|
| Торговая модель | TESLA 55S906BUS |
| Сервисная модель | Tesla S906 |
| Android | 10 / API 29 |
| SoC / firmware identity | MediaTek MT9602 |
| Firmware | A.10.0.0_9602_H_EU_0.0.1 |
| Core / Board | 9K53G / 55G7A |
| Panel Version | 7694-55G7A0-TB01_V003_20200813 |
| PQ Version | SKY_7694-55G7A0-TB01_V001_20200713 |
| Панель по спецификации TESLA | 3840×2160, 60 Hz |
| Память / CPU / GPU | 2 GB / 4× Cortex-A53 / Mali-G52 |

Ключевой идентификатор для поиска по документации SKYWORTH — не только модель TESLA, а связка **9K53G / 55G7A / 7694-55G7A0-TB01 / SKY_...**.

## 2. Насколько доказана связь с SKYWORTH

### 2.1. Почти совпадающий код LCD-модуля

В инженерном документе SKYWORTH по модульной платформе есть таблица комплектующих с позицией:

- тип: 55-дюймовый LCD module, 3840×2160, LED backlight;
- платформенный код: **7694-55G7A0-TB00**;
- модель в строке таблицы: **55G7A0**;
- производитель/поставщик: Shenzhen Chuangwei-RGB Electronics / SKYWORTH-RGB.

В Factory Menu TESLA записано **7694-55G7A0-TB01**. Совпадает вся основная часть номера, отличается завершающая ревизия **TB00 → TB01**.

Это сильная прямая улика общего семейства модулей SKYWORTH. Но она **не доказывает одинаковую комплектацию**: TB01 может отличаться open-cell, T-CON, подсветкой, шлейфами, BOM и настройками.

Источник: SKYWORTH Engineering Evaluation, appendix / parts table, строки 661–667:  
https://www.scribd.com/document/813057560/Skyworth-1st-Order-2021-CX-55UD961-Panel-Specification-7694-55G3A0-KL02

### 2.2. Семейство mainboard 9K53G и rebrand-модели

В зарубежных ремонтных каталогах встречаются телевизоры SKYWORTH и rebrand-модели на близких обозначениях mainboard:

- **SKYWORTH 55G3A** — mainboard 5800-A9K53G-0P20; в карточке дампа указан MT9602FAATFO. Это подтверждает существование платформы SKYWORTH 9K53G на том же классе SoC, но не идентичность плате TESLA 9K53G/55G7A.  
  https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55g3a_shassi_main_board_5800_a9k53g_0p20_ver00_08/350-1-0-121041

- **SKYWORTH 55SUD9300F** — mainboard 5800-A9K53G-1PXX, CPU MT9602FAATDB. Это ещё один вариант семейства 9K53G с MT9602, а не готовая замена для TESLA.  
  https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55sud9300f_shassi_main_board_5800_a9k53g_1pxx/350-1-0-167401

- **KOGAN KALED55TU9210SKA / TU9220SKA** — австралийские каталоги деталей указывают mainboard 5800-A9K53G-0P10 и open-panel family RDL550WY. Сами продавцы предупреждают, что даже одинаковый PCB number может иметь разные прошивки и несовместимые варианты.  
  https://www.mxmee.com.au/index.php?product_id=16397&route=product%2Fproduct  
  https://www.mxmee.com.au/index.php?product_id=16507&route=product%2Fproduct

- **Artel 55AU20K** — ремонтная запись называет её Skyworth-origin / rebrand и указывает mainboard 5800-A9K53G-1PXX, open-cell HV550QUB-F70 Rev2.0. Это пользовательская ремонтная запись, а не официальный документ изготовителя.  
  https://remont-aud.net/dump/lcd_pdp_tv/prochee/artel_55au20k_shassi_main_board_5800_a9k53g_1pxx/248-1-0-152440

- **Coocaa 55S5G** — руководство пользователя приводит внутреннюю платформенную модель 55G22-9K53G. Это дополнительный пример семейства 9K53G в телевизорах бренда Coocaa/SKYWORTH, но не доказательство идентичной платы или видеотракта.  
  https://www.manualslib.com/manual/4168949/Coocaa-S5-Series-55s5g.html

### 2.3. Неоднозначная запись о самой TESLA

В одной ремонтной базе именно для TESLA 55S906BUS указано шасси **9K53K** и панель RDL550WY. Это расходится с данными Factory Menu конкретного экземпляра, где указано **9K53G / 55G7A**. Вероятные объяснения — ошибка в базе, другая ревизия, другая региональная сборка или неточное поле шасси. Пока приоритет у сервисного экрана самого телевизора.

Источник:  
https://remont-aud.net/dump/lcd_pdp_tv/po_shassi/tesla_55s906bus_shassi_main_board_9k53k/335-1-0-150809

### Вывод по OEM

Связь TESLA с SKYWORTH/Chuangwei-RGB — **высоковероятная OEM/ODM-связь**, а не только визуальное сходство:
- префикс SKY_ в PQ Version;
- семейство 55G7A;
- номер TB01, почти совпадающий с SKYWORTH TB00;
- платы 9K53G на MT9602 в других телевизорах SKYWORTH и rebrand-моделях.

Однако прошивки и платы 55G3A, 55SUD9300F, Kogan, Artel и Coocaa нельзя считать совместимыми с TESLA только по совпадению семейства.

## 3. Что известно о матрице

### 3.1. RDL550WY не означает одну конкретную LCD-ячейку

Открытые сервисные документы показывают, что в семействе RDL550WY встречаются разные open-cell:

- SKYWORTH 55G3A, модуль **7694-55G3A0-KL00**: сервисная спецификация прямо указывает LG Display open-cell **LC550EQC-SMA4**. В приложении документа таблица связывает RDL550WY с LGD LC550EQC-SMA4.  
  https://www.scribd.com/document/813057560/Skyworth-1st-Order-2021-CX-55UD961-Panel-Specification-7694-55G3A0-KL02

- Другие телевизоры Chuangwei-RGB / NOBLEX DR55X8580 на другом шасси: ремонтный форум указывает BOE **HV550QUB-F70 Rev2.0**. Это другой проект, а не TESLA TB01.  
  https://www.mundotecnico.info/viewtopic.php?t=26117

Соответственно:
- LG LC550EQC-SMA4 — IPS;
- BOE HV550QUB-F70 — ADS (IPS-подобная широкоугольная технология);
- по коду RDL550WY нельзя выбрать между LG и BOE.

### 3.2. Panelook и встроенная MEMC-схема

Panelook указывает для двух конкретных моделей open-cell:
- LG Display LC550EQC-SMA4 — базовая частота 60 Hz; в таблице также указаны варианты «120 Hz (60 Hz Input): Embedded MEMC Circuit» и «240 Hz (60 Hz Input): Embedded MEMC Circuit».
- BOE HV550QUB-F70 и отдельные Rev2.0/Rev3.0 — похожая строка про Embedded MEMC Circuit при входе 60 Hz.

Страницы:
- LG LC550EQC-SMA4: https://www.panelook.com/index.php/LCD%20Monitor/LCD%20Monitor/LC550EQC-SMA4_LG_Display_55_CELL_parameter_47184.html
- BOE HV550QUB-F70: https://www.panelook.com/modeldetail.php?id=71450
- BOE Rev2.0: https://www.panelook.com/HV550QUB-F70_Rev2.0_BOE_55_CELL_parameter_71451.html

Важные оговорки:
1. Panelook — агрегатор панельных характеристик; сам сайт предупреждает, что спецификации внесены его инженерами по datasheet и точность полностью не гарантируется.
2. Запись о возможной MEMC-схеме в отдельной open-cell не доказывает, что именно эта ревизия установлена в TESLA.
3. Даже если open-cell содержит такую схему/возможность, конечный телевизор должен иметь подходящий T-CON, разводку, тактовые режимы и управляющий протокол. Наличие панели не гарантирует наличие включённой MEMC в телевизионном тракте.

### 3.3. T-CON номера, которые встречаются рядом с этим семейством

В каталоге запчастей M.E.R.Y.O.S.A.B:
- T-CON **5800-T55LV1-9P30**;
- альтернативные маркировки 9P10 и 9P00;
- заявленная совместимость с LG LC550EQC-SMA4 и RDL550WY;
- перечислены некоторые модели SKYWORTH, Coocaa, Hyundai, Harper и Metz.

В австралийской продаже деталей для Kogan:
- T-CON **5800-T55LV1-9P20**;
- panel RDL550WY с кодами LD0-A05 / LD0-A08.

Источники:
- https://meryosab.com/product/t-con-%D0%BF%D0%BB%D0%B0%D1%82%D0%B0-5800-t55lv1-9p30-lc550eqc-sma4/
- https://www.mxmee.com.au/index.php?product_id=16396&route=product%2Fproduct
- https://www.mxmee.com.au/index.php?product_id=16507&route=product%2Fproduct

Это **каталоги запасных частей**, не схема TESLA TB01. Ни 9P30, ни 9P20 пока не подтверждены в конкретном экземпляре TESLA. Более того, совместимость по RDL550WY не доказывает, что T-CON содержит MEMC или может синтезировать кадры.

## 4. Самое сильное отрицательное свидетельство по близкой платформе SKYWORTH

Найден сервисный документ **9K54B-55G7A / MT9602_G7A Project (2020)**. В его таблице технических характеристик прямо написано:
- Product Name: 9K54B-55G7A;
- chassis: 9K54B;
- solution: MT9602;
- 55-inch;
- panel manufacturer: Skyworth;
- CPU A53×4 1.5GHz;
- GPU Mali-G52;
- DDR 2GB;
- **2.12 MEMC — No**.

Дальше документ задаёт open-cell BOE HV550QUB-F70, T-CON built into open-cell — No, refresh frequency 50/60Hz; в поддержке HDMI/видео указаны 4K24/25/30/50/60, а 4K100/120 — No.

Это очень близкий проект — тот же 55G7A, MT9602 и основные компоненты. Но chassis 9K54B не равен пользовательскому Core/Board 9K53G/55G7A, поэтому это **сильный ориентир, но не окончательный ответ для TESLA**.

Источники:
- MEMC No / модель MT9602_G7A: https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- Panel / BOE / 50-60Hz: тот же документ, раздел 6.1–6.3.
- 4K100/120 No: тот же документ, раздел 7.4.8.

## 5. SoC: MT9602 против MT9612 — критически важное различие

Официальная страница MediaTek для MT9602 заявляет:
- Cortex-A53 ×4;
- Mali-G52;
- максимум 2 GB RAM;
- дисплей 4K;
- видеодекодирование до 4K60;
- AI-PQ и AI-AQ.

На этой странице MEMC не заявлена:
https://www.mediatek.com/products/pentonic/mt9602

Для сравнения, официальная страница **MT9612** явно пишет «MEMC capability» и перечисляет **4K60 MEMC**:
https://www.mediatek.com/products/pentonic/mt9612

Поэтому нельзя брать функции MT9612 и переносить их на MT9602. Также нельзя считать AI-PQ эквивалентом MEMC: улучшение качества изображения и motion estimation / motion-compensated frame interpolation — разные операции.

Технический white paper MediaTek ClearMotion описывает цепочку motion estimation → motion vector processing → motion-compensated interpolation:
https://www.mediatek.com/hubfs/MediaTek%20Assets/Pdfs/White_Papers/ClearMotion.pdf?hsLang=en

## 6. Factory Menu: UART и PQ COM

В сервисном руководстве MT9602 для других телевизоров:
- UART On/Off — при включении можно подключить serial port к сервисному инструменту;
- PQ COM On/Off — только булевый параметр; протокол, команды и функция MEMC не раскрыты;
- есть предупреждение, что Factory Menu различается по заказчикам/регионам, и значения нельзя менять без необходимости.

Это не MEMC API. Не включать UART/PQ COM наугад и не отправлять неизвестные команды.

Источник: https://www.scribd.com/document/620624153/MT9602-US-Service-Manual-V1-0-2020-3-27-1

## 7. Практический итог по требованию пользователя

| Требуемый источник | Что нужно для настоящей MEMC | Статус |
|---|---|---|
| LAMPA → ViMu | Motion estimation + interpolation в активном видеотракте ТВ или плеера | OEM backend не найден |
| LAMPA → TorrServe → ViMu | То же; TorrServe лишь источник/сервер видео и сам по себе не создаёт MEMC | OEM backend не найден |
| Встроенный YouTube | MEMC должен работать после Android/DRM video plane на уровне общего ТВ-видеотракта | Не подтверждено |
| Xbox HDMI | MEMC должен стоять после HDMI receiver до панели; Android APK HDMI не перехватит | Не подтверждено |

Даже если open-cell окажется вариантом с embedded MEMC, это само по себе не решит задачу: нужно доказать, что соответствующая схема реально установлена и используется, есть её управление, и все входы (Android video, YouTube/DRM, HDMI) направляются через неё.

## 8. Что проверять дальше — без риска для ТВ

Приоритет такой:

1. Найти точную сервисную спецификацию / BOM **7694-55G7A0-TB01** (а не TB00, KL00 или иной модуль).
2. Установить точную open-cell модель и ревизию: LG LC550EQC-SMA4 или BOE HV550QUB-F70 либо другая.
3. Установить маркировку фактического T-CON/контроллера и его ревизию.
4. Получить точную схему платы **9K53G/55G7A** и проверить наличие отдельного motion processor / scaler либо MEMC-управления в MT9602 vendor PQ path.
5. Только после этого искать документированный OEM API / serial / I²C protocol. Не угадывать регистры и не менять Factory Menu.

Если телевизор уже вскрыт мастером, достаточно чётких фото наклеек open-cell/T-CON и номера mainboard. Не нужно специально снимать матрицу или разбирать стекло ради этого исследования.

Для проверки программной части есть read-only скрипт:
[`collect_pq_backend_report.ps1`](collect_pq_backend_report.ps1). Он собирает доступные Android/vendor службы и имена файлов; он не изменяет ТВ и не доказывает отсутствие закрытого backend, если совпадений нет.

## 9. Что запрещено считать подтверждением

- совпадение внешнего корпуса с SKYWORTH;
- совпадение одного префикса 9K53G;
- совпадение семейства RDL550WY без cell part number;
- Panelook строка Embedded MEMC для другой ревизии open-cell;
- AI-PQ;
- пункт Factory Menu «MEMC LD run led»;
- простой список PQ/Video/UART сервисов;
- прошивка от SKYWORTH 55G3A / Kogan / Artel / Coocaa;
- eMMC dump другого телевизора.

Сторонние полные eMMC dumps могут содержать serial, MAC, HDCP/Widevine keys и панельную калибровку. Не прошивать их в TESLA.

## 10. Использованные зарубежные источники

### Производители / технические документы
- TESLA 55S906BUS official specification: https://tesla.info/wp-content/uploads/2021/04/Tesla-TV-55S906BUS-specifications-ENG-1.pdf
- MediaTek MT9602 official: https://www.mediatek.com/products/pentonic/mt9602
- MediaTek MT9612 official: https://www.mediatek.com/products/pentonic/mt9612
- MediaTek ClearMotion white paper: https://www.mediatek.com/hubfs/MediaTek%20Assets/Pdfs/White_Papers/ClearMotion.pdf?hsLang=en
- SKYWORTH 9K54B-55G7A MT9602 service document: https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- SKYWORTH 55G3A LCM evaluation/specification: https://www.scribd.com/document/813057560/Skyworth-1st-Order-2021-CX-55UD961-Panel-Specification-7694-55G3A0-KL02
- MT9602 service manual / Factory OSD reference: https://www.scribd.com/document/620624153/MT9602-US-Service-Manual-V1-0-2020-3-27-1

### Open-cell databases
- LG Display LC550EQC-SMA4: https://www.panelook.com/index.php/LCD%20Monitor/LCD%20Monitor/LC550EQC-SMA4_LG_Display_55_CELL_parameter_47184.html
- BOE HV550QUB-F70: https://www.panelook.com/modeldetail.php?id=71450
- BOE HV550QUB-F70 Rev2.0: https://www.panelook.com/HV550QUB-F70_Rev2.0_BOE_55_CELL_parameter_71451.html

### Parts catalogues / rebrand evidence
- T-CON 5800-T55LV1-9P30: https://meryosab.com/product/t-con-%D0%BF%D0%BB%D0%B0%D1%82%D0%B0-5800-t55lv1-9p30-lc550eqc-sma4/
- Kogan T-CON 5800-T55LV1-9P20: https://www.mxmee.com.au/index.php?product_id=16396&route=product%2Fproduct
- Kogan board 5800-A9K53G-0P10: https://www.mxmee.com.au/index.php?product_id=16397&route=product%2Fproduct
- SKYWORTH 55G3A mainboard 5800-A9K53G-0P20 / MT9602: https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55g3a_shassi_main_board_5800_a9k53g_0p20_ver00_08/350-1-0-121041
- SKYWORTH 55SUD9300F mainboard 5800-A9K53G-1PXX: https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55sud9300f_shassi_main_board_5800_a9k53g_1pxx/350-1-0-167401
- NOBLEX / BOE RDL550WY discussion: https://www.mundotecnico.info/viewtopic.php?t=26117
- TESLA 55S906BUS repair database entry (conflicting 9K53K label): https://remont-aud.net/dump/lcd_pdp_tv/po_shassi/tesla_55s906bus_shassi_main_board_9k53k/335-1-0-150809
- COOKAA 55S5G manual (internal 55G22-9K53G): https://www.manualslib.com/manual/4168949/Coocaa-S5-Series-55s5g.html

## 11. Итоговый вердикт

**OEM/ODM-происхождение SKYWORTH — подтверждается с высокой вероятностью.**  
**Семейство LCD-модулей 7694-55G7A0 — найдено в документации SKYWORTH; TESLA TB01 близок к SKYWORTH TB00, но ревизии не доказаны взаимозаменяемыми.**  
**LG IPS или BOE ADS для конкретного телевизора — пока не установлено.**  
**Embedded MEMC у некоторых вариантов open-cell RDL550WY — потенциальная аппаратная зацепка, но не доказательство включённой MEMC в TESLA.**  
**Рабочий OEM MEMC backend и глобальное управление LAMPA/ViMu, YouTube и Xbox HDMI — пока не подтверждены.**

Следующий решающий документ — BOM / service specification для exact module **7694-55G7A0-TB01** и точной mainboard **9K53G/55G7A**.

# ADDENDUM 12 — METZ 55MUC711Z / 55MUC7000Z

Дата дополнения: 29.11.2026

## 12.1. Точный METZ 55MUC711Z: LG open-cell и T-CON

На польской карточке запчасти с точным обозначением **METZ 55MUC711Z** указан комплект:
- LCD/open-cell: **LG Display LC550EQC-SMA4**;
- T-CON: **5800-T55LV1-9P20**;
- продавец описывает телевизор с повреждённой матрицей, который включался, показывал изображение и имел подсветку.

Источник: https://allegro.pl/produkt/lc550eqc-sma4-5800-t55lv1-9p20-metz-55muc711z-1d09cce9-00ed-40db-89a5-a748caf51b4b

Это конкретная зацепка по точному Metz 55MUC711Z, но источник — объявление продавца запчастей, а не заводской BOM Metz. Считать его сильным независимым свидетельством можно; окончательным подтверждением заводской комплектации — нет.

## 12.2. Mainboard 5800-A9K53G-0P20 в METZ

Европейские каталоги запчастей указывают **5800-A9K53G-0P20** для METZ 55MUC7000Z:
- AME/KTS дополнительно указывает номера SK705TQKPL061 / 9K53G-01HC00-0108S;
- тип панели указан RDL550WY (LN0-0AH);
- TVOnderdelen указывает комплект 5800-A9K53G-0P20 + 2150011ME- / 58-T55LV1-9P20 для 55MUC7000Z.

Источники:
- https://www.ame.cz/Elektronika/Dily-pro-TV-LCD-Monitory/Zakladni-deska-main-board/LCD-modul-zakladni-deska-Metz-55MUC7000Z-Main-board-5800-A9K53G-0P20-SK705TQKPL061-9K53G-01HC00-0108S-d158082543
- https://tvonderdelen.nl/en/5800-a9k53g-0p20-2150011me-58-t55lv1-9p20-55muc7000z

Для METZ 55MUC7111Z (обрати внимание: модель из официального руководства содержит две единицы подряд) также есть торговый листинг mainboard 5800-A9K53G-0P20. Это отдельная запись; модели 55MUC711Z и 55MUC7111Z автоматически не объединяем.

## 12.3. Сильное совпадение с SKYWORTH 55G3A

SKYWORTH 55G3A использует:
- mainboard **5800-A9K53G-0P20 VER00.08**;
- SoC **MT9602FAATFO**;
- 4K panel;
- eMMC Toshiba THGBMJG8C2LBAIL 32 GB по данным ремонтной записи.

Источник:
https://remont-aud.net/dump/lcd_pdp_tv/skyworth/skyworth_55g3a_shassi_main_board_5800_a9k53g_0p20_ver00_08/350-1-0-121041

Итак, один и тот же номер mainboard встречается у SKYWORTH 55G3A и METZ 55MUC7000Z. Для Metz 55MUC711Z отдельно найдена связка LG LC550EQC-SMA4 + T-CON 5800-T55LV1-9P20. Это укрепляет общую OEM-платформенную связь семейства SKYWORTH 9K53G. Но ревизии платы, загрузчик и firmware должны быть сопоставлены отдельно.

## 12.4. LG LC550EQC-SMA4 — самая интересная MEMC-зацепка

Panelook для **LG Display LC550EQC-SMA4** указывает:
- native frame rate **60 Hz**;
- **120 Hz (60 Hz Input): Embedded MEMC Circuit**;
- **240 Hz (60 Hz Input): Embedded MEMC Circuit**;
- IPS, normally black, transmissive;
- типичная контрастность 1300:1.

Источник:
https://www.panelook.com/index.php/LCD%20Monitor/LCD%20Monitor/LC550EQC-SMA4_LG_Display_55_CELL_parameter_47184.html

Это интересно, поскольку именно LC550EQC-SMA4 указан для METZ 55MUC711Z. Получена конкретная аппаратная зацепка для сравнения с TESLA 7694-55G7A0-TB01.

Но запись Embedded MEMC Circuit в базе панели **не доказывает**, что:
- конкретная TESLA использует эту open-cell;
- MEMC-схема установлена/подключена в фактическом модуле;
- mainboard 5800-A9K53G-0P20 умеет включать её на TESLA firmware;
- MEMC обрабатывает YouTube/DRM и HDMI Xbox.

## 12.5. METZ 55MUC7000Z официально указывает 800Hz SMO

Официальный лист Metz 55MUC7000Z от 11.11.2020 указывает:
- 3840×2160;
- display refresh **50/60 Hz**;
- Picture technology **800Hz SMO**;
- Android 10;
- режимы изображения User / Standard / Sport / Vivid / Movie.

Официальный PDF:
https://metzblue.com/fileadmin/Datasheet/MUC7000/55MUC7000Z_Data__Sheet_EN.pdf

В доступном официальном листе термин SMO не расшифрован и не описан как отдельная настройка MEMC. Поэтому 800Hz SMO нельзя объявить доказательством кадровой интерполяции. Это полезная зацепка: Metz продавал улучшение движения на очень близкой MT9602/9K53G-платформе; следует искать user/service manuals, где раскрывается SMO, настройки и режимы изображения.

## 12.6. Обновлённая кандидатная цепочка

**SKYWORTH 55G3A / METZ 55MUC7000Z / METZ 55MUC711Z → семейство 5800-A9K53G-0P20 → MT9602-class mainboard → 5800-T55LV1-9P20 T-CON → LG LC550EQC-SMA4 (для конкретного METZ 55MUC711Z по карточке запчасти).**

В TESLA 55S906BUS указан **7694-55G7A0-TB01**, близкий к SKYWORTH **7694-55G7A0-TB00**. Решающий вопрос: установлена ли в TESLA та же LG LC550EQC-SMA4 или другая open-cell RDL550WY, и какой T-CON фактически стоит в TB01.

Если TESLA действительно имеет LC550EQC-SMA4 и совместимый MEMC/T-CON тракт, дальнейшее исследование OEM firmware / PQ control path становится особенно перспективным. До подтверждения T-CON и mainboard нельзя прошивать Metz/Skyworth firmware или менять panel settings.


## 13. Официальное руководство Metz Android TV: реальный пункт меню MEMC

Найдено официальное руководство Metz Android TV, документ **U1899_40139_05**. В нём есть раздел **8.2.5 Motion Compensation (MEMC)**, объяснение Motion Estimation / Motion Compensation и путь меню:

`MENU → More → Settings → TV Settings → Advanced Video → MEMC`

Официальный источник:
https://metzblue.com/fileadmin/Support/Download/User_Manual/U1899_40139_05_Android_GB.pdf

Это принципиально важнее рекламного индекса 800Hz SMO: Metz документировал реальный пункт управления MEMC по крайней мере в части своих Android TV прошивок.

**Ограничение:** найденное общее руководство не перечисляет однозначно модели 55MUC7000Z, 55MUC711Z/55MUC7111Z и не доказывает, что этот раздел присутствует в Tesla с прошивкой MT9602. Поэтому оно является OEM UI/backend зацепкой, а не подтверждением работающего MEMC в конкретном аппарате.

### Немедленная проверка на TESLA

Проверить, существует ли этот пункт в текущем интерфейсе:
`MENU → Ещё → Настройки → Настройки ТВ → Расширенное видео → MEMC`.

Перевод и структура меню могут отличаться. В старом руководстве пункт вызывается во время TV Live operation; сначала проверить с обычного TV-входа, затем отдельно посмотреть, доступен ли он при YouTube и HDMI. Никаких Factory Menu настроек, UART, PQ COM или неизвестных ADB-команд для этого не требуется.

Интерпретация:
- пункт есть и доступен — зафиксировать фотографией полный список режимов и проверить Off/On на одинаковом видео;
- пункт есть, но серый — зафиксировать активный источник/режим/HDR и не менять связанные системные параметры;
- пункта нет — Metz-руководство не переносится на данную прошивку автоматически; скрытый backend остаётся неподтверждённым.

### Почему это пока не готовая реализация

Пункт меню может относиться к другому поколению Metz Android TV и/или к отдельным видеовходам. Даже если меню обнаружится на TESLA, потребуется проверить фактическое создание промежуточных кадров и отдельно поведение YouTube/DRM и HDMI Xbox.

Связанный технический документ: [METZ_MEMC_BACKEND_RU.md](METZ_MEMC_BACKEND_RU.md).


## 14. Уточнение по официальной связи Metz ↔ Skyworth ↔ G3A/MUC7

Официальная история Metz сообщает, что в 2015 году телевизионное направление Metz было приобретено Skyworth. Это не предположение о владении брендом: сам Metz указывает это в корпоративной хронике:
https://metz-ce.de/en/company/chronicle

Найден Quick Start Guide с названием **`(01)G3A-9K5_G MUC7 Quick Start Guide (ENG)`**. Обложка одновременно указывает METZ MUC7 Series, а метаданные PDF — дату создания 17.12.2020. Это прямое свидетельство общего OEM-документирования ветки G3A/9K5G/MUC7, но сам краткий guide не описывает MEMC.
PDF: https://manuals.plus/m/da3bde72f8ce52054a3fd1b5f16998ff6b988ec76944da6c8f14ab529ef5906b.pdf

Независимый каталог запчастей для **METZ 55MUC7000Z** указывает main board **5800-A9K53G-0P20**:
https://www.ges.cz/metz/

Это совпадает с номером платы SKYWORTH 55G3A **5800-A9K53G-0P20 VER00.08** и подтверждает, что Metz MUC7 — один из наиболее полезных доноров для изучения аппаратной/прошивочной ветки. Но у TESLA пока известны service-screen identifiers 9K53G/55G7A и 7694-55G7A0-TB01; физическую наклейку PCB 5800-A9K53G-0P20 на конкретном экземпляре ещё нужно подтвердить.

## 15. Важное замечание по маркировке матрицы

В пользовательском анализе упомянуто `HKC HV550QUB-F70`. По зарубежной спецификации/базе панелей **HV550QUB-F70 — модель BOE Technology Group, тип ADS**, не HKC. Источники Panelook и BOE datasheet относят этот код к BOE. Если в TESLA действительно установлен HV550QUB-F70, корректное обозначение изготовителя LCD-cell — BOE. 
Источники: https://www.panelook.com/modeldetail.php?id=71450 и datasheet BOE HV550QUB-F70 Rev.P2 (2020-05-21).

У Panelook есть дополнительная запись `120Hz (60Hz Input): Embedded MEMC Circuit`, однако в доступном BOE Rev.P2 datasheet штатные частоты cell указаны как 50/60 Hz, а сервисная спецификация близкого конечного продукта SKYWORTH 9K54B-55G7A с этим open-cell прямо указывает `MEMC No`. Для принятия решения приоритет у BOM и схемы готового телевизора, а не у одиночной строки агрегатора Panelook.
