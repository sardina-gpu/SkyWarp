# SkyWarp

Открытый iOS-клиент **Cloudflare WARP (1.1.1.1)** на нативном SwiftUI в дизайне **Material 3 Expressive**.
SkyWarp регистрирует устройство в потребительском WARP API (том же, что использует официальное приложение 1.1.1.1), поднимает туннель **WireGuard** через `NEPacketTunnelProvider` и даёт управлять им одним выразительным касанием.

> **Неофициальный проект.** SkyWarp не связан с Cloudflare, Inc. и проектом WireGuard, не одобрен и не спонсируется ими. «Cloudflare», «WARP», «WARP+» и «1.1.1.1» — товарные знаки Cloudflare, Inc.

[English summary ↓](#english-summary)

---

## Возможности

- **Подключение в одно касание** — анимированная «сфера» (warp bloom), которая меняет форму и цвет по состояниям: отключено, регистрация, подключение, подключено, отключение. Учитывает Reduce Motion.
- **Настоящий WireGuard** — `WireGuardKit` + `wireguard-go` (`libwg-go.a`) внутри расширения `NEPacketTunnelProvider`.
- **Без аккаунтов и форм** — при первом подключении автоматически создаётся регистрация WARP и пара ключей Curve25519 (CryptoKit, ключи не покидают устройство).
- **Аккаунт** — имя устройства (PATCH), лицензия WARP+ / Unlimited (PUT), обновление данных аккаунта, сброс устройства (DELETE) с удалением VPN-конфигурации.
- **Настройки** — светлая / тёмная / системная тема, выбор точки входа (авто или фиксированные anycast-адреса Cloudflare), маршрутизация IPv6.
- **Диагностика** — проверка внешнего IP через `https://1.1.1.1/cdn-cgi/trace`, счётчики туннеля (получено/отправлено, время работы, последнее рукопожатие) и общий журнал приложения и расширения.
- **Экспорт `wg-quick`** — файл `SkyWarp.conf` для официального WireGuard (через меню «Поделиться») или копирование текста, с предупреждением о приватном ключе.
- **Lite-сборка для SideStore** — IPA без VPN-расширения: подписывается бесплатным Apple ID, а туннель запускается в официальном приложении WireGuard из App Store.
- **Material 3 Expressive** — собственная дизайн-система без сторонних UI-библиотек: динамическая палитра (light/dark), типографика, формы, кнопки, поля, переключатели, segmented control, snackbar, диалоги, bottom bar / navigation rail для iPad.
- **Локализация** — русский и английский (`en.lproj`, `ru.lproj`).
- **Приватность** — без аналитики, рекламы и сторонних SDK. Токен WARP и приватный ключ WireGuard хранятся в iOS Keychain.

## Требования

- iOS / iPadOS **17.0+**.
- Сборка: macOS с Xcode 15+, [XcodeGen](https://github.com/yonaskolb/XcodeGen), Go **1.27.x**, Xcode Command Line Tools.
- Для работы встроенного VPN на устройстве: **платный аккаунт Apple Developer** (10 $/мес или через Apple Developer Program). Бесплатный Apple ID (free provisioning) **не поддерживает** capability Network Extensions, поэтому полная сборка не запустит свой туннель без платной подписи.
- Для бесплатной подписи (SideStore / AltStore / бесплатный Apple ID): **lite-сборка** + официальный **WireGuard** из App Store. Встроенный туннель в этом режиме не используется — SkyWarp готовит `SkyWarp.conf`, а VPN поднимает приложение WireGuard.

## Сборка

```bash
# 1. Собрать Go-бэкенд WireGuard для iOS arm64 → Vendor/WireGuardGo/libwg-go.a
bash scripts/build-wireguard-go.sh

# 2. Сгенерировать Xcode-проект
xcodegen generate

# 3. Открыть в Xcode
open SkyWarp.xcodeproj
```

В Xcode выберите свою команду (Signing & Capabilities → Team) для обоих таргетов — `SkyWarp` и `SkyWarpTunnel` — и при необходимости замените bundle ID `com.skywarp.app` / `com.skywarp.app.tunnel` (а также `TunnelConstants.providerBundleIdentifier` в `Sources/Shared/TunnelProtocol.swift`). Capability **Network Extensions (Packet Tunnel Provider)** уже прописана в `Sources/App/SkyWarp.entitlements` и `Sources/Tunnel/SkyWarpTunnel.entitlements`.

Для сборки без встроенного туннеля используйте схему `SkyWarpLite` (тот же bundle ID `com.skywarp.app`, но без `SkyWarpTunnel.appex` и без entitlements): она компилируется с флагом `SKYWARP_LITE` и может быть подписана бесплатным Apple ID. Для бесплатной установки выберите в Xcode бесплатную команду для таргета `SkyWarpLite`.

### CI и неподписанная IPA

Workflow [`.github/workflows/build.yml`](.github/workflows/build.yml) на `macos-latest`:

1. собирает `libwg-go.a` из закреплённого коммита `WireGuard/wireguard-apple`;
2. генерирует проект через XcodeGen;
3. собирает схему `SkyWarp` в Release с `CODE_SIGNING_ALLOWED=NO` и упаковывает `Payload/SkyWarp.app` (вместе с `PlugIns/SkyWarpTunnel.appex`) в **`SkyWarp-unsigned.ipa`** (артефакт `SkyWarp-unsigned-ipa`);
4. собирает схему `SkyWarpLite` (без расширения) и упаковывает **`SkyWarpLite-unsigned.ipa`** (артефакт `SkyWarp-lite-unsigned-ipa`);
5. при пуше тега вида `v*` прикрепляет оба IPA к GitHub Release.

Неподписанные IPA **нельзя установить как есть** — их нужно переподписать:

- **`SkyWarp-unsigned.ipa` (полная, со встроенным туннелем).** Нужен платный сертификат Apple Developer и provisioning-профили с включённым **Network Extensions → Packet Tunnel Provider** для обоих App ID (`com.skywarp.app` и `com.skywarp.app.tunnel`). Подойдут Xcode либо Sideloadly/ручная переподпись с готовыми профилями; при переподписи убедитесь, что переподписаны оба бинарника и entitlements расширения сохранены. SideStore/AltStore с бесплатным Apple ID этот entitlement не выдаёт, а их автоматическая переподпись не настраивает Network Extensions даже на платном аккаунте.
- **`SkyWarpLite-unsigned.ipa` (lite, без расширения).** Можно подписать бесплатным Apple ID, в том числе через SideStore. В приложении нет встроенного VPN: на экране «Подключение» сфера и кнопка открывают лист с `SkyWarp.conf`, а кнопка «Открыть в WireGuard» передаёт файл в системное меню «Поделиться». Выберите там **WireGuard** (официальное приложение из App Store), разрешите добавление VPN-конфигурации и включите туннель в WireGuard. Ограничения бесплатной подписи: приложения нужно обновлять раз в 7 дней (лимит SideStore — 3 активных приложения), а LocalDevVPN от SideStore и WireGuard используют один VPN-слот, поэтому во время обновления подписи туннель WireGuard нужно выключить. После смены endpoint, IPv6 или сброса регистрации конфигурацию нужно заново передать в WireGuard.

## Архитектура

```
Sources/
  App/                    приложение (SwiftUI, iOS 17+)
    AppModel.swift        состояние, сценарии подключения, аккаунт, диагностика
    RootView.swift        онбординг / основной каркас, snackbar, диалоги
    DesignSystem/         палитра M3, типографика, анимации, формы, компоненты
    Features/             Connect, Onboarding, Account, Settings (+ листы)
    Services/             WarpAPI, TunnelManager, ProfileRepository, KeychainStore, ...
  Shared/                 код общий для приложения и расширения
    TunnelProtocol.swift          константы, команды сообщений, TunnelStats, логи
    TunnelConfigurationPayload.swift  payload туннеля + генерация wg-quick
    WarpModels.swift              модели WARP API и локальный профиль
    WarpEndpointCatalog.swift     список точек входа
  Tunnel/                 расширение NEPacketTunnelProvider
    PacketTunnelProvider.swift    WireGuardAdapter, статистика UAPI, кольцевой журнал
  Resources/              Assets.xcassets, en.lproj, ru.lproj
Vendor/
  WireGuardKit/, WireGuardKitC/   исходники WireGuardKit (MIT, wireguard-apple @ 2fec12a)
  WireGuardGo/wireguard.h         заголовок; libwg-go.a собирается скриптом (в .gitignore)
```

### Как приложение общается с расширением

- **Запуск туннеля:** `TunnelManager` сохраняет `NETunnelProviderProtocol` с `providerConfiguration["tunnelConfiguration"]` = JSON `TunnelConfigurationPayload` (приватный ключ, адреса, DNS, публичный ключ пира, endpoint, allowed IPs, MTU, keepalive) и вызывает `startVPNTunnel()`. App Groups не используются.
- **Телеметрия и журнал:** `NETunnelProviderSession.sendProviderMessage(_:)` с однобайтовыми командами `stats` (1), `logs` (2), `clearLogs` (3). Расширение отвечает JSON (`TunnelStats` / `[TunnelLogEntry]`), статистика разбирается из UAPI-вывода `wgGetConfig`.
- **Статус:** `NotificationCenter` (`.NEVPNStatusDidChange`) + `NEVPNStatus`.

### WARP API

Используется `https://api.cloudflareclient.com/v0a5641` с заголовками официального Android-клиента (`User-Agent: 1.1.1.1/6.38.9-5641 (Android 16.0.0)`, `CF-Client-Version: a-6.38.9-5641`):

| Метод | Путь | Назначение |
| --- | --- | --- |
| `POST` | `/reg` | регистрация устройства с публичным ключом WireGuard |
| `PATCH` | `/reg/{id}` | `warp_enabled` и имя устройства |
| `GET` | `/reg/{id}/account` | тариф, лицензия, расход квоты WARP+ |
| `PUT` | `/reg/{id}/account` | применение лицензии WARP+ |
| `DELETE` | `/reg/{id}` | удаление устройства |

API неофициальный и может измениться в любой момент. Премиум-статус определяется по `account_type != "free"` (поле `warp_plus` у свежих бесплатных регистраций бывает `true`).

### Параметры туннеля

- DNS: `1.1.1.1`, `1.0.0.1` (+ `2606:4700:4700::1111`, `2606:4700:4700::1001` при включённом IPv6);
- AllowedIPs: `0.0.0.0/0`, `::/0` (IPv6 можно отключить в настройках);
- MTU `1280`, `PersistentKeepalive = 25`;
- адреса из API приходят без префикса — добавляются `/32` и `/128`;
- точка входа по умолчанию — `engage.cloudflareclient.com:2408` из ответа API; можно выбрать фиксированный anycast-адрес.

## Приватность

- Токен доступа WARP и приватный ключ WireGuard хранятся одним элементом в Keychain (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`).
- Остальной профиль (id регистрации, публичный ключ, адреса, endpoint) — в `UserDefaults`.
- Сетевые запросы: только `api.cloudflareclient.com` (регистрация/аккаунт) и `1.1.1.1/cdn-cgi/trace` (диагностика по запросу). Трафик туннеля идёт через WireGuard на узел Cloudflare.
- Экспортированная конфигурация `wg-quick` содержит приватный ключ — обращайтесь с ней как с паролем.

## Ограничения

- WARP — не инструмент анонимности: сайты видят исходящий IP Cloudflare, а Cloudflare — метаданные трафика. Приложение честно говорит об этом в онбординге.
- Работа встроенного VPN на реальном устройстве требует платной подписи и не проверяется в CI: workflow собирает и линкует приложение, но не запускает туннель. Lite-сборка проверяется в CI только на сборку и отсутствие расширения; импорт `SkyWarp.conf` в WireGuard на устройстве не автоматизирован.
- Приложение не использует App Groups и сторонние библиотеки, кроме WireGuardKit / wireguard-go.

## Лицензия

Код SkyWarp распространяется по лицензии [MIT](LICENSE).

Сторонние компоненты:

- [WireGuard for Apple](https://github.com/WireGuard/wireguard-apple) (`WireGuardKit`, `wireguard-go`) — MIT, см. `Vendor/WireGuardGo/COPYING` и заголовки файлов в `Vendor/`.

---

## English summary

SkyWarp is an open-source, unofficial Cloudflare WARP client for iOS 17+ built with SwiftUI in a custom Material 3 Expressive design system. It registers a WARP device through the consumer WARP API, generates Curve25519 keys on-device, and runs WireGuard in a `NEPacketTunnelProvider` extension backed by `WireGuardKit` and `wireguard-go`.

- **Build:** `bash scripts/build-wireguard-go.sh && xcodegen generate && open SkyWarp.xcodeproj` (macOS, Xcode 15+, Go 1.27.x).
- **CI:** GitHub Actions produces two **unsigned** IPAs: `SkyWarp-unsigned.ipa` (bundles the `SkyWarpTunnel` `NEPacketTunnelProvider` extension) and `SkyWarpLite-unsigned.ipa` (no tunnel extension, falls back to the official WireGuard app). Tag pushes `v*` attach both to a release.
- **Signing:** the full IPA needs a **paid Apple Developer account** — Network Extensions (Packet Tunnel Provider) must be enabled for both `com.skywarp.app` and `com.skywarp.app.tunnel`, and both binaries re-signed with matching profiles. The lite IPA works with a **free Apple ID / SideStore**: the app exports `SkyWarp.conf` through the share sheet, and the official WireGuard app (App Store) runs the tunnel. Free sideloading limits still apply (7-day refresh, 3 active apps, LocalDevVPN and WireGuard share the single VPN slot).
- **Privacy:** token and private key live in the iOS Keychain; no analytics, ads or third-party SDKs.
- **License:** MIT. Not affiliated with or endorsed by Cloudflare, Inc. or the WireGuard project.
