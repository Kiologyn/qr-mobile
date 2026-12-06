# QR-сканер

Flutter-приложение для Android и iOS: камера с рамкой, которая наезжает на
QR-код, форма с действиями по типу содержимого, поиск кодов на фото из
галереи и история сканирований.

## Как устроено

| Путь | Что там |
|---|---|
| `lib/src/payload/qr_payload.dart` | Разбор содержимого: ссылка, Wi-Fi, контакт (vCard/MECARD), телефон, SMS, почта, гео, событие, текст |
| `lib/src/payload/app_link.dart` | Ссылки на приложения (`tg://`, `viber://`, `bitcoin:` …) и безопасный разбор Android `intent://` |
| `lib/src/history/` | История: JSON-файл в папке приложения, экран со списком |
| `lib/src/scan/` | Экран камеры, захват кода (`lock_on.dart`), рамка и затемнение (`frame_painter.dart`), пересчёт координат (`geometry.dart`) |
| `lib/src/gallery/` | Фото из галереи: нормализация (EXIF-поворот, уменьшение), выбор одного из нескольких кодов |
| `lib/src/result/` | Форма результата и действия |
| `lib/l10n/app_*.arb` | Строки интерфейса: en (основной), ru, es, zh, ja |
| `android/.../MainActivity.kt` | Системные экраны Android: добавить Wi-Fi, контакт, событие |
| `android/.../ScanTileService.kt` | Плитка «Сканер QR» в шторке быстрых настроек |
| `tool/make_icons.dart` | Иконка приложения и плитки: вектор для Android, PNG для iOS и старых Android |

Распознавание выполняет mobile_scanner: ML Kit на Android, Vision на iOS.

Ссылки на приложения открываются системой. Если приложения нет, форма
предлагает установить его (Google Play / App Store) или открыть веб-версию
(`t.me`, `wa.me`, `open.spotify.com` …). Из `intent://` берутся только схема,
пакет и веб-адрес, сам intent не запускается; схемы `javascript:`, `file:`,
`content:` и т.п. показываются как текст.

## Языки

Язык и тема (светлая/тёмная) берутся из настроек системы. На Android 13+ и
iOS язык можно выбрать отдельно для приложения в системных настройках.
Новая строка добавляется во все `lib/l10n/app_*.arb` сразу (это проверяет
`test/l10n_test.dart`); код по ним генерирует `flutter gen-l10n`.

## Команды

```sh
flutter test                 # unit- и widget-тесты, без устройства
flutter analyze
flutter run                  # на подключённом Android-телефоне
flutter build apk --release --split-per-abi
dart run tool/make_icons.dart   # пересоздать иконки (--preview: крупные PNG в build/icons/)

# интеграционные тесты со скриншотами в build/screenshots/
flutter drive --driver=test_driver/integration_test.dart --target=integration_test/app_test.dart
```

## CI (GitHub Actions)

| Workflow | Когда запускается | Что делает |
|---|---|---|
| `CI` | каждый пуш и PR | format, analyze, тесты, сборка APK (артефакт `apk`) |
| `Android integration` | пуш в `main`, вручную | эмулятор, настоящий ML Kit, скриншоты (артефакт) |
| `iOS` | вручную, теги `v*` | симулятор iPhone, тесты, скриншоты, release-сборка без подписи |

Ограничения iOS-симулятора: в нём нет камеры, а распознавание на фото
(Vision) там не работает. Поэтому в iOS-тестах распознавание подменяется
заранее известными координатами, а остальное (загрузка фото, UI, форма)
проверяется по-настоящему. Камеру на iPhone можно проверить только на живом
устройстве через TestFlight, а для этого нужен Apple Developer Program.
