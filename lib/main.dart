import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'src/scan/scanner_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const QrApp());
}

class QrApp extends StatelessWidget {
  const QrApp({super.key, this.home = const ScannerScreen()});

  final Widget home;

  static const _seed = Color(0xFF2E7D5B);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QR-сканер',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: _seed),
      darkTheme: ThemeData(colorSchemeSeed: _seed, brightness: Brightness.dark),
      home: home,
    );
  }
}
