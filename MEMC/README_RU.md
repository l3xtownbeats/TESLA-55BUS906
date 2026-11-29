# MEMC / движение для TESLA 55S906BUS

## Требование: полноценная MEMC для фильмов, YouTube и Xbox

Полноценная MEMC означает оценку движения и синтез промежуточных кадров, общие для:
- фильмов через LAMPA + ViMu;
- встроенного YouTube;
- Xbox через физический HDMI.

По текущим данным на конфигурации TESLA 55S906BUS **не подтверждён аппаратный MEMC backend или OEM API**. В сервисной спецификации близкой платы Skyworth 9K54B-55G7A на MT9602/G7A указано MEMC No. У телевизора пользователя маркировка 9K53G/55G7A, поэтому найденный документ относится к очень близкой, но не буквально той же ревизии платы.

Android-приложение не может добавить полноценную глобальную MEMC: HDMI Xbox проходит не через Android-плеер, а отдельный физический видеовход. Настоящая MEMC требует аппаратного motion-estimation/motion-compensation блока и vendor-драйвера в видеотракте телевизора.

**Не будем делать фиктивный переключатель.** Подробный технический вывод и пути получения настоящей MEMC: [REAL_MEMC_DECISION_RU.md](REAL_MEMC_DECISION_RU.md).

## Журнал аудита

Все результаты read-only проверки телевизора, системных служб, MStar HAL, драйверов, памяти, MediaCodec, SurfaceFlinger и следующих шагов исследования фиксируются в [DEVICE_AUDIT_LOG_RU.md](DEVICE_AUDIT_LOG_RU.md). Журнал пополняется по мере поступления новых частей отчёта.

## Что можно реально попробовать сейчас

- **LAMPA + ViMu:** AFR в ViMu → Настройки → Диагностика. Если для одного разрешения есть несколько частот, включить автоматическое переключение. Это может убрать cadence judder для фильма 23,976/24 fps, но не создаёт новые кадры.
- **YouTube:** AFR ViMu не управляет YouTube.
- **Xbox HDMI:** Android-приложение не обрабатывает HDMI; режим «Игра» может снизить input lag, но не является MEMC.

Пункт Factory Menu «MEMC LD run led» не подтверждён как управление интерполяцией кадров, поэтому его не переключаем. RAM CLEANER не затрагивается.

Документы:
- [Полный аудит спецификации](SPECIFICATION_AUDIT_RU.md)
- [Идентификация LCD-матрицы и проверка IPS/ADS/LG/BOE](PANEL_IDENTIFICATION_RU.md)
- [Решение по глобальной MEMC](REAL_MEMC_DECISION_RU.md)
- [Инструкция AFR для ViMu](VIMU_AFR_SETUP_RU.md)
- [Связь TESLA 55S906BUS с платформой SKYWORTH](SKYWORTH_PLATFORM_LINK_RU.md)
- [MEMC-меню в официальной прошивке Metz Android TV](METZ_MEMC_BACKEND_RU.md)
- [Международное исследование зарубежных источников](INTERNATIONAL_RESEARCH_RU.md)
- [Профиль возможностей](MEMC_PROFILE.json)
- [Read-only ADB диагностика](collect_memc_report.bat)
- [Расширенная проверка OEM PQ/MEMC backend (BAT)](collect_pq_backend_report.bat)
- [Расширенная проверка OEM PQ/MEMC backend (PowerShell)](collect_pq_backend_report.ps1)

- [Глубокий read-only аудит MediaTek HIDL / vendor PQ / MStar M7332](collect_m7332_deep_audit.ps1)
- [Инструкция глубокого аудита и анализа результатов](PROBE_RESULTS_GUIDE_RU.md)
- [Новое исследование MediaTek FRC HIDL: get_frc_device_info / get_frc_connect_status](FRC_HIDL_BACKEND_DISCOVERY_RU.md)

- [Полный обзор репозитория и состояния MEMC, включая экспериментальный GLES-плеер](REPOSITORY_FULL_REVIEW_RU.md)
- [Новый адресный сборщик MJC native backend / Factory implementation (read-only)](collect_mjc_native_backend_audit.ps1)

- [Штатный MJC UI и OEM Factory/PictureManager bridge](INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md)
- [Сопоставление открытого MStar FRC/MEMC API](OPEN_MSTAR_FRC_MEMC_API_RU.md)
- [Полный разбор новых MEMC/FRC exports libutopia.so](LIBUTOPIA_FULL_SYMBOL_REVIEW_RU.md)
- [Запуск адресного MJC/FRC аудита в один клик (Windows BAT)](RUN_MJC_NATIVE_AUDIT.bat)
