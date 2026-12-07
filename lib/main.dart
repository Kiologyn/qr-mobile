import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'l10n/l10n.dart';
import 'src/scan/scanner_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const QrApp());
}

class QrApp extends StatelessWidget {
  const QrApp({super.key, this.home = const ScannerScreen(), this.locale});

  final Widget home;

  /// Язык интерфейса; null — язык системы (или выбранный для приложения
  /// в системных настройках).
  final Locale? locale;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => context.l10n.appTitle,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      // Светлая или тёмная — по настройке системы.
      theme: _neutralTheme(Brightness.light),
      darkTheme: _neutralTheme(Brightness.dark),
      home: home,
    );
  }
}

/// Нейтральная тема без цветового оттенка: почти чёрный или почти белый фон,
/// серые поверхности, контрастные кнопки.
ThemeData _neutralTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final background = dark ? const Color(0xFF101010) : const Color(0xFFF5F5F5);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF808080),
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        surface: background,
        // Кружки с иконками в форме и истории: приглушённые, не «пятна».
        primaryContainer: dark
            ? const Color(0xFF2A2A2A)
            : const Color(0xFFE6E6E6),
        onPrimaryContainer: dark
            ? const Color(0xFFE2E2E2)
            : const Color(0xFF1B1B1B),
        onPrimary: dark ? const Color(0xFF101010) : const Color(0xFFFFFFFF),
        // Шторка формы (Low) и диалоги (High) чуть отделяются от фона.
        surfaceContainerLowest: dark
            ? const Color(0xFF0A0A0A)
            : const Color(0xFFFFFFFF),
        surfaceContainerLow: dark
            ? const Color(0xFF1A1A1A)
            : const Color(0xFFFFFFFF),
        surfaceContainer: dark
            ? const Color(0xFF1E1E1E)
            : const Color(0xFFFFFFFF),
        surfaceContainerHigh: dark
            ? const Color(0xFF232323)
            : const Color(0xFFFFFFFF),
        surfaceContainerHighest: dark
            ? const Color(0xFF2A2A2A)
            : const Color(0xFFEBEBEB),
      );
  return ThemeData(colorScheme: scheme, scaffoldBackgroundColor: background);
}
