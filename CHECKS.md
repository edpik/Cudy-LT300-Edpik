# Проверка сборки Cudy LT300 v3

Исходники kidala123, тег v25.12.6.r2, коммит 45e72ff86ba0cdc9a2a944a89ec370281fe53056. Профиль ramips/mt76x8, cudy_lt300-v3. Сборка не прошивает устройство.

## До установки

1. Сохраните на ПК архив настроек, контрольные суммы и исходный образ автора для возврата. Сырой дамп mtd3 нельзя загружать в LuCI как sysupgrade.
2. Откройте Actions → LT300 v3 firmware → успешный запуск. Распакуйте артефакт в отдельную папку. В этой папке откройте Windows PowerShell.
3. Проверьте образ и список пакетов. При ошибке остановитесь.

```powershell
$img = 'openwrt-ramips-mt76x8-cudy_lt300-v3-squashfs-sysupgrade.bin'
$expected = (Get-Content .\SHA256SUMS | Where-Object { $_.EndsWith("  $img") })
if (@($expected).Count -ne 1) { throw 'Checksum missing or duplicated' }
if ((Get-FileHash $img -Algorithm SHA256).Hash -ne ($expected -split '\s+')[0]) { throw 'SHA256 mismatch' }
if ((Get-Item $img).Length -ge 16252928) { throw 'Image too large' }
Select-String -Path .\*.manifest -Pattern 'wireguard|kmod-tun|modemdata|modemband|lite-watchdog|sms-tool'
```

Контрольная сумма из архива проверяет целостность при передаче. Сверьте также источник и коммит запуска. Не загружайте архивы настроек и ключи в GitHub.

## Проверка на роутере без записи во Flash

Сначала проверьте модель, свободное место и доступную память.

```powershell
ssh root@192.168.10.1 "cat /tmp/sysinfo/board_name; df -h /tmp; free"
```

Только для cudy,lt300-v3 при достаточном запасе памяти выполните в той же папке PowerShell

```powershell
scp -O $img root@192.168.10.1:/tmp/lt300-check.bin
ssh root@192.168.10.1 "sha256sum /tmp/lt300-check.bin"
```

Сравните с Get-FileHash. При совпадении выполните проверку совместимости

```powershell
ssh root@192.168.10.1 "sysupgrade -T /tmp/lt300-check.bin && echo VALIDATION_OK"
```

При ошибке не используйте принудительную прошивку. Удалите временную копию после проверки

```powershell
ssh root@192.168.10.1 "rm -f /tmp/lt300-check.bin"
```

Даже VALIDATION_OK не гарантирует загрузку, связь LTE и работу Wi-Fi. Устанавливайте только при физическом доступе, стабильном питании и наличии проверенного способа восстановления. После чистой установки задайте пароль root и замените заводской пароль Wi-Fi. Проверьте wwan, настройки Lite Watchdog и расписание cron. Сборка добавляет обработчик восстановления и проверку блокировки. Сам монитор требует отдельного включения. WireGuard требует настройки пиров после установки.
