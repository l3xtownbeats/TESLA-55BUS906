# MEMC integration scaffold — TESLA 55S906BUS

## Что это
Это исходный контракт интеграции настоящего MEMC backend в системный видеотракт Android TV. Он **не является готовой MEMC для установки** и намеренно не показывает функцию как включённую, пока OEM-драйвер не подтвердит реальную оценку движения и синтез кадров.

## Почему выбран такой путь
Устройство: MT9602 / Android 10 (API 29), board family 9K53G/55G7A. Сейчас не подтверждены:
- аппаратный motion-estimation / motion-compensation engine на точной ревизии;
- vendor-драйвер и документированный ioctl/HAL;
- доступ к системным Surface/HDMI pipeline.

Приложение Android не может обработать физический HDMI Xbox или глобально заменить системный видеотракт. Поэтому этот модуль предназначен для интеграции производителем прошивки (vendor/system image), а не для sideload APK.

## Состав
- `include/memc_backend_contract.h` — стабильный C ABI для vendor backend.
- `src/memc_backend_contract.cpp` — fail-closed диспетчер: возвращает `MEMC_UNAVAILABLE`, пока реальный backend не зарегистрирован.
- `ANDROID_VENDOR_INTEGRATION_RU.md` — этапы подключения к Android 10 / MTK vendor tree.

## Контракт backend
Реальный OEM-плагин должен:
1. обнаружить аппаратный motion engine по точной документации SoC/board;
2. сообщить подтверждённые режимы, форматы и ограничения;
3. принимать последовательность кадров с монотонными timestamp;
4. оценивать движение и синтезировать промежуточные кадры;
5. корректно обрабатывать discontinuity, seek, смену частоты, HDR и protected content;
6. работать в display pipeline до панели, а для Xbox — в HDMI input pipeline.

Без реализации этих пунктов backend не может объявлять MEMC доступной.

## Сборка (проверка интерфейса)
Из каталога `MEMC/integration`:
```sh
cmake -S . -B build
cmake --build build
```
Сборка создаёт только библиотеку-контракт. Она **не добавляет интерполяцию** и не изменяет телевизор.

## Безопасность
Не выполняются записи в Factory Menu/NVRAM/sysfs, не меняется прошивка и не затрагивается RAM CLEANER. Не используйте firmware от Skyworth/Metz/Realme без подтверждения полного BOM и панели.
