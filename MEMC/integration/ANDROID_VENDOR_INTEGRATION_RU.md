# Подключение к Android 10 / MTK vendor tree

Это план OEM-интеграции, а не инструкция для установки APK.

1. Получить точный vendor BSP для MT9602 и исходники ядра/драйверов именно для 9K53G/55G7A.
2. По схеме и BOM подтвердить отдельный MEMC IP block либо внешний motion processor. Не считать T-CON, FRC или строку Factory Menu доказательством MEMC.
3. Получить от MediaTek/Skyworth документированный API: kernel driver, ioctl/HAL, firmware и форматы буферов.
4. Реализовать OEM backend за C ABI из `include/memc_backend_contract.h`; `memc_probe` обязан возвращать `MEMC_UNAVAILABLE`, если аппаратный блок не обнаружен.
5. Подключить backend в vendor/system image и диспетчеризацию кадров в SurfaceFlinger/HWC/display pipeline. Не пытаться перехватывать HDMI Xbox из APK: нужен отдельный HDMI receiver/scaler pipeline.
6. Добавить синхронизацию fence/timestamp, кадровые буферы, seek/discontinuity handling, HDR metadata, protected-content policy и bypass для Game Mode.
7. Проверить latency, frame pacing, dropped frames, judder, artifacts, thermals и recovery после сна/смены входа.
8. Только после аппаратных тестов показывать пользовательский переключатель MEMC. UI должен отображать состояние backend, а не локальное значение preference.

## Что требуется для завершения именно на TESLA
- схема/BOM платы 5800-A9K53G-0P20 VER00.08;
- точный состав модуля 7694-55G7A0-TB01 и open-cell/T-CON;
- MTK/Skyworth BSP и документы PQ/display driver;
- подтверждение MEMC IP/внешнего процессора и его firmware.

Если этих компонентов нет, этот контракт останется корректным fail-closed интерфейсом, но не сможет синтезировать кадры самостоятельно.
