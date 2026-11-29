# MJC UI и OEM bridge в установленных Tesla TV APK

Дата анализа: 2026-11-29. Источники — сохранённые в репозитории полные printable-string / symbol dumps:
- `013_TvSettingsPlus.apk.matches.txt` (6 105 393 байта, blob SHA `189359504ce9b29898d53cc6d7282912fc121c14`);
- `014_OceanusLiveTv.apk.matches.txt` (16 185 988 байт, blob SHA `b29da8a9be7422068af925374fa5df3252932068`);
- `015_MtkTvInput.apk.matches.txt` (1 150 725 байт, blob SHA `e092f1e1c346c80811c05cb82aab98d900abd1a6`).

Эти файлы — дампы строк/символов из установленных APK, а не smali/decompiled source. Наличие названия класса/метода доказывает, что строка или идентификатор включены в бинарник, но не раскрывает полностью метод body, его параметрические значения, доступность или runtime call path.

## 1. В TvSettingsPlus есть штатная MJC Activity и fragment

В `TvSettingsPlus` найдены:
- `com.android.tv.settings.partnercustomizer.picture.MJCActivity`;
- `MJCFragment`;
- `MJCActivity$SettingsFragment`;
- `MenuMjcDemoDialog`;
- preferences `AdvanceVideoMJCPref`, `AdvanceVideoMJCEffectPref`, `AdvanceVideoMJCDemoPref`, `AdvanceVideoMJCDemoPartitionPref`;
- resources `partner_mjc.xml`, `partner_menu_mjc_demo.xml`.

Это существенно сильнее, чем один `tv-settings-configs.xml` entry: штатная Android TV Settings сборка содержит готовый MJC settings UI component и отдельные preferences для эффекта и demo partition. Но нельзя пока утверждать, что Tesla S906 показывает этот fragment: Activity может быть частью общего multi-model APK, а доступность зависит от customer/project flags и backend capability checks.

## 2. Найдены native setting IDs и MJC config names

В TV Settings binary присутствуют:

```text
CFG_VIDEO_VID_MJC_DEMO
CFG_VIDEO_VID_MJC_DEMO_STATUS
CFG_VIDEO_VID_MJC_EFFECT
CFG_VIDEO_VID_MJC_FUNC
CFG_VIDEO_VID_MJC_MODE

g_video__vid_mjc_demo
g_video__vid_mjc_effect
g_video__vid_mjc_func
g_video__vid_mjc_mode
g_video__vid_mjc_status
```

Это совпадает с уже известным Android Settings key `tv_picture_advance_video_mjc_effect` и с внешним MTK middleware mapping на `g_video__vid_mjc_effect`. Для следующего read-only запроса collector теперь читает эффект, функцию, режим, статус и demo key через `TVNative.getConfigValue_native`; для MJC ключей он также запрашивает min/max.

## 3. Известны enum уровни MediaTek MEMC

В TV Settings, Oceanus и MtkTvInput dumps обнаружены:
- `E_MTK_FAPI_DISP_MEMC_LEVEL_OFF`;
- `E_MTK_FAPI_DISP_MEMC_LEVEL_LOW`;
- `E_MTK_FAPI_DISP_MEMC_LEVEL_MID`;
- `E_MTK_FAPI_DISP_MEMC_LEVEL_HIGH`;
- тип `com.mediatek.twoworlds.factory.common.MtkTvFApiDisplayTypes$EnumMemcLevel`;
- `E_MTK_FAPI_DISP_PICTURE_PARAM_TYPE_MEMC_LEVEL`.

Это реальная OEM enum модель для уровней Off/Low/Mid/High. Она показывает, что MediaTek factory API предусматривает отдельный MEMC-level concept. Конкретные integer values для enum не выводятся из названий. Их нельзя угадывать или передавать в setter без получения значений из установленного runtime enum и проверки capability.

## 4. Factory Display wrapper и FRC device model

