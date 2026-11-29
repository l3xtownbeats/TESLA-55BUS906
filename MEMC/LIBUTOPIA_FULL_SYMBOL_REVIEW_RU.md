# Полный разбор строк и символов libutopia.so: MEMC/FRC/PQ

Дата: 2026-11-29. Источник: `MEMC/001_libutopia.so.matches.txt`, blob SHA `208d67a03c19ce234973a2526c41f81887266ab3`, размер дампа 3 935 437 байт. Это строковый/символьный дамп, извлечённый из `001_libutopia.so`; это **не** полный дизассемблер и не подмена самого ELF-файла.

## 1. Самая важная новая группа символов

В полном дампе обнаружены не только ранее известные `MDrv_SYS_GetMemcConfg` / `HAL_SYS_GetMemcConfg` и HSE функции, но также:

- `MDrv_FRC_IsByPass_MEMC` — новый кандидат на проверку bypass-состояния MEMC в FRC backend. По имени это, вероятно, getter состояния bypass, но сигнатура, возвращаемые значения, call sites и связь с активным движком неизвестны. Вызов пока не выполнялся.
- `MDrv_FRC_ByPass_Enable` — функция изменения bypass режима. Нельзя считать её enable-MEMC: включение bypass обычно означает обход обработки, а точная семантика здесь не восстановлена. Не вызывать.
- `MDrv_FRC_Init` — инициализация FRC слоя; не доказывает, что ME/MC interpolation запущена.
- `MDrv_FRC_IPM_Init`, `MDrv_FRC_OPM_Init`, `MDrv_FRC_SetMemoryAddress`, `MDrv_FRC_UpdateMDE` — буферный/пиксельный/выходной FRC pipeline; указывают на инфраструктуру обработки кадров, но не на конкретную доступную MEMC функцию.
- `MDrv_PQ_GetDelayTimeByMemc` и `_U2` — запрос задержки, учитывающей MEMC. Это наиболее явная новая связь PQ delay-management с MEMC.
- `MDrv_PQ_SetFastPlaybyMemcDbg` и `_u16PQProcfsFastPlayByMemc` — debug/procfs-fast-play path, связанный с MEMC; это не штатный пользовательский переключатель.
- `MDrv_PNL_Is_SupportFRC` — проверка FRC поддержки панели. FRC в этом имени не обязательно означает motion interpolation; это может быть frame-rate conversion / panel timing capability.
- `MDrv_PQ_ChangeMemConfigFor3D` и `_U2` — конфигурация памяти для 3D path; не считать MEMC setter.
- `MDrv_XC_MemControl_Switch_Method_By_Vcnt` — переключение метода memory control с привязкой к vertical count; по имени это control/synchronization path, не motion estimator.

Эти строки делают наличие MEMC-aware logic в библиотеке более вероятным, чем считалось по краткому probe. Но одна общая libutopia.so может содержать код для нескольких чипов/проектов и условно отключённых функций. Поэтому экспорт символа ещё не равен рабочему backend на Tesla 9K53G/55G7A.

## 2. Сильные MEMC debug strings

Найдены буквальные диагностические строки:

```text
perMemc:MemcPerFrame=%d
MemcPerFrame:%d
Memcdelay:MEMC_FIRSTFRAMEOUT=%d
MEMC_FIRSTFRAMEOUT:%d
pFRCInfo->u32FRC_MEMC_MemAddr
pFRCInfo->u32FRC_MEMC_Memsize
XC_PQ_FRC_MEMC_BYPASS_RW_DIFF_COUNT:
XC_PQ_FRC_RW_DIFF_COUNT:
XC_PQ_FRC_RW_DIFF_COUNT_DECIMAL:
```

Интерпретация:
- `MEMC_FIRSTFRAMEOUT` и `MemcPerFrame` — признаки диагностического учёта MEMC output/frame delay.
- `FRC_MEMC_MemAddr` / `FRC_MEMC_Memsize` — признаки структуры, где FRC path знает адрес и размер MEMC-related frame memory.
- `XC_PQ_FRC_MEMC_BYPASS_RW_DIFF_COUNT` — счётчик/диагностика различий между read/write bypass состоянием. Точный смысл полей надо восстановить из функции/структуры, не выдумывать.

