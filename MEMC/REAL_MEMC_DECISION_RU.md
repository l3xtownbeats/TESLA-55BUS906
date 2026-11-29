# Полноценная глобальная MEMC для TESLA 55S906BUS

## Требование

Настоящая MEMC должна обрабатывать фильмы через LAMPA/ViMu, встроенный YouTube и вход Xbox HDMI. Речь именно об оценке движения и синтезе промежуточных кадров, а не о смене частоты экрана (AFR), резкости или шумоподавлении.

## Текущий вердикт

На подтверждённой конфигурации TESLA 55S906BUS **пока не подтверждены работающий motion-estimation/motion-compensation backend и setter, который включает кадровую интерполяцию**. В последующем анализе найден общий OEM-интерфейс MediaTek `IMtkTvFApiDisplay` с read-only FRC-запросами `get_frc_device_info` и `get_frc_connect_status`. Это означает, что FRC query API в прошивочном стеке есть, но не доказывает наличие или подключение MEMC-процессора: тип `MtkTvFApiDispExtFrcDeviceInfo` по имени может относиться к внешнему FRC-устройству, а реализация `...mtktvfactory@1.0-imp.so` и ответы методов ещё не исследованы. Также найдено внешнее MTK middleware-сопоставление Android key `tv_picture_advance_video_mjc_effect` → native key `g_video__vid_mjc_effect`; на конкретной Tesla native getter ещё не проверен. По сервисным идентификаторам прослеживается сильная связь с платформой SKYWORTH, но это не подтверждает MEMC в точной ревизии TESLA. Обычное APK/ADB не может добавить глобальную MEMC программно. Для Xbox нужен доступ к физическому HDMI-видеотракту до вывода на панель; обычное Android-приложение не видит и не обрабатывает этот сигнал.

