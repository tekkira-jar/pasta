# MoggVPN — VPN-клиент для iPhone и iPad (iOS 16.3+)

Универсальный клиент на Swift + SwiftUI с Packet Tunnel Network Extension
на Xray-core (SwiftyXrayKit, закреплённая ревизия
`3c5405521ae547de110f6ea65df00b1c05f6a0bc`, MTU 1360).

Проект собран на основе референса `tekkira-jar/trt` (та же связка
NetworkExtension + XrayBridge + ClientProfile) и расширен по ТЗ:
диагностика, настройки DNS/маршрутизации/темы, избранное, поиск, флаги стран,
выбор самого быстрого сервера, QR камерой, импорт Clash YAML и Xray JSON.

## Что внутри

- **App/** — SwiftUI-интерфейс: главный экран с кнопкой питания, карточки
  подписок с трафиком/сроком (`Subscription-Userinfo`: upload/download/total/
  expire, 1 ГБ = 1 000 000 000 байт, 1 ГиБ = 1 073 741 824 байта, total=0 —
  безлимит), список серверов с флагами, протоколом и пингом, поиск,
  избранное, сворачивание подписок, переименование, настройки
  (DNS, маршрутизация без локальной сети, тема), экран диагностики.
  Пинг — реальное TCP-подключение через Network.framework (NWConnection),
  тайм-аут 3 с, до 4 параллельно, цвета: ≤100 мс зелёный, 100–200 жёлтый,
  >200 оранжевый, нет ответа — красный.
- **Tunnel/** — `NEPacketTunnelProvider` + `XrayBridge` из SwiftyXrayKit.
  `ClientProfile.prepare` вырезает `null`-поля (сохраняя `false`/`0`) и пустой
  `sendThrough`, имя после `#` в ядро не передаётся. Коды ошибок туннеля
  мапятся в человеческие тексты по `fetchLastDisconnectError`, секреты
  в журнал не выводятся.
- **Импорт подписок**: HTTPS-ссылка, буфер обмена, plain-список, Base64
  (стандартный/URL-safe/без padding), отдельные ссылки, QR из фото (Vision)
  и QR камерой (AVFoundation), Clash YAML (`proxies:`) и Xray JSON
  (`outbounds` → share-ссылки). Несколько независимых подписок, ручное и
  автообновление при открытии (старше 15 мин, с отключённым VPN), сохранение
  прежних данных при ошибке, дедупликация, заголовки `Profile-Title` и
  `Subscription-Userinfo`.
- **ESP (наследство PastaWare)** — см. ниже.

## ESP: запуск по кнопке «Пинг»

Логика ESP из бэкапа `backup_pasta_2026-12-26` сохранена в `App/ESP/`
(`drawing_view/esp.mm`, `tt.mm`, `cfg.mm`, `hfs.mm`, ассеты оружия,
`helpers/pid.mm`, `unity_api/unity.mm`) без изменений по существу.

Вместо калькулятора-лоадера и отдельного HUD-процесса запуск сделан
**по кнопке теста пинга**: `PingButton` и кнопки «Пинг всех»/«Самый быстрый»
вызывают `ESPLauncher.launchOnPingTest()`, который поднимает `ESP_View`
в passthrough-окне внутри приложения (тапы проходят мимо, кроме меню ESP).
Кнопка Unload в меню ESP глушит оверлей через адаптированный `HUDHelper`
(`App/ESP/sources/HUDHelper.mm` — те же `IsHUDEnabled/SetHUDEnabled`, но без
persona-spawn отдельного процесса: в песочном VPN-приложении он недоступен).

**Честное ограничение:** чтение памяти игры (`Standoff2`, `UnityFramework`)
из песочницы приложения система не разрешит — для этого нужны
TrollStore/entitlements исходного Calculator-билда и регистрация окна
в SpringBoard. В обычной сборке ESP-оверлей и меню запускаются, но цель
не подхватится. Проверка маркеров в бинаре — в `Scripts/verify.py`.

## Протоколы и ядро

SwiftyXrayKit на закреплённой ревизии использует обрезанный Xray-core:
VLESS/VMess outbound, REALITY, WebSocket, xHTTP/splitHTTP. Trojan,
Shadowsocks и gRPC импортируются и показываются в списке, но в этой сборке
ядра outbound'ов для них может не быть — туннель вернёт отдельную ошибку
конфигурации ядра (код 2/5/14 в `MoggVPN.Tunnel`). Для полноценной поддержки
нужна пересборка libXray с полным набором outbound'ов.

## Сборка (GitHub Actions)

Workflow `.github/workflows/ios.yml`:

- runner: `bitrise-runner-qwer`, резерв — `macos-26` (если в сообщении
  коммита есть `[macos-26]`);
- `actions/checkout@v6`, установка XcodeGen, генерация проекта из `project.yml`;
- тесты: импорт/Base64/дубли/Clash/JSON/флаги/трафик/срок (чистый Swift),
  TCP-пинг на loopback, валидация синтетических конфигураций настоящим
  LibXray (`Tests/Validate.swift`: convert → prepare → `LibXrayTestXray`,
  запуск/остановка ядра на сокетной паре, как `XrayBridge`);
- Release-сборка `xcodebuild` (arm64, iOS 16.3, проверка Packet Tunnel
  Extension, bundle id, entitlements, маркеров ESP в бинаре);
- IPA собирается с локальной ad-hoc подписью (`Scripts/package.sh`) —
  для установки на обычное устройство нужны настоящие сертификаты
  Apple и профили с правом Network Extensions на оба bundle id
  (`com.moggvpn.client`, `com.moggvpn.client.Tunnel`).

IPA при ошибке тестов не публикуется: шаги идут последовательно,
`upload-artifact` стоит после валидации и сборки.

## Структура

```
App/        App.swift, HomeView.swift, Client.swift, Components.swift,
            Feed.swift, Plan.swift, Latency.swift, Parsers.swift,
            Flags.swift, QRReader.swift, QRScanner.swift,
            SettingsView.swift (настройки + диагностика)
App/ESP/    drawing_view/, helpers/, unity_api/, sources/, headers/
Tunnel/     PacketTunnelProvider.swift, ClientProfile.swift
Tests/      main.swift, Validate.swift, LatencyCheck.swift
Scripts/    package.sh, verify.py
project.yml, VPN.entitlements, .github/workflows/ios.yml
```

## Push в GitHub

```bash
cd MoggVPN
git init -b main
git add -A && git commit -m "MoggVPN 0.4.0"
git remote add origin https://github.com/<user>/<repo>.git
git push -u origin main
# Actions → MoggVPN iOS → Run workflow (или push в main)
```

Скачать: `MoggVPN.ipa` напрямую из артефактов запуска (attach: false),
рядом — `MoggVPN.ipa.sha256` и `MoggVPN-source.zip`.
