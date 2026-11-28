# TESLA-55BUS906

Рабочие материалы по телевизору TESLA 55S906BUS / Tesla S906.

## MEMC — глобальная компенсация движения

Перед внедрением переключателей проверяется наличие аппаратного MEMC и OEM-интерфейса в прошивке. Пока они не подтверждены, функция не отображается как включённая и не меняет видеотракт телевизора.

- [Полный аудит спецификации и AIDA64](MEMC/SPECIFICATION_AUDIT_RU.md)
- [План MEMC и текущий технический вывод](MEMC/README_RU.md)
- [Целевые профили источников](MEMC/MEMC_PROFILE.json)
- [Read-only ADB диагностика](MEMC/collect_memc_report.bat)

## Базовые сценарии

- LAMPA + ViMu Player
- LAMPA + TorrServe + ViMu Player
- YouTube
- Xbox по HDMI (приоритет минимальной задержки)

Диагностика выполняется только читающими командами ADB. Не изменяются Factory Menu, системные настройки, частоты CPU/GPU и RAM CLEANER.
