import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Найденный код: текст и четыре угла по часовой стрелке
/// в пикселях изображения.
class DetectedCode {
  const DetectedCode(this.value, this.corners);

  final String value;
  final List<Offset> corners;
}

/// Поиск QR-кодов на картинке. Интерфейс отделён, чтобы в тестах
/// подставлять заглушку вместо ML Kit / Vision.
abstract interface class CodeDetector {
  Future<List<DetectedCode>> detect(String imagePath);
}

class MobileScannerDetector implements CodeDetector {
  MobileScannerDetector([MobileScannerController? controller])
    : _controller =
          controller ??
          MobileScannerController(
            autoStart: false,
            formats: const [BarcodeFormat.qrCode],
          );

  final MobileScannerController _controller;

  @override
  Future<List<DetectedCode>> detect(String imagePath) async {
    final capture = await _controller.analyzeImage(
      imagePath,
      formats: const [BarcodeFormat.qrCode],
    );
    return [
      for (final b in capture?.barcodes ?? const <Barcode>[])
        if (b.rawValue != null && b.corners.length == 4)
          DetectedCode(b.rawValue!, b.corners),
    ];
  }
}
