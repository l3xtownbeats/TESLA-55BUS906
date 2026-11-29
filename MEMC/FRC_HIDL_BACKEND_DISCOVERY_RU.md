# Новое исследование FRC/MEMC: MediaTek Factory HIDL на TESLA S906

Дата анализа: 2026-11-29  
Цель: выяснить, есть ли в установленной прошивке реальный OEM-интерфейс к FRC/MEMC, а не только Android preference.

## Главная находка

В строковом/символьном дампе библиотеки интерфейса `vendor.mediatek.tv.mtktvfactory@1.0.so` обнаружен отдельный HIDL-интерфейс:

`vendor.mediatek.tv.mtktvfactory@1.0::IMtkTvFApiDisplay/default`

Он объявляет **два специализированных метода FRC**:

- `a_hidl_a_mtktvfapi_disp_get_frc_device_info`
- `a_hidl_a_mtktvfapi_disp_get_frc_connect_status`

Первый метод использует структуру результата `MtkTvFApiDispExtFrcDeviceInfo` и callback со статусом. Само имя структуры содержит `ExtFrc` — это сильный признак, что речь идёт об информации о внешнем FRC-устройстве, а не о простом Android-переключателе и не обязательно о встроенном MEMC-блоке MT9602.

В той же HIDL-библиотеке присутствуют клиентские и серверные прокси-символы, а также passthrough-обёртки для обоих FRC-методов. Это подтверждает, что методы входят в контракт интерфейса. Это **не доказывает**, что конкретный FRC-чип установлен, подключён или что метод вернёт успешный статус.

На самом телевизоре ранее зафиксированы:
- регистрация `IMtkTvFApiDisplay/default` в `lshal list`;
- работа процесса `vendor.mediatek.tv.mtktvfactory@1.0-service`;
- наличие vendor-библиотек MediaTek TV Factory;
- наличие `kdrv_xc.ko`, `libutopia.so` и MStar MMDISP.

Таким образом, теперь известен конкретный OEM Display/Factory HIDL endpoint и его FRC query API. Предыдущую формулировку «OEM FRC API не найден» следует считать устаревшей: **контракт FRC-запросов найден; их реальная реализация/ответ на данном экземпляре ещё не проверены**.

## Сигнатуры, восстановленные из C++ mangled names

Из клиентских proxy-символов:

```text
a_hidl_a_mtktvfapi_disp_get_frc_device_info(
    callback(const MtkTvFApiDispExtFrcDeviceInfo&, int)
)

a_hidl_a_mtktvfapi_disp_get_frc_connect_status()

a_hidl_a_mtktvfapi_disp_set_freerun_control(uint32_t)

a_hidl_a_mtktvfapi_disp_set_output_timing(uint32_t)

a_hidl_a_mtktvfapi_disp_set_picture_param(uint32_t, uint32_t)

a_hidl_a_mtktvfapi_disp_set_picture_param_struct(
    uint32_t, hidl_vec<uint8_t>, uint32_t
)
```

Важно:
- `get_frc_device_info` и `get_frc_connect_status` — методы чтения по названию; это лучшие кандидаты для следующего безопасного этапа.
- `set_freerun_control`, `set_output_timing`, `set_picture_param` и `set_picture_param_struct` — изменяющие методы. Не вызывать их до восстановления enum/структур/диапазонов и проверки backup/rollback.
- `set_picture_param` не является доказанным MEMC setter. Он может менять обычные PQ/display-параметры.
- `get_frc_device_info` содержит слово `Ext`; вероятно, API рассчитан на внешний FRC-модуль. Это гипотеза по имени типа, а не подтверждённая схема платы.

## Другие методы Display API, найденные рядом

Контракт `IMtkTvFApiDisplay` также содержит:

- `get_tcon_info`
- `panel_set_attr`
- `get_pq_version`
- `get_pq_range`
- `set_pq_value`
- `set_picture_param`
- `set_picture_param_struct`
- `set_output_timing`
- `set_freerun_control`
- `get_pwm_range`
- `get_lvds_ssc`
- `upgrade_ursa_fw`
- `capture_screen_to_usb`
- `switch_window`

Это подтверждает, что Factory Display API управляет низкоуровневыми параметрами дисплея/PQ и взаимодействует с некоторыми внешними display-компонентами. Наличие `upgrade_ursa_fw` дополнительно показывает, что в этом OEM API предусмотрена интеграция с Ursa-подобным внешним display-процессором в некоторых конфигурациях. Но это не доказывает, что Ursa/FRC установлен в TESLA.

## Что показал основной MediaTek TV API

В `vendor.mediatek.tv.mtktvapi@1.0.so` найдены стандартные методы:
- получение/установка picture mode;
- получение списка picture modes;
- получение video source resolution;
- получение/установка video-info values;
- проверка HDMI/input video signal availability;
- управление multiview.