В сервисной документации родственного проекта Skyworth 9K54B-55G7A / MT9602_G7A указано прямо: пункт 2.12 — **MEMC No**. Это очень близкая платформа (MT9602, G7A, 55", Cortex-A53, Mali-G52, 2GB, рынок South America), но не точная ревизия: телевизор пользователя обозначен 9K53G/55G7A. Поэтому это сильное указание, а не окончательное доказательство для каждой ревизии 9K53G.

Официальная спецификация MT9602 перечисляет 4K60, аппаратное декодирование 4K60 и AI-PQ/AI-AQ, но не указывает MEMC. В спецификации родственной платы MT9602_G7A функция MEMC отсутствует. Это не позволяет заявлять наличие motion engine или API для его управления.

## Почему нельзя сделать MEMC приложением

Источники изображения идут разными путями:
- LAMPA + ViMu: Android-декодирование и Surface;
- YouTube: отдельный Android/DRM-видеотракт;
- Xbox: физический HDMI input телевизора.

Настоящая глобальная MEMC требует motion-estimation/motion-compensation блока, кадровой памяти, vendor-драйвера и OEM-интерфейса в видеотракте ТВ. Android screen capture не даёт полноценного доступа к защищённым видеоповерхностям и не получает HDMI-вход Xbox. Media Quality Framework для управления профилями PQ/AQ на уровне Android TV вводится начиная с Android 16; на TESLA установлена Android 10/API 29. Новый Android API в любом случае не создаёт отсутствующий аппаратный блок.

## Связь с платформой SKYWORTH и новая аппаратная зацепка

В Factory Menu TESLA указаны Core/Board **9K53G / 55G7A**, Panel Version **7694-55G7A0-TB01** и PQ Version с префиксом **SKY_**. Родственные проекты SKYWORTH используют семейства 9K53G, 9K54B-55G7A и модули 7694-55G... Это сильный признак общего OEM/ODM-происхождения.

Особенно важно:
- модуль SKYWORTH 55G3A **7694-55G3A0-KL00** имеет open-cell LG Display LC550EQC-SMA4; таблица соответствий связывает его с RDL550WY;
- в другом проекте SKYWORTH 9K54B-55G7A указана open-cell BOE HV550QUB-F70, а спецификация проекта прямо говорит **MEMC No**;
- Panelook перечисляет Embedded MEMC Circuit для конкретных вариантов LG LC550EQC-SMA4 и BOE HV550QUB-F70 Rev2.0 в режиме 120 Hz от входных 60 Hz.

Эти данные не следует трактовать как доказательство наличия MEMC у TESLA. Они показывают, что семейство RDL550WY может иметь разные варианты open-cell и что отдельные стекла могут содержать встроенную MEMC-схему, тогда как конечный SKYWORTH-проект на MT9602 может не использовать MEMC. Значит, нужна точная связка **mainboard 9K53G/55G7A → LCM 7694-55G7A0-TB01 → open-cell → T-CON**, включая её OEM-управление.

Точный статус: **MEMC в TESLA не подтверждена, но теперь есть обоснованный путь к проверке панельной схемы через документацию SKYWORTH**. Нельзя включать чужие firmware или угадывать команды T-CON.

Подробная сводка: [SKYWORTH_PLATFORM_LINK_RU.md](SKYWORTH_PLATFORM_LINK_RU.md).

## Прямое подтверждение OEM-семейства SKYWORTH

В сервисном меню TESLA записан номер панели **7694-55G7A0-TB01_V003_20200813**. В комплектующей документации SKYWORTH найден близкий номер **7694-55G7A0-TB00**, и эта позиция указана как 55-дюймовый LCD-модуль поставщика **SKYWORTH-RGB**.

Это сильное подтверждение общего семейства OEM-модулей. Но TB00 и TB01 — разные ревизионные обозначения; пока не найден документ, который гарантирует одинаковые open-cell, T-CON, распиновку и панельную прошивку.

Исследование и таблица сопоставлений: [SKYWORTH_PLATFORM_LINK_RU.md](SKYWORTH_PLATFORM_LINK_RU.md).

## Что выяснилось о PQ COM / UART

В общем сервисном руководстве для телевизоров на MT9602 есть пункты Factory Menu:
- **UART On/Off** — включение последовательного сервисного соединения с инструментом;
- **PQ COM On/Off** — переключатель PQ COM, без описания команд, протокола или связи с MEMC.

Это не доказывает наличие MEMC. PQ COM может относиться к сервисной связи с обработкой изображения, но руководство не документирует в нём настройки интерполяции. Поэтому я не буду включать PQ COM, UART или экспериментировать с serial-командами: это сервисные настройки, а не подтверждённый интерфейс MEMC. На твоём телевизоре они пока не проверены.

## Пункт Factory Menu

На фотографии есть «MEMC LD run led — Off». Его назначение как переключателя интерполяции кадров не подтверждено. Нельзя считать его рабочим MEMC-параметром только по названию. Не переключать и не записывать его в NVRAM.

## Что реально потребуется

**Путь 1 — проверить полный тракт SKYWORTH на точной ревизии TESLA.** Нужны спецификация LCM 7694-55G7A0-TB01, номер open-cell и T-CON, схема mainboard 9K53G/55G7A и документированные команды OEM-контроллера. Затем нужен соответствующий OEM-драйвер/API. Новый read-only ADB-аудит ищет доступные службы, библиотеки, системные свойства и sysfs-узлы. Отсутствие совпадений само по себе не доказывает отсутствие закрытого блока.

**Путь 2 — аппаратная платформа с заявленной MEMC.** Если motion engine отсутствует, нужна другая mainboard/TV платформа с явно заявленной MEMC и поддержкой обработки Android-источников и HDMI. Произвольная замена mainboard небезопасна: должны точно совпасть панель, T-CON/V-by-One, питание, шлейфы, EDID и прошивка.

Внешний HDMI-процессор, если он действительно умеет real-time MEMC, мог бы обработать Xbox и внешний YouTube/медиаплеер. Он не обработает встроенный YouTube в TESLA; для этого весь контент пришлось бы подавать через внешний плеер. Требования к такому устройству: 4K60, HDR, HDCP, аудиоформаты и приемлемая задержка. Проверенный подходящий consumer-процессор для этого проекта пока не найден.

## Сценарии пользователя

| Источник | Что требуется для настоящей MEMC | Доступно сейчас |
|---|---|---|
| LAMPA + ViMu | Глобальный motion engine в ТВ-видеотракте | Не подтверждено |
| YouTube на ТВ | Тот же hardware engine для Android/DRM pipeline | Не подтверждено |
| Xbox HDMI | Тот же engine после HDMI receiver | Не подтверждено |

Для Xbox даже на телевизоре с MEMC нужно отдельно измерить input lag: интерполяция может увеличивать задержку управления. Игровой режим часто отключает тяжёлую обработку изображения ради низкой задержки.

## Безопасная альтернатива, которая может реально помочь фильмам

ViMu AFR подстраивает частоту дисплея под частоту исходного фильма, если прошивка публикует несколько частотных режимов для одного разрешения. Это может уменьшить cadence judder (например, 23.976 fps на 60 Hz), но не создаёт промежуточные кадры и **не является MEMC**. Инструкция: [VIMU_AFR_SETUP_RU.md](VIMU_AFR_SETUP_RU.md). AFR ViMu не управляет YouTube или Xbox HDMI.

## Запреты для реализации

- Не создавать UI, который показывает «MEMC Вкл.», если аппаратная функция не управляется.
- Не выдумывать команды settings put, setprop или sysfs-пути.
- Не переключать MEMC LD run led, PQ COM или UART.
- Не запускать программную 4K-интерполяцию постоянно через Mali-G52/Cortex-A53: её качество, скорость и задержка не подтверждены.
- Не изменять RAM CLEANER, MediaCodec, LAMPA, TorrServe и ViMu.

## Источники

- TESLA 55S906BUS: https://tesla.info/wp-content/uploads/2021/04/Tesla-TV-55S906BUS-specifications-ENG-1.pdf
- MediaTek MT9602: https://www.mediatek.com/products/pentonic/mt9602
- Skyworth 9K54B-55G7A / MT9602_G7A service specification (родственная ревизия, п. 2.12 MEMC No): https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- Общее сервисное руководство MT9602: UART/PQ COM в разделе Factory Menu; не описывает MEMC API: https://www.scribd.com/document/620624153/MT9602-US-Service-Manual-V1-0-2020-3-27-1
- Android TV Media Quality framework: https://developer.android.com/training/tv/mqf
- ViMu AFR: https://ru.vimu.tv/ru/documentation/


## Новая OEM-зацепка: MEMC UI в Metz Android TV

Официальное руководство Metz Android TV U1899_40139_05 содержит раздел 8.2.5 Motion Compensation (MEMC) и путь:
`MENU → More → Settings → TV Settings → Advanced Video → MEMC`.

Источник: https://metzblue.com/fileadmin/Support/Download/User_Manual/U1899_40139_05_Android_GB.pdf

Это подтверждает, что Metz использовал настоящее MEMC-управление в некоторых версиях своего Android TV ПО. Но оно не доказывает наличие этого пункта в Metz 55MUC7000Z/55MUC7111Z или TESLA 55S906BUS. Нужно проверить фактическое меню на Tesla; подробная инструкция в [METZ_MEMC_BACKEND_RU.md](METZ_MEMC_BACKEND_RU.md).


## Дополнительная оценка Metz/Skyworth

Официальная хроника Metz подтверждает переход телевизионного подразделения к Skyworth в 2015 году. Найден также общий Quick Start Guide `G3A-9K5_G MUC7` и каталог запчастей, указывающий плату 5800-A9K53G-0P20 в Metz 55MUC7000Z. Это усиливает аргумент в пользу общего OEM-семейства и делает Metz MUC7 подходящим донором для исследования интерфейса. Однако эти сведения не подтверждают автоматически MEMC в TESLA.

## Перепроверка BOE HV550QUB-F70: что означает строка Panelook «Embedded MEMC»

Получена копия спецификации производителя **Wuhan BOE Optoelectronics Technology Co., Ltd. — HV550QUB-F70 Product Specification, Rev.P2 от 2020-05-21**. В ней указаны:
- открытая ADS-cell 3840×2160;
- цвет 8-bit + FRC;
- блок-схема с V-by-One timing controller и интегрированными V-by-One Rx / CEDS Tx;
- вход open-cell через 51-pin V-by-One;
- таблица отклика с указанием, что оптимизация времени отклика основана на frame rate 60 Hz.

В этой спецификации не найдено описания motion-estimation / motion-compensation engine или пользовательского MEMC-режима. При этом в оптической таблице есть условие измерения при 120 Hz; само по себе это не означает MEMC или интерполяцию кадров.

Особенно важна сервисная спецификация соседнего проекта **SKYWORTH 9K54B-55G7A / MT9602_G7A**:
- open-cell: **BOE HV550QUB-F70**;
- заявленная частота панели: **50/60 Hz**;
- **MEMC: No**;
- **T-CON built in open cell: No**.

Это не точная ревизия TESLA 9K53G/55G7A, поэтому остаётся аналоговым, а не абсолютным доказательством. Но это сильный отрицательный признак: Skyworth использовал ту же модель BOE-cell на очень близкой платформе MT9602/G7A без MEMC.

Panelook для HV550QUB-F70 Rev2.0 действительно показывает строку «120Hz (60Hz Input): Embedded MEMC Circuit», но страница содержит оговорку, что характеристики внесены по datasheet и могут быть неточными. Эта строка расходится с product-level service spec 9K54B, где для той же cell явно указано MEMC No. Поэтому считать её подтверждением установленного и подключённого блока в TESLA нельзя.

**Технический вывод после сверки:** вероятность того, что телевизор имеет готовый управляемый MEMC-блок, стала ниже. На текущем наборе документов нельзя безопасно писать драйвер/переключатель. Необходимо получить точную спецификацию LCM **7694-55G7A0-TB01** и read-only PQ/backend report с самого TESLA. Только после обнаружения документированного backend можно проектировать интерфейс управления.

Источники:
- BOE HV550QUB-F70 Product Specification Rev.P2 (копия спецификации производителя): https://www.scribd.com/document/717737452/HV550QUB-F70-Product-Spec-P2-20200521-1666592586-pdf
- SKYWORTH 9K54B-55G7A service manual (пункты 2.12 MEMC No; 6.1.2/6.1.3 panel model/supplier; 6.1.4 T-CON): https://www.scribd.com/document/782358819/Manual-Service-9K54B-2
- Panelook HV550QUB-F70 Rev2.0 (вторичная запись, с оговоркой об точности): https://www.panelook.com/HV550QUB-F70_Rev2.0_BOE_55_CELL_parameter_71451.html


## Дополнение 2026-11-29: найден FRC query interface и MJC native key mapping

В строковом/символьном списке `vendor.mediatek.tv.mtktvfactory@1.0.so` найдены методы `IMtkTvFApiDisplay`:
- `get_frc_device_info()` с типом результата `MtkTvFApiDispExtFrcDeviceInfo`;
- `get_frc_connect_status()`.

На телевизоре зарегистрирован `IMtkTvFApiDisplay/default` и запущена служба `vendor.mediatek.tv.mtktvfactory@1.0-service`. Но найденная библиотека является HIDL interface/proxy layer; фактическая реализация `/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0-imp.so` до сих пор не анализировалась, а ответы методов на конкретном экземпляре неизвестны. Вызовов этих методов в рамках аудита не было.

В независимой реализации другого MediaTek TV middleware Android ключ `tv_picture_advance_video_mjc_effect` связан с native config key `g_video__vid_mjc_effect`; там же используется read-only `TVNative.getConfigValue_native(-1, key)` и `getMinMaxConfigValue_native(0/1, key)`. Это полезный ABI-кандидат для проверки Tesla, но не готовая команда записи: другой проект использует другую конфигурацию телевизора. Добавлен отдельный сборщик `collect_mjc_native_backend_audit.ps1`; его дополнительный режим вызывает только native getters, без setter. Требуется сначала проверить, присутствует ли класс `com.mediatek.twoworlds.tv.TVNative` и совпадает ли его ABI в TESLA firmware.

**Обновлённый статус:** OEM FRC-query interface и MJC native-key mapping обнаружены; hardware MEMC, внешний FRC device, результат read-only query и setter кадровой интерполяции по-прежнему не подтверждены. Ничего в настройках или регистровом пространстве телевизора не изменялось.

Полный обзор: [REPOSITORY_FULL_REVIEW_RU.md](REPOSITORY_FULL_REVIEW_RU.md).

## Техническое уточнение по открытому FRC-R2 driver path (2026-11-29)

Открытая ветка `TCLOpenSource/mt9221` показывает, что `MSTAR_R2` и `MSTAR_FRC_R2` по умолчанию выключены в Kconfig. При их включении generic driver умеет читать partition `frc` по boot параметру `FRC_R2_INFO` и передавать её адрес в SoC HAL. На M7332 HAL Enable/Disable остаются заглушками `Chip not support`. Варианты M7622/M7642 действительно имеют register/clock sequencing, но это другие SoC. Не использовать их код для TESLA. В том же открытом BSP папка `drivers/mstar2/drv/xc/` содержит только Kconfig; исходники закрытого XC/PQ implementation отсутствуют. Значит, R2 путь исключён как способ разблокировки, а закрытый XC/PQ остаётся отдельной, ещё не раскрытой возможностью.
## Уточнение по аббревиатуре FRC в спецификации матрицы

BOE HV550QUB-F70 Rev.P2 указывает `8-bit + FRC` в разделе color depth / 1.07B colors. Это относится к frame-rate-control dithering субпикселя для расширения градаций цвета и **не является подтверждением MEMC**. Это следует отделять от вторичной Panelook записи об embedded MEMC на варианте Rev2.0; у Panelook есть caveat по точности, а близкий Skyworth service spec для этой cell указывает MEMC No. Точный BOM ячейки/ T-CON в TESLA TB01 неизвестен.
## Дополнительное свидетельство из полного libutopia dump

Полный 3.9-МБ symbol/string dump `001_libutopia.so` содержит `MDrv_FRC_IsByPass_MEMC`, `MDrv_FRC_ByPass_Enable`, `MDrv_PQ_GetDelayTimeByMemc`, MEMC frame-buffer address/size strings и `MEMC_FIRSTFRAMEOUT` debug counters. Это показывает MEMC-aware ветви в общей FRC/PQ библиотеке и меняет оценку: теперь нельзя говорить, что в libutopia найдены только generic FRC/HSE методы. Но ABI/call path и runtime availability конкретной TESLA платы не установлены; нельзя исполнять потенциальный bypass setter. Подробности — [LIBUTOPIA_FULL_SYMBOL_REVIEW_RU.md](LIBUTOPIA_FULL_SYMBOL_REVIEW_RU.md).
## Дополнение: MJC UI и middleware API найдены в собственных APK Tesla

Полные strings/symbol dumps `TvSettingsPlus`, `OceanusLiveTv` и `MtkTvInput`, сохранённые в репозитории, показывают штатные `MJCActivity`/`MJCFragment`, preferences для MJC effect/demo, native IDs `g_video__vid_mjc_effect`, `g_video__vid_mjc_func`, `g_video__vid_mjc_mode`, `g_video__vid_mjc_status`, MediaTek MEMC levels Off/Low/Mid/High, Oceanus `PictureManager.getMemcEffectMode/setMemcEffect`, `hasMemc`, `getIsFrcEnable`, `getFrcflag_native`, и Factory FRC device model `MtkTvFApiDispExtFrcDeviceInfo` с `u32ExtFrcModel`.

Это меняет оценку: **штатный MJC UI и software control surface действительно присутствуют в установленных пакетах**. Поэтому нельзя говорить, что OEM интерфейса вообще нет. Однако сейчас не доказано, что Settings fragment разрешён для customer profile Tesla, что `hasMemc/getIsFrcEnable/getFrcflag_native` возвращают true, что `u32ExtFrcModel` указывает поддерживаемый FRC, и что downstream M7332 engine выполняет motion interpolation. Новая задача — отразить class signatures и опросить только native getters; не вызывать setter. См. [INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md](INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md).
## Проверка названия `MEMC LD run led` на родственной OEM-платформе

В публичном обсуждении Skyworth G2A найден такой же пункт Factory Menu `MEMC LD run led`. В сообщении #1128 пользователь указывает, что `On` не улучшает плавность, не выводит дополнительные MEMC settings и сбрасывается в `Off` после выключения ТВ; там же упоминается региональная доступность MEMC в руководстве для того устройства. Обсуждаемый G2A использует MT5891/Android 7–8, а TESLA S906 — M7332/MT9602/Android 10. Это только аналоговое, не прямое доказательство. Оно дополнительно подтверждает, что неизвестный `MEMC LD run led` не следует отождествлять с реальным MJC `setMemcEffect`/`EnumMemcLevel` на Tesla. Не менять этот Factory Menu пункт и не пробовать региональные reset/flash эксперименты по чужому примеру.

Источник: https://4pda.to/forum/index.php?showtopic=917584&st=1120.