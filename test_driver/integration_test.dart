import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

/// Запуск: flutter drive --driver=test_driver/integration_test.dart
///   --target=integration_test/app_test.dart
/// Скриншоты сохраняются в build/screenshots/.
Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final file = File('build/screenshots/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(bytes);
    return true;
  },
);
