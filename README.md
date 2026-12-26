# MoggVPN — VPN-клиент для iPhone и iPad (iOS 16.3+), сборка под TrollStore

Универсальный VPN-клиент на Swift + SwiftUI с Packet Tunnel Network Extension
на Xray-core (SwiftyXrayKit, закреплённая ревизия
`3c5405521ae547de110f6ea65df00b1c05f6a0bc`, MTU 1360) и встроенным
HUD/ESP-модулем из PastaWare (`Cheat/`). Репозиторий `tekkira-jar/pasta`
содержит только этот проект.

## Установка через TrollStore

1. В GitHub Actions запустится сборка, в артефактах — **`MoggVPN.tipa`**
   (прямая ссылка, без архива) и `MoggVPN.tipa.sha256`.
2. Открой `.tipa` в TrollStore → Install. TrollStore сохраняет entitlements,
   поэтому платформенные права HUD-воркера и право `packet-tunnel-provider`
   доезжают до устройства.
3. Bundle ID (`app.lumaclient.ios` / `app.lumaclient.ios.Tunnel`) сохранён от
   прежних версий для обновления поверх установленной.

## Зависимости (из pasta + VPN)

- Фреймворки PastaWare (`project.yml`, секция `dependencies`):
  UIKit, Foundation, QuartzCore, AVFoundation, CoreFoundation, IOKit,
  CoreGraphics, CoreMedia + `-Wl,-undefined,dynamic_lookup`;
  приватные заголовки — `Cheat/headers/`, поиск по `Cheat/{helpers,unity_api,
  drawing_view,sources,sources/KIF}`.
- VPN: NetworkExtension + Network.framework, SwiftyXrayKit → LibXray
  (бинарная зависимость с checksum в её `Package.swift`).
- Entitlements: `App.entitlements` — полный TrollStore-набор pasta
  (`platform-application`, `task_for_pid-allow`, persona-mgmt,
  accessibility/springboard hosting, mach-lookup-исключения) **плюс**
  `com.apple.developer.networking.networkextension = packet-tunnel-provider`;
  `VPN.entitlements` (расширение) — тот же набор. Подпись в CI — локальная
  ad-hoc (`Scripts/package.sh`), TrollStore переподписывает под себя.

## HUD/ESP: запуск по кнопке теста пинга

Механика запуска — оригинальная калькуляторная, перенесённая 1:1
(`Cheat/sources/HUDApp.mm`, `HUDHelper.mm`, `HUDMainApplication*`,
`TSEventFetcher*` из бэкапа PastaWare). Отдельный root-persona процесс:
хост делает один `posix_spawn` с аргументом `-hud` (с fallback на
наследование персоны и голый spawn), воркер форкается в демона,
пишет pid-файл, поднимает `HUDMainApplication` и регистрирует окно
в SpringBoard через accessibility hosting — поэтому оверлей виден
поверх Standoff 2, а не только внутри MoggVPN. Хост-приложение
`fork()` не делает; pid-файл — только у демона оверлея.

В главном приложении кнопка **«Пинг»** у сервера, «Пинг всех» и
«Самый быстрый» вызывают `Client.startHUDForTest()` →
`MoggHudStart()` → `SetHUDEnabled(YES)`. Состояние — pid-файл + живость
pid (`IsHUDEnabled`), диагностика спавна — в строке `MoggHudDebug()`.
Статус — «HUD запущен.» под кнопкой питания; при отключении VPN HUD
глушится (`SetHUDEnabled(NO)`). Unload в Settings меню ESP ведёт в тот
же `SetHUDEnabled(NO)` и завершает процесс оверлея.

## Что умеет VPN

- Подписки: HTTPS-ссылка, буфер обмена, plain-список, Base64
  (стандартный/URL-safe/без padding), отдельные ссылки, QR из фото (Vision)
  и QR камерой (AVFoundation), Clash YAML (`proxies:`) и Xray JSON
  (`outbounds` → share-ссылки). Несколько независимых подписок, ручное и
  автообновление при открытии (старше 15 мин, с отключённым VPN), сохранение
  прежних данных при ошибке, дедупликация, `Profile-Title`.
- Трафик/срок из `Subscription-Userinfo`: `remaining = total - (upload +
  download)`, байты, 1 ГБ = 1 000 000 000, 1 ГиБ = 1 073 741 824, выбор
  единиц, `total=0` — безлимит, `expire` в секундах/миллисекундах Unix,
  предупреждение об истечении, обратный отсчёт на главном экране.
- Пинг: реальное TCP-подключение (NWConnection), 3 с, ≤4 параллельно,
  ≤100 мс зелёный / 100–200 жёлтый / >200 оранжевый / нет ответа красный;
  выбор самого быстрого сервера одной кнопкой.
- Настройки: DNS (Cloudflare/Google/Quad9), маршрутизация (весь трафик /
  без локальной сети), тема; диагностика с `fetchLastDisconnectError`;
  автореконнект при смене сети; избранное, поиск, флаги стран, RU-локализация.
- iPad: при ширине ≥720pt — две колонки (управление слева, подписки справа),
  Split View и любая ориентация.
- Ошибки туннеля не смешиваются: домен/код `MoggVPN.Tunnel` мапятся в
  отдельные человеческие тексты; секреты (UUID, ключи, ссылки) в журнал
  не выводятся. `ClientProfile.prepare` вырезает `null`-поля и пустой
  `sendThrough`, имя после `#` в ядро не передаётся, проверка TLS не
  отключается.

## Ограничения

- В закреплённой сборке libXray outbound'ы — VLESS/VMess, REALITY,
  WebSocket, xHTTP/splitHTTP. Trojan/Shadowsocks/gRPC импортируются и
  видны в списке, но туннель для них может вернуть ошибку конфигурации
  ядра; для полной поддержки нужна пересборка libXray.
- Тема в настройках применяется при следующем запуске (хостинг через
  `MVAppDelegate`).
- Скорость соединения (байты) туннельный процесс наружу не отдаёт;
  в диагностике — статус, время подключения и последняя ошибка iOS.

## Сборка (GitHub Actions)

`.github/workflows/ios.yml` на `bitrise-runner-qwer`
(резерв `macos-26` по `[macos-26]` в сообщении коммита):
swift-тесты парсера/плана/пинга на loopback, валидация конфигураций
настоящим LibXray (`Tests/Validate.swift`), XcodeGen, Release-сборка
(arm64, iOS 16.3), проверка расширения/идентификаторов/entitlements/
маркеров HUD в бинаре, `MoggVPN.ipa` + **`MoggVPN.tipa`** для TrollStore,
SHA-256, ZIP исходников. При ошибке тестов публикация не происходит.

## Структура

```
App/         Launcher.swift, AppDelegate.swift, Bridge.h,
             HomeView.swift, Client.swift, Components.swift,
             Feed.swift, Plan.swift, Latency.swift, Parsers.swift,
             Flags.swift, QRReader.swift, QRScanner.swift,
             SettingsView.swift (настройки + диагностика)
Cheat/       drawing_view/, helpers/, unity_api/, sources/, headers/  (из pasta)
Tunnel/      PacketTunnelProvider.swift, ClientProfile.swift
Tests/       main.swift, Validate.swift, LatencyCheck.swift
Scripts/     package.sh, verify.py
project.yml, App.entitlements, VPN.entitlements
```
