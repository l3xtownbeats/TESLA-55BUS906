# Сопоставление libutopia MEMC/FRC с открытым MStar Utopia API

Дата: 2026-11-29. Это сопоставление экспортов Tesla `libutopia.so` с открытым родственным MStar Utopia source (ветка UTPA2-700, commit `53ee8cc121a030b8d368113ac3e966b4705770ef`). Источник — не точная прошивка TESLA и не код M7332; использовать его можно для восстановления именования и архитектуры, но нельзя переносить регистры, enum значения или команды на MT9602/M7332.

## 1. Реальный смысл `MDrv_FRC_ByPass_Enable` в родственной реализации

В открытом `modules/xc/drv/xc/mdrv_frc.c` функция имеет сигнатуру:

```c
void MDrv_FRC_ByPass_Enable(void *pInstance, MS_BOOL bEnable);
```

Она просто передаёт `bEnable` в `MHal_FRC_ByPass_Enable`. В M7621 HAL при `bEnable=true` отключаются FRC clock/MIU paths и включается MIU mask; при `bEnable=false` FRC clocks/MIU paths возвращаются. Следовательно, это **bypass/обход аппаратного FRC пути**, а не уровень MEMC и не прямое включение интерполяции. Вызов такой функции без точной runtime-конфигурации может отключить FRC аппаратную цепочку. Не вызывать на TESLA.

Важно: это body из M7621 HAL, не точная реализация M7332. Оно объясняет семантику API в родственной ветке; текущий бинарник Tesla всё равно должен быть исследован отдельно.

## 2. В родственной платформе есть отдельная команда уровня MEMC

В `modules/xc/hal/M7621/xc/include/mhal_frc.h` обнаружены типы уровней:

```c
MEMC_LEVEL_OFF
MEMC_LEVEL_LOW
MEMC_LEVEL_MID
MEMC_LEVEL_HIGH
MEMC_LEVEL_BYPASS
MEMC_LEVEL_BYPASS_64 = MEMC_LEVEL_BYPASS
MEMC_LEVEL_BYPASS_55
```

В этом же HAL объявлен метод:

```c
MS_BOOL Hal_XC_FRC_R2_Enable_MEMC(void *pInstance, MS_U16 u16MEMCLevel);
```

Его body в `mhal_frc.c` отправляет однопараметрическую mailbox-команду `E_XC_FRC_MB_CMD_SET_MFC_MDOE` во внешний FRC-R2 и передаёт `u16MEMCLevel`. Это принципиально другой путь, чем `MDrv_FRC_ByPass_Enable`: первый задаёт MEMC level внешнему R2 processing device, второй включает bypass самого FRC pipeline.

Это даёт правдоподобную архитектурную связь с найденным в Tesla Factory HIDL типом `MtkTvFApiDispExtFrcDeviceInfo`: OEM stack может иметь общий интерфейс опроса внешнего FRC. Но тождество этих двух API и наличие внешнего чипа на TESLA не подтверждены.

## 3. FRC pipeline и MEMC frame memory в открытом коде

В общем `mdrv_frc.c` обнаружены следующие операции:
- `MDrv_FRC_Init` вызывает SoC HAL `MHal_FRC_Init`;
- `MDrv_FRC_SetMemFormat` получает `u32FRC_MEMC_MemAddr`, рассчитывает размер кадра и назначает base addresses для FRC IPM/OPM;
- `MDrv_FRC_IPM_Init` настраивает input-memory path, в том числе `MHal_FRC_IPM_SetIp2Mc(ENABLE)` и количество frame buffers;
- `MDrv_FRC_OPM_Init` настраивает output-memory path;
- `MDrv_FRC_SetMemoryAddress` сохраняет адреса и размеры отдельных FRC input/PQ buffers в private context (для соответствующих build configurations).

Это реальная frame-buffered FRC hardware pipeline с MEMC-named memory region, не просто UI-настройка. Но код обобщённый и содержит `#if`-ветви, поэтому он не доказывает, что вся эта цепочка присутствует/собрана для M7332.

## 4. PQ delay API подтверждён заголовком

Открытый `modules/pq/drv/pq/drvPQ.h` объявляет:

```c
MS_U16 MDrv_PQ_GetDelayTimeByMemc(SCALER_WIN eWindow, MS_U32 u32MemcFrameDelay);
```

Комментарий API прямо определяет его как получение PQ delay time по MEMC frame delay. Это подтверждает смысл найденного в Tesla `MDrv_PQ_GetDelayTimeByMemc`: он предназначен для расчёта задержки видеотракта, учитывающего число кадров задержки MEMC. Это getter timing/delay, а не setter MEMC уровня.

Соседняя функция `MDrv_PQ_ChangeMemConfigFor3D` имеет множество параметров для 3D/MADi memory format, BPP и table indexes. Поэтому её MEMC-похожее слово `MemConfig` не делает её переключателем интерполяции.

