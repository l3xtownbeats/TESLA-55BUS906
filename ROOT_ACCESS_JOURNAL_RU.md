# TESLA S906 / SW4H — журнал исследования ROOT

Дата записи: 2026-12-09
Устройство: Tesla S906 / SW4H_Tesla (SW4H), платформа MStar M7332
Android 10 / API 29; kernel Linux 4.19.79+; security patch 2022-04-05.

## 1. Цель и ограничения
Цель — получить настоящий ROOT (UID 0). Работа строго без ПК, непосредственно через интерактивную Android ADB Shell телевизора. Не предлагать PowerShell, Start-Sleep, команды adb/fastboot на компьютере. Не повторять завершённые проверки без причины. Не трогать исправную систему, не выполнять unlock, flash, factory reset и запись в разделы/MBOOT/EEPROM/NVRAM без отдельного подтверждённого безопасного плана. Не выдавать неподтверждённую команду за рабочий эксплойт.

## 2. Сборка
- Fingerprint: SW/SW4_TG/SW4H:10/QTG3.200617.002/20220523:user/release-keys
- Android release 10; SDK 29.
- Kernel: Linux 4.19.79+ #1 SMP PREEMPT Tue May 31 22:19:42 CST 2022.
- Kernel compiler: Android clang 9.0.3.
- Security patch: 2022-04-05.

## 3. Состояние ROOT и защиты
- id подтверждает uid=2000(shell), gid=2000(shell), SELinux context u:r:shell:s0.
- su -c id: /system/bin/sh: su: inaccessible or not found.
- su, daemonsu, magisk, busybox не найдены; доступны /system/bin/toybox и /system/bin/run-as.
- run-as com.android.shell id: package not an application: com.android.shell; повышения привилегий нет.
- ro.debuggable=0; ro.secure=1; service.adb.root пусто.
- getenforce=Enforcing.
- SUID-поиск в /system/bin, /system/xbin, /vendor/bin, /vendor/xbin не обнаружил файлов.
- /system/bin/run-as имеет права -rwxr-x--- root shell, без SUID.
- Ранее подтверждены ro.boot.vbmeta.device_state=locked, ro.boot.verifiedbootstate=green, ro.boot.veritymode=enforcing, ro.boot.avb_version=1.1, ro.adb.secure=1.
- Чтение защищённых boot/recovery/vbmeta/MBOOT разделов от непривилегированного shell ранее завершалось Permission denied. Не повторять.

## 4. Ядро и интерфейсы
- Из /proc/config.gz: CONFIG_SECCOMP=y, CONFIG_MODULES=y, CONFIG_OVERLAY_FS=y.
- Остальные запрошенные опции (включая USER_NS и DIRTY_COW) в выводе не показаны; их состояние неизвестно.
- /proc/sys/kernel/perf_event_paranoid=3.
- /proc/sys/kernel/unprivileged_userns_clone отсутствует/недоступен; вывод не доказывает включение или отключение user namespaces.
- /sys/kernel/security существует, но пуст; /sys/fs/selinux смонтирован.
- В /dev присутствуют MStar-устройства /dev/MBOOT, /dev/MPOOL, /dev/mik!*, /dev/mstar_share_resource и TEE-устройства /dev/tee0, /dev/teepriv0, /dev/opteearmtz00. Сам факт наличия не даёт shell доступа.
- /dev/MBOOT и /dev/MPOOL принадлежат root с правами crw-------; shell не имеет доступа.
- CONFIG_MODULES=y не означает, что shell может загружать модули; CONFIG_OVERLAY_FS=y не является способом получения ROOT.

## 5. Неправильно введённые Fastboot-команды
adb, Start-Sleep и fastboot были введены внутри интерактивной Android Shell и вернули inaccessible or not found. Это ожидаемо для данной оболочки и не является проверкой доступности Fastboot на устройстве. Пользователь запретил инструкции, требующие ПК; не предлагать их повторно.

## 6. Итог
На штатной загрузке подтверждён только непривилегированный shell UID 2000. Готовый проверенный ROOT-эксплойт для точной комбинации Tesla S906 / SW4H / M7332 / Android 10 / kernel 4.19.79+ пока не установлен. Нельзя считать любой публичный эксплойт для Linux 4.19 или другого M7332-телевизора применимым без проверки точной сборки, vendor backports, конфигурации и SELinux.

## 7. Следующее направление
1. Исследовать оригинальный factory firmware BIN и MStar upgrade-структуру офлайн, без изменения телевизора.
2. Разобрать MBOOT и MBOOTBAK, boot/recovery/vbmeta и карту разделов по заводскому образу.
3. Проверить MStar Key Bank, Secure Boot и AVB. Различать извлечение ключевого материала и возможность подписать модифицированные образы; AES-ключ сам по себе не доказывает возможность подписывать Secure Boot/AVB.
4. Сопоставить конфигурацию ядра и vendor-компоненты с уязвимостями, проверяя применимость к точному fingerprint и kernel build.
5. До подтверждения воспроизводимого безопасного метода не изменять boot, vbmeta, MBOOT, EEPROM, NVRAM и системные разделы.

## 8. Архив прошивки
Ранее найден репозиторий с частями архива MstarUpgrade_no_tvcertificatetvconfig_20220601, предположительно 37 томов. Один том имеет аномальное имя part022.rar. Целостность томов и успешная сборка архива пока не подтверждены; нельзя утверждать, что архив распакован или boot/MBOOT извлечены.
Ранее записанный SHA-256 factory BIN: 7d78ed17b02a2a422502877e245bd65ceb4b4de6fb65a40bc95e8676f1ee18dd. Перед использованием сверить фактический файл и хеш.

## 9. Не повторять и критерий успеха
Не повторять без новой причины: проверки su/magisk/run-as com.android.shell; тот же поиск SUID; dd-чтение защищённых разделов от shell; Fastboot-команды внутри Android Shell.
ROOT считается полученным только при фактическом выводе id с uid=0(root). Наличие бинарника su, изменение свойства или сообщение приложения об успехе недостаточно.

## 10. Инвентаризация томов factory firmware — 2026-12-09
Проверено дерево Git-репозитория l3xtownbeats/TESLA-55BUS906-UPDATE- через GitHub API (только метаданные дерева; бинарные данные томов не скачивались и не распаковывались).
- Найдены 36 файлов с шаблоном MstarUpgrade_no_tvcertificatetvconfig_20220601.partNNN.rar: тома 001–021 и 023–037.
- Найден отдельный файл part022.rar размером 25,165,824 байта; его Git blob SHA: e528c3e2099f30a4ab9f085f9a44903feca31580.
- Таким образом, в дереве присутствуют 37 томов по последовательности 001–037, но том 022 имеет отличающееся имя. Это подтверждает наличие кандидата на недостающий том по номеру, но не подтверждает целостность RAR-набора или совпадение его содержимого с ожидаемым томом.
- Том 037 имеет размер 16,330,493 байта; остальные перечисленные тома — 25,165,824 байта.
- Полный SHA-256 исходного factory BIN, извлечённого из архива, пока не перепроверен; указанный выше хеш остаётся ранее записанным ориентиром.
- Следующий безопасный шаг — получить/проверить бинарные тома в доступной среде и проверить RAR integrity, затем извлечь только нужные образы для read-only анализа. Никаких записей на телевизор.