В этом интерфейсе по исследованным строкам не найден явный `MJC`/ `MEMC` setter. Это не исключает, что настройка MJC реализована в TV Settings JNI/native wrapper или в Utopia.

## Что показал MStar MMDISP

В `mstar.hardware.mmdisp@1.0-impl.so` видны функции:
- `MS_Video_Disp_Init`
- `MS_Video_Disp_Open`
- `MS_Video_Disp_Get_State`
- `MS_Video_Disp_Get_Cmd`
- `MS_Video_Disp_Set_Cmd`
- `MS_Video_Disp_Flip`
- `MS_Video_Disp_Resize`
- `MS_Video_Capture`

Это API управления MStar video display plane/buffer presentation. В изученном строковом списке нет очевидного MEMC/MJC setter. `MS_Video_Disp_Set_Cmd` — общий command interface; без enum/структур и реализации нельзя использовать его как предполагаемый MEMC control.

## Что показали Android MJC keys

На телевизоре уже зафиксированы:
- `tv_picture_advance_video_mjc_effect=0`
- `tv_picture_video_mjc_demo_partition=0`

В `tv-settings-configs.xml` есть `tv_picture_advanced_video_MJC` и `<pref>MJC</pref>`. В стороннем MTK-проекте первый ключ связан с `MEMC_SETTINGS_KEY` и backend key `g_video__vid_mjc_effect`. Это подтверждает семантику ключа в семействе MTK TV middleware, но не гарантирует, что именно этот backend доступен в сборке Tesla и что значение 0/1 имеет тот же смысл на этой ревизии.

В найденных методах `IMtkTvFApiDisplay` нет явного метода с названием `set_mjc` или `set_memc`. Следовательно, наиболее вероятная цепочка для пользовательского эффекта — Android TV Settings → MTK TV native/JNI → PQ/Utopia/XC backend, а не прямой вызов Factory HIDL `set_picture_param` наугад.

## Связь с libutopia.so и XC/FRC

Ранее в `libutopia.so` по дизассемблированию/символам были выявлены:
- `MApi_XC_SendCmdToFRC`
- `MApi_XC_GetMsgFromFRC`
- `MApi_XC_PreInit_FRC`
- `MDrv_SYS_GetMemcConfg`
- `HAL_SYS_GetMemcConfg`
- `HAL_SYS_GetMemcLevel`
- HSE-функции.

Это отдельный низкоуровневый MStar Utopia/FRC путь. Теперь виден ещё один путь — MediaTek Factory HIDL, который может опрашивать внешнее FRC-устройство. Нужно установить, связаны ли они между собой, или относятся к двум разным FRC слоям/поколениям.

Особенно важно не смешивать:
- **MEMC/MJC** — оценка движения и создание промежуточных кадров;
- **FRC** — общее название frame-rate conversion/timing hardware, которое может означать синхронизацию, преобразование частоты или внешний процессор;
- **Free-run control** — режим управления таймингом/свободным ходом, не доказательство motion interpolation;
- **HSE** — отдельный MStar processing path, не синоним MEMC.

## Что ещё не установлено

1. Какой именно результат возвращает `get_frc_device_info` на Tesla.
2. Возвращает ли `get_frc_connect_status` connected/disconnected/error.
3. Что именно описывает `MtkTvFApiDispExtFrcDeviceInfo`: модель внешнего чипа, тип соединения, capabilities или версию firmware.
4. Реализованы ли серверные обработчики этих методов в `vendor.mediatek.tv.mtktvfactory@1.0-imp.so` и что они делают внутри.
5. Существует ли на плате 9K53G/55G7A внешний FRC chip/Ursa device или API просто общий для нескольких вариантов платформы.
6. Связаны ли MJC key и MStar FRC API с реально включённым hardware interpolation path.
7. Поддерживает ли панельный модуль 7694-55G7A0-TB01 подходящую частоту/интерфейс для внешнего FRC.

## Следующий технический этап

Приоритет теперь не в переборе Android Settings и не в изменении `MEMC LD run led`. Нужны два read-only результата с конкретного телевизора:

1. Вызвать через корректный HIDL client только `get_frc_connect_status()`.
2. Вызвать только `get_frc_device_info()` и сохранить все поля структуры.

Чтобы сделать это корректно, необходимо восстановить HIDL declaration/тип `MtkTvFApiDispExtFrcDeviceInfo` и использовать совместимый vendor HIDL client. В текущем репозитории есть generated interface proxy symbols, но нет исходного `.hal` файла/заголовков и серверного implementation dump. Не следует имитировать вызов через случайные `service call` transaction IDs.