В `TvSettingsPlus` присутствуют:
- `com.mediatek.twoworlds.factory.MtkTvFApiDisplay`;
- `com.mediatek.twoworlds.factory.clientwrapper.MtkTvFApiDisplayWrapper`;
- callback `MtkTvFApiDisplayWrapper$getFrcDeviceInfoCb`;
- модель `MtkTvFApiDispExtFrcDeviceInfo`;
- HIDL type `vendor.mediatek.tv.mtktvfactory.V1_0.MtkTvFApiDispExtFrcDeviceInfo`;
- методы `getFrcDeviceInfo`, `getFrcConnectStatus`, `getFRCVersion`;
- field-like string `u32ExtFrcModel`.

В Factory API также присутствует system config key `E_MTK_FAPI_KEY_TYPE_SYS_BOARD_EXT_FRC_TYPE`. Совместное присутствие `ExtFrc`, `u32ExtFrcModel` и `SYS_BOARD_EXT_FRC_TYPE` указывает на то, что система умеет описывать тип/модель внешнего FRC. Это правдоподобный feature-gating механизм, но точная схема данных и значения пока не восстановлены.

## 5. Обнаружены MJC/FRC feature checks

В `OceanusLiveTv` и/или `MtkTvInput` dumps присутствуют имена:
- `hasMemc`;
- `getIsFrcEnable`;
- `getFrcflag`;
- `getFrcflag_native`;
- `getFrcConnectStatus`;
- `getFrcDeviceInfo`;
- `getFrc6m60Version`;
- `getMEMC`.

Также присутствуют diagnostic strings `getFrcflag_native called` и `getFrcDeviceInfo result =`, а в Settings dump — `MJC_EXT_TYPE== 6`. Это самые важные кандидаты для выяснения, почему UI скрывает MEMC: приложение может опрашивать board extension type, native FRC flag, hardware FRC connection и общий `hasMemc` gate перед показом эффекта.

Необходимо восстановить владельца класса и сигнатуру каждого метода на самом телевизоре. Наличие строки `getIsFrcEnable` не доказывает, что метод вернёт true на Tesla; неизвестно и то, опрашивает ли он FRC chip, build flag, eFuse или project configuration.

## 6. Oceanus PictureManager предоставляет отдельную MJC API

В `OceanusLiveTv` найден класс:

`TLOceanus.Tv.Service.PictureManager.PictureManager`

и модели:
- `EN_MEMC_EFFECT_MODE` с константами `OFF`, `LOW`, `MIDDLE`, `HIGH`, `INVALID`;
- `EN_MEMC_DEMO_PARTITION` с `NORMAL`, `DEBLUR_ONLY`, `FILE_ONLY`, `INVALID`.

Найдены методы:
- `getMemcEffectMode()`;
- `setMemcEffect(...)`;
- `getMemcDemoPartition()`;
- `setMemcDemoPartition(...)`;
- `getCurrentMemcEffect()`;
- `getCurrentMemcDemoPartitionMode()`;
- `transToMtkMemcEffectMode(...)` / `transToSkyMemcEffectMode(...)`;
- `transToMtkMemcDemoPartion(...)` / `transToSkyMemcDemoPartion(...)`.

Это показывает, что общий Oceanus middleware умеет маппить MJC effect modes как минимум на два vendor naming space — MediaTek и Skyworth. Это хорошо согласуется с TESLA/SKY_ platform prefix. При этом source body и runtime API signatures отсутствуют в symbol dump. `setMemcEffect` и `setMemcDemoPartition` — изменяющие методы; их не вызывать до восстановления signature, capability gate и точной runtime конфигурации.

## 7. UI имеет ресурсы для bypass-варианта — это не тот же bypass, что у FRC clocks

У Settings resources есть отдельные наборы:
- `picture_advanced_vedio_mjc_effect_entries_values`;
- `picture_advanced_vedio_mjc_effect_entries_values_with_bypass`;
- `picture_advanced_vedio_mjc_effect_entries_with_bypass`.

Это указывает на два списка уровней MJC UI — обычный и с bypass option. Не следует смешивать option/enum `MEMC_LEVEL_BYPASS` (старый MStar effect mode) с function `MDrv_FRC_ByPass_Enable`, которая в родственной M7621 реализации отключает FRC clocks/MIU. Это разные уровни abstraction и разные действия. В Tesla их integer semantics ещё не установлены.

