# TESLA-55BUS906

Рабочие материалы по телевизору TESLA 55S906BUS / Tesla S906.

## MEMC

Полноценная глобальная MEMC для фильмов LAMPA/ViMu, YouTube и Xbox HDMI пока не подтверждена на аппаратной платформе MT9602. Сервисная документация родственной платы 9K54B-55G7A указывает MEMC No; точная ревизия телевизора обозначена 9K53G/55G7A.

- [Журнал read-only аудита устройства и видеотракта](MEMC/DEVICE_AUDIT_LOG_RU.md)
- [Техническое решение по полноценной глобальной MEMC](MEMC/REAL_MEMC_DECISION_RU.md)
- [Полный аудит спецификации](MEMC/SPECIFICATION_AUDIT_RU.md)
- [Идентификация LCD-матрицы: RDL550WY, IPS/ADS и LG/BOE](MEMC/PANEL_IDENTIFICATION_RU.md)
- [Исследование OEM/ODM-платформы SKYWORTH](MEMC/SKYWORTH_PLATFORM_LINK_RU.md)
- [MEMC в официальном Metz Android TV и проверка OEM-меню](MEMC/METZ_MEMC_BACKEND_RU.md)
- [Международное исследование](MEMC/INTERNATIONAL_RESEARCH_RU.md)
- [AFR для ViMu — уменьшение cadence judder, не MEMC](MEMC/VIMU_AFR_SETUP_RU.md)
- [Профиль возможностей](MEMC/MEMC_PROFILE.json)
- [Read-only ADB диагностика базовых свойств](MEMC/collect_memc_report.bat)
- [Новая расширенная проверка OEM PQ/MEMC backend (BAT)](MEMC/collect_pq_backend_report.bat)
- [PowerShell-версия read-only проверки](MEMC/collect_pq_backend_report.ps1)
- [Инструкция оценки результатов проверки](MEMC/PROBE_RESULTS_GUIDE_RU.md)

Не используем фиктивные переключатели, недокументированные системные команды или изменения Factory Menu. RAM CLEANER не затрагивается.

- [Глубокий read-only аудит MediaTek HIDL / vendor PQ / MStar M7332](MEMC/collect_m7332_deep_audit.ps1)
- [Руководство по интерпретации результатов глубокого PQ/MEMC аудита](MEMC/PROBE_RESULTS_GUIDE_RU.md)
- [Полный технический обзор всего репозитория, MEMC backend и GPU-плеера](MEMC/REPOSITORY_FULL_REVIEW_RU.md)
- [Адресный read-only аудит MJC native backend и Factory implementation](MEMC/collect_mjc_native_backend_audit.ps1)

## Experimental player

The Kotlin/GLES prototype under `app/src/main/java/tv/memc/player/` is a separate experimental software player. It is not a system-wide MEMC implementation and does not process HDMI input.

- [Анализ штатного MJC UI, Oceanus PictureManager и Factory FRC bridge](MEMC/INSTALLED_MJC_UI_AND_FACTORY_BRIDGE_RU.md)

- [Windows BAT: запуск адресного MJC/FRC read-only аудита](MEMC/RUN_MJC_NATIVE_AUDIT.bat)
