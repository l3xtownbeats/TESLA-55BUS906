# TESLA-55BUS906

Рабочие материалы по телевизору TESLA 55S906BUS / Tesla S906.

## MEMC

Полноценная глобальная MEMC для фильмов LAMPA/ViMu, YouTube и Xbox HDMI пока не подтверждена на аппаратной платформе MT9602. Сервисная документация родственной платы 9K54B-55G7A указывает MEMC No; точная ревизия телевизора обозначена 9K53G/55G7A.

- [Техническое решение по полноценной глобальной MEMC](MEMC/REAL_MEMC_DECISION_RU.md)
- [Полный аудит спецификации](MEMC/SPECIFICATION_AUDIT_RU.md)
- [Идентификация LCD-матрицы: RDL550WY, IPS/ADS и LG/BOE](MEMC/PANEL_IDENTIFICATION_RU.md)
- [Исследование OEM/ODM-платформы SKYWORTH](MEMC/SKYWORTH_PLATFORM_LINK_RU.md)
- [MEMC в официальном Metz Android TV и проверка OEM-меню](MEMC/METZ_MEMC_BACKEND_RU.md)
- [Исследование METZ MUC7 как OEM-донора платы 9K53G](MEMC/METZ_DONOR_RESEARCH_RU.md)
- [Запрос в сервис METZ на точный firmware/BSP и MEMC API](MEMC/METZ_SERVICE_REQUEST_RU.md)
- [Международное исследование](MEMC/INTERNATIONAL_RESEARCH_RU.md)
- [AFR для ViMu — уменьшение cadence judder, не MEMC](MEMC/VIMU_AFR_SETUP_RU.md)
- [Профиль возможностей](MEMC/MEMC_PROFILE.json)
- [Read-only ADB диагностика базовых свойств](MEMC/collect_memc_report.bat)
- [Новая расширенная проверка OEM PQ/MEMC backend (BAT)](MEMC/collect_pq_backend_report.bat)
- [PowerShell-версия read-only проверки](MEMC/collect_pq_backend_report.ps1)
- [Инструкция оценки результатов проверки](MEMC/PROBE_RESULTS_GUIDE_RU.md)

Не используем фиктивные переключатели, недокументированные системные команды или изменения Factory Menu. RAM CLEANER не затрагивается.

## System-level low-resource MEMC investigation

- [Hardware MEMC design and integration notes](MEMC/SYSTEM_MEMC_HARDWARE_RU.md)
- [One-click Windows system audit launcher](MEMC/RUN_SYSTEM_MEMC_AUDIT.bat)
- [PowerShell read-only system audit collector](MEMC/collect_system_memc_audit.ps1)

This path targets the TV display pipeline and a dedicated hardware motion engine. It is deliberately separate from the experimental Android player. No working MEMC engine or exact 9K53G/55G7A OEM API has been confirmed yet.