## 8. Что теперь наиболее вероятно в Tesla

Собранная по файлам Tesla архитектура выглядит так:

```text
TvSettingsPlus MJCActivity / MJCFragment
        │
        ├── Android settings key tv_picture_advance_video_mjc_effect
        │
        └── MediaTek/Oceanus PictureManager MJC API
               │
               ├── capability gates: hasMemc / getIsFrcEnable / getFrcflag_native
               ├── MJC effect / mode / demo partition
               └── MTK ↔ Skyworth enum mapping
                      │
                      ├── TVNative config IDs g_video__vid_mjc_*
                      ├── Factory IMtkTvFApiDisplay FRC info/status
                      └── MStar Utopia XC/PQ/FRC implementation
```

Это гипотетическая связка по совпадающим идентификаторам и методам в разных APK. Её нельзя считать доказанным call graph, пока не исследованы владельцы/сигнатуры на установленной прошивке и native call sites.

## 9. Что делает новый collector

`MEMC/collect_mjc_native_backend_audit.ps1` обновлён. При `-EnableNativeGetter` он теперь рефлексивно ищет metadata только у классов:
- `MtkTvFApiDisplay` и `MtkTvFApiDisplayWrapper`;
- `EnumMemcLevel` и `MtkTvFApiDispExtFrcDeviceInfo`;
- `MJCActivity`, `MJCFragment`, `SettingsFragment`, `MenuMjcDemoDialog`;
- Oceanus `PictureManager` и оба MEMC enums;
- `TVNative`.

Helper печатает только method signatures, интересующие fields и enum constants; он не вызывает `getInstance()`, FRC HIDL methods, `getMemcEffectMode`, `hasMemc`, `getIsFrcEnable`, `setMemcEffect` или любые display/PQ setters. Из native config API он вызывает только `TVNative.getConfigValue_native` и `getMinMaxConfigValue_native` для перечисленных MJC/dejudder keys.

На ПК embedded Java source compiled with `javac -source 8 -target 8` and was packaged into JAR. Скрипт PowerShell пока не выполнялся на реальном Windows PC и target TV; remote class availability, shell classpath и SELinux access остаются непроверенными.