Это уже сильнее, чем один ключ Android Settings: библиотека явно знает MEMC-specific buffer/delay/bypass сущности. Но не известно, включена ли соответствующая часть условно для этой платы, какую hardware capability она требует и есть ли физический ME/MC блок.

## 3. Что не следует ошибочно принять за MEMC

В дампе также множество motion/FRC названий, но они относятся к другим операциям:

- `MApi_XC_ACE_DNR_*Motion`, `MDrv_XC_ACE_DNR_GetMotion`, `Hal_ACE_DNR_GetMotion` — motion information для ACE/DNR noise reduction; это не доказательство кадровой интерполяции.
- `MDrv_PQ_MADiForceMotionC/Y`, `MST_MADi_Motion_*`, `PQ_IPTAB_MADi_Motion_*`, `MDrv_PQ_EnableMADIForce` — motion-adaptive deinterlacing (MADi), обработка interlaced fields/line motion; не равно MEMC для кадров 24p/60p.
- `MDrv_HVD_EX_Enable_New_Slow_Motion` — codec slow-motion/trick-play path, не гарантирует синтез промежуточных кадров.
- `MDrv_VDEC_*FrcMode`, `MApi_VDEC_*SetFrcMode`, `MDrv_DMS_Video_FRC_*`, `MDrv_SC_Cal_FRC_Output_Vfreq`, `MApi_XC_Get_FRC_InputTiming` — управление режимами/таймингами/частотой вывода. Само слово FRC не доказывает ME/MC motion compensation.
- `MDrv_PNL_Is_SupportFRC` — панельный FRC/timing capability check; без enum/реализации не трактовать как MEMC capability.
- `MDrv_PQ_ChangeMemConfigFor3D` — 3D frame-memory layout, не MEMC effect.

Таким образом, поиск просто по `motion`, `FRC` или `frame` создаёт много ложных совпадений. Важнее точные MEMC-specific names и реальные call paths.

## 4. Что надо выяснить в бинарном коде

Приоритеты дизассемблирования полного ELF `001_libutopia.so`, если его машинные байты доступны локально:

1. Найти точную сигнатуру, адрес и body `MDrv_FRC_IsByPass_MEMC`; установить, читает ли она переменную/регистр/feature flag и что значит return value.
2. Найти body и xrefs `MDrv_FRC_ByPass_Enable`; определить, какой флаг/регистры/команды он меняет. Не вызывать его на телевизоре.
3. Найти body `MDrv_PQ_GetDelayTimeByMemc`; понять, откуда берётся задержка и какие условия включают её расчёт.
4. Восстановить структуру `pFRCInfo`, offset/size `u32FRC_MEMC_MemAddr` и `u32FRC_MEMC_Memsize`, проверить, какие функции её заполняют.
5. Разобрать `MEMC_FIRSTFRAMEOUT`/`MemcPerFrame` debug context и условие отключения fast play.
6. Сопоставить результаты с `IMtkTvFApiDisplay`/Factory service implementation и текущим runtime profile/feature gating.

В текущем репозитории сохранён `.matches.txt`, но машинный код `001_libutopia.so` не удалось получить через UTF-8-only GitHub connector. Поэтому адреса, body и call graph этих новых символов здесь не заявляются.

## 5. Практический результат

Теперь можно уверенно сказать:
- в `libutopia.so` есть отдельные MEMC-aware FRC/PQ symbol names, debug strings, delay tracking и buffer metadata;
- найден потенциальный status/bypass getter `MDrv_FRC_IsByPass_MEMC` и потенциальный bypass setter `MDrv_FRC_ByPass_Enable`, но ABI не восстановлен;
- это повышает вероятность, что библиотека содержит общий MEMC software path либо совместимый код для семейства чипов;
- не установлено, что этот path поддерживается конкретным M7332/9K53G/55G7A и подключён к установленной панели;
- M7332 public FRC-R2 HAL всё ещё no-op, но R2 route — только один отдельный механизм. Закрытый XC/PQ/MEMC path остаётся предметом исследования.

**Решение:** не писать случайный `settings put`, не вызывать `MDrv_FRC_ByPass_Enable`, не менять PQ/Factory/NVRAM и не переключать `MEMC LD run led`. Следующий шаг — именно статическое восстановление сигнатур и call graph на машинном ELF, плюс read-only native getter из нового сборщика.