После read-only ответа:
- если external FRC отсутствует — искать MJC в Android TV Settings JNI / Utopia и проверять feature gating;
- если external FRC присутствует — идентифицировать микросхему, firmware, video input/output path и поддерживаемые режимы;
- если FRC присутствует, но не MEMC — не называть его полноценной MEMC.

## Безопасность

Никаких изменений выполнено не было. Не запускались:
- `set_picture_param`;
- `set_picture_param_struct`;
- `set_pq_value`;
- `set_output_timing`;
- `set_freerun_control`;
- неизвестные Utopia FRC-команды;
- записи в Settings, properties, sysfs, NVRAM или Factory Menu.

Эти методы потенциально меняют параметры изображения/тайминги и требуют точной спецификации. Особенно опасно менять timing без подтверждённых режимов панели.

## Источники в репозитории

- `MJC_PROBE_COMPACT.txt` — фактические HIDL services/processes и settings keys с телевизора.
- `010_vendor.mediatek.tv.mtktvfactory_1.0.so.matches.txt` — HIDL proxy/stub symbol names и методы Display API.
- `009_vendor.mediatek.tv.mtktvapi_1.0.so.matches.txt` — основной MTK TV API.
- `007_mstar.hardware.mmdisp_1.0-impl.so.matches.txt` — MStar display HAL symbols.
- `MEMC_PROFILE.json` — точная идентификация прошивки, платы и панели.
- `DEVICE_AUDIT_LOG_RU.md` — накопленный аудит.

## Итог

**Обнаружен реальный FRC query API внутри зарегистрированного MediaTek Factory Display HIDL.** Это самая конкретная OEM-зацепка в текущем аудите. Она открывает возможность узнать, ожидает ли прошивка внешний FRC-процессор и видит ли она его.

Но пока нет ответа методов на конкретном телевизоре и нет доказательства, что этот FRC — именно MEMC. Поэтому разблокировка ещё не выполнена, но направление следующего этапа стало существенно точнее.


## Уточнение после полного аудита репозитория

Новый скрипт `collect_mjc_native_backend_audit.ps1` теперь включает локальное извлечение и строковый анализ `/vendor/lib/vendor.mediatek.tv.mtktvfactory@1.0-imp.so` — это реализация Factory сервиса, которую старый сборщик не включал в список целей. Отдельно сохраняется proxy/HIDL библиотека `...@1.0.so`, чтобы не путать интерфейс и серверную реализацию.

Опциональный режим `-EnableNativeGetter` дополнительно исследует Java API metadata: класс `com.mediatek.twoworlds.factory.MtkTvFApiDisplay`, вложенные типы `MtkTvFApiDisplayTypes` и `TVNative`. Из методов отображаются имена и сигнатуры с упоминанием FRC/MJC/MEMC/PQ/TCON/free-run/config. Ни один FRC-метод и ни один display setter не вызывается. Из `TVNative` вызываются только getConfigValue/getMinMax getters для MJC/dejudder/picture mode. Эта проверка ещё не запущена на TESLA.

## Дополнение: проверка generic R2 driver source

В публичной ветке MStar/MediaTek M7332 generic R2 driver path также проверен. `MSTAR_R2` и `MSTAR_FRC_R2` в `drivers/mstar2/drv/r2/Kconfig` имеют `default n`. `mdrv_r2.c` может читать firmware partition `frc` (размер рабочей копии 1 MiB) при boot configuration `FRC_R2_INFO`, после чего вызывает SoC HAL. Но M7332-specific `mhal_r2.c` оставляет Enable/Disable пустыми и только выводит `Chip not support.` На M7622/M7642 в этой же BSP ветке подобный код уже содержит реальные register/clock sequences, что подчёркивает разницу silicon implementation; переносить их на M7332 нельзя.

В открытом BSP `drivers/mstar2/drv/xc/` содержит только Kconfig; исходники закрытого XC/PQ реализации в этом каталоге отсутствуют. Это оставляет проприетарный `kdrv_xc.ko` и Utopia/Factory API единственными релевантными закрытыми участками для дальнейшего исследования.
## Дополнение: безопасная runtime проверка FRC/MJC capability

Optional collector режим сначала может вызвать static no-argument `getInstance()` для получения OEM singleton, затем пытается вызвать только no-argument getters из whitelist `getFrcConnectStatus`, `getFrcDeviceInfo`, `getFRCVersion`, `getFrcflag`, `getFrcflag_native`, `getIsFrcEnable`, `getMEMC`, `hasMemc`, `isSupportMJC`, `getMemcEffectMode`, `getMemcDemoPartition`, `getCurrentMemcEffect`, `getCurrentMemcDemoPartitionMode`, если у класса доступен static `getInstance()` или метод static. Методы с callback/параметрами пропускаются; все setters/bypass methods исключены. Эта проверка может вернуть реальный FRC status и FRC model DTO, но ещё не запускалась на Tesla.