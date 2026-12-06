# QR-сканер

Flutter-приложение для Android и iOS: камера с рамкой, которая наезжает на
QR-код, форма с действиями по типу содержимого и поиск кодов на фото из
галереи.

## Как устроено

| Путь | Что там |
|---|---|
| `lib/src/payload/qr_payload.dart` | Разбор содержимого: ссылка, Wi-Fi, контакт (vCard/MECARD), телефон, SMS, почта, гео, событие, текст |
| `lib/src/scan/` | Экран камеры, захват кода (`lock_on.dart`), рамка и затемнение (`frame_painter.dart`), пересчёт координат (`geometry.dart`) |
| `lib/src/gallery/` | Фото из галереи: нормализация (EXIF-поворот, уменьшение), выбор одного из нескольких кодов |
| `lib/src/result/` | Форма результата и действия |
| `android/.../MainActivity.kt` | Системные экраны Android: добавить Wi-Fi, контакт, событие |

Распознавание выполняет mobile_scanner: ML Kit на Android, Vision на iOS.

## Команды

```sh
flutter test                 # unit- и widget-тесты, без устройства
flutter analyze
flutter run                  # на подключённом Android-телефоне
flutter build apk --release --split-per-abi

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