## 5. Как это сопоставляется с TESLA M7332

В полном строковом дампе Tesla `001_libutopia.so.matches.txt` действительно есть:
- `MDrv_FRC_ByPass_Enable`;
- `MDrv_FRC_IsByPass_MEMC` (дополнительный symbol, отсутствует в просмотренной открытой версии `mdrv_frc.c`);
- `MDrv_PQ_GetDelayTimeByMemc` и `_U2`;
- FRC MEMC buffer address/size strings, `MEMC_FIRSTFRAMEOUT`, `MemcPerFrame` и bypass/read-write counters.

Это делает связь закрытого Tesla binary с MEMC-aware FRC/PQ path существенно более убедительной. Но точная функция `MDrv_FRC_IsByPass_MEMC` пока без публичной сигнатуры: мы не знаем, что именно она возвращает, какие условия проверяет и с какими call sites связана. Не вызывать её через guessed ctypes/JNI.

На другой стороне, открытый M7332 BSP `TCLOpenSource/mt9221` имеет generic R2 driver, но `drivers/mstar2/hal/m7332/r2/mhal_r2.c` оставляет `MHal_FRC_R2_Enable/Disable` как заглушки `Chip not support`; `MSTAR_R2` / `MSTAR_FRC_R2` defaults в Kconfig равны `n`. В открытом дереве отсутствует M7332 XC FRC HAL implementation source. Значит, старый M7621 R2 mailbox MEMC route нельзя считать работающим на Tesla M7332.

## 6. Что теперь наиболее вероятно

Собранная картина содержит как минимум три отдельных слоя, которые нельзя смешивать:

1. **General FRC data path** — frame buffers, IPM/OPM, output timing, FRC clocks and MIU; `MDrv_FRC_ByPass_Enable` относится к обходу этого слоя.
2. **External FRC-R2 MEMC** — отдельная mailbox-команда `Enable_MEMC(level)` к R2 processor с уровнями Off/Low/Mid/High/Bypass в более старом MStar platform code. На публичном M7332 HAL этот R2 path unsupported.
3. **PQ/MJC MEMC bookkeeping** — `g_video__vid_mjc_effect` candidate native key, `MDrv_FRC_IsByPass_MEMC`, `MDrv_PQ_GetDelayTimeByMemc`, MEMC delay/buffer diagnostics. Это наиболее интересный закрытый участок в Tesla, но тело и путь вызова ещё не восстановлены.

## 7. Безопасный план

- Не вызывать `MDrv_FRC_ByPass_Enable`: это не MEMC level setter и в открытой M7621 реализации переводит FRC в power-gated bypass.
- Не вызывать `Hal_XC_FRC_R2_Enable_MEMC`: это mailbox control external R2, а M7332 public R2 HAL не поддерживает его запуск.
- Приоритет статического анализа Tesla ELF — точная сигнатура и body `MDrv_FRC_IsByPass_MEMC`, call sites `MDrv_PQ_GetDelayTimeByMemc`, и структура `pFRCInfo`.
- На устройстве сначала допустим только проверенный getter-only `TVNative.getConfigValue_native` / `getMinMaxConfigValue_native` из нового collector; не изменять MJC key.
- Для FRC HIDL — восстановить `.hal` type definitions и actual implementation `vendor.mediatek.tv.mtktvfactory@1.0-imp.so`; не использовать случайные binder transaction numbers.

## Источники

- MStar Utopia `mdrv_frc.c`: https://github.com/jockyw2001/utopia/blob/53ee8cc121a030b8d368113ac3e966b4705770ef/UTPA2-700.0.x/modules/xc/drv/xc/mdrv_frc.c
- MStar Utopia `mdrv_frc.h`: https://github.com/jockyw2001/utopia/blob/53ee8cc121a030b8d368113ac3e966b4705770ef/UTPA2-700.0.x/modules/xc/drv/xc/include/mdrv_frc.h
- MStar Utopia M7621 `mhal_frc.c`: https://github.com/jockyw2001/utopia/blob/53ee8cc121a030b8d368113ac3e966b4705770ef/UTPA2-700.0.x/modules/xc/hal/M7621/xc/mhal_frc.c
- MStar Utopia M7621 `mhal_frc.h`: https://github.com/jockyw2001/utopia/blob/53ee8cc121a030b8d368113ac3e966b4705770ef/UTPA2-700.0.x/modules/xc/hal/M7621/xc/include/mhal_frc.h
- MStar Utopia `drvPQ.h`: https://github.com/jockyw2001/utopia/blob/53ee8cc121a030b8d368113ac3e966b4705770ef/UTPA2-700.0.x/modules/pq/drv/pq/drvPQ.h
- M7332 R2 no-op HAL (separate SoC source): https://github.com/TCLOpenSource/mt9221/blob/098aa173622fa59a5531b9b01d8f9fc3b0e539f8/drivers/mstar2/hal/m7332/r2/mhal_r2.c