Запуск с безопасной проверкой метаданных и только native config getters:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\MEMC\collect_mjc_native_backend_audit.ps1 -EnableNativeGetter
```

Скрипт сохраняет локальный отчёт и ZIP. После запроса helper JAR из `/data/local/tmp` удаляется. Ни Settings DB, ни properties, ни MJC/FRC setters не меняются.

## 10. Вывод

Теперь в собственных Tesla APK dumps подтверждены штатный MJC settings UI, MJC effect/mode/demo IDs, уровни Off/Low/Mid/High, Oceanus PictureManager API, MTK/Sky enum mapping и несколько FRC/MEMC capability-check names. Это реальная OEM software chain, не внешний проект и не фиктивный overlay.

Но решающее пока неизвестно: что именно возвращают `hasMemc`, `getIsFrcEnable`, `getFrcflag_native`, `getFrcConnectStatus`; какое `u32ExtFrcModel` реально указывает эта плата; и как `setMemcEffect` доходит до M7332 hardware backend. Пока не получены их signatures/runtime values и call chain, изменение MJC effect или factory picture params было бы гаданием.

**Следующая цель — получить exact reflection metadata и read-only native getter results с установленной Tesla firmware.** После этого можно определить, скрывает ли UI функцию feature flag, отсутствующий внешний FRC, неподдерживаемый board profile или неподключённый backend.
## 11. Дополнительные MJC identifiers и support-type gate в TvSettingsPlus

Повторный полный разбор уникальных строк `TvSettingsPlus` выявил ещё:
- `isSupportMJC` — отдельный support-check identifier в штатном MJC settings binary;
- `m_u32SupportExtFrcType` внутри строки `DispoutConfig`;
- `$DispoutConfig:m_u32SupportExtFrcType`;
- `E_MTK_FAPI_KEY_TYPE_SYS_BOARD_EXT_FRC_TYPE`;
- `APP_CFG_CUST_CMD_VID_MJC_DEMO_MMD`, `APP_CFG_CUST_CMD_VID_MJC_EFFECT_MMD`, `APP_CFG_CUST_CMD_VID_MJC_MODE_MMD`;
- `mjc_left`, `mjc_mid`, `mjc_right` и drawable assets `partner_mjc_all.png`, `partner_mjc_demo.png`, `partner_mjc_on_off.png`;
- `MODE_BYPASS`, `UNDEFINE_MJC`.

Это дополнительно подтверждает, что Settings UI различает `MJC supported` и несколько vendor/display-specific режимов; отдельный `SupportExtFrcType` может быть частью hardware profile selection. Пока неизвестно, проверяет ли `isSupportMJC` сам M7332 hardware, внешний FRC model, panel profile, project config или лицензии. Имена custom command keys с суффиксом `_MMD` зафиксированы, но нельзя трактовать суффикс как конкретную подсистему без call path/enum declaration.

Новый collector дополнительно отражает `MtkTvFApiDisplayTypes$DispoutConfig`, чтобы снять точный набор полей `m_u32SupportExtFrcType` и возможных связанных параметров с установленного class metadata.
## 12. Дополнительный белый список read-only runtime getter вызовов

В optional режиме `-EnableNativeGetter` collector теперь не ограничивается `TVNative` config keys. После отражения method metadata он пытается получить singleton через статический no-argument `getInstance()` и вызывает только exact whitelist безаргументных getters:

`getFrcConnectStatus`, `getFrcDeviceInfo`, `getFRCVersion`, `getFrcflag`, `getFrcflag_native`, `getIsFrcEnable`, `getMEMC`, `hasMemc`, `isSupportMJC`, `getMemcEffectMode`, `getMemcDemoPartition`, `getCurrentMemcEffect`, `getCurrentMemcDemoPartitionMode`.

Вызов пропускается, если метод требует параметры или callback, объект не удалось безопасно получить через `getInstance()`, или method body недоступен. Для объекта результата helper выводит тип и primitive/string/enum fields; в частности, это может раскрыть `u32ExtFrcModel` у `MtkTvFApiDispExtFrcDeviceInfo`. HIDL generated callback API с параметрами не вызывается напрямую.

Никакие методы `set*`, `setMemcEffect`, `setMemcDemoPartition`, `set_picture_param`, `set_pq_value`, `set_freerun_control`, `set_output_timing`, `MDrv_FRC_ByPass_Enable` и другие bypass/setters не присутствуют в whitelist. Это read-query режим, но vendor getter может открыть IPC к TV service, поэтому он запускается только при явном `-EnableNativeGetter`.
## 13. Запуск

Для Windows можно запустить `MEMC/RUN_MJC_NATIVE_AUDIT.bat` двойным щелчком. Он проверит ADB и запустит:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\MEMC\collect_mjc_native_backend_audit.ps1 -EnableNativeGetter
```

Нужно, чтобы телевизор был подключён и ADB уже авторизован. Для дополнительной Java части нужен JDK с `javac`/`jar`; если их нет, сборщик всё равно выполнит системную инвентаризацию, запишет, что getter probe пропущен, и не загрузит helper на телевизор. Архив появится рядом с BAT в папке `MEMC`.
## 14. Контекст по `MEMC LD run led` в другом Skyworth

В 4PDA теме Skyworth G2A (MT5891/Android 7–8) найдено сообщение, где пользователь сообщает, что пункт `MEMC LD run led` при переключении в On не добавлял плавности/пунктов обычного MEMC меню и возвращался в Off после выключения телевизора. В обсуждении также упоминается региональная доступность MEMC на той модели. Эта платформа не идентична TESLA S906, поэтому это лишь аналоговое наблюдение. Оно не подтверждает, что пункт TESLA — LED test или region flag, но показывает, что надпись не гарантирует управления frame interpolation. Поэтому не трогать его и продолжать через явные MJC UI/API и feature-gates.
