import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:path_provider/path_provider.dart';

/// Фото, приведённое к одному виду: повёрнуто по EXIF, уменьшено и
/// сохранено в PNG.
///
/// Нужно, чтобы распознавание и показ работали с одними и теми же пикселями.
/// На iOS mobile_scanner анализирует файл без учёта EXIF-поворота, и без
/// такой нормализации рамки встали бы не на свои места.
class NormalizedImage {
  NormalizedImage._(this.image, this.path);

  final ui.Image image;
  final String path;

  ui.Size get size => ui.Size(image.width.toDouble(), image.height.toDouble());

  static Future<NormalizedImage> fromFile(
    String sourcePath, {
    int maxSide = 2560,
  }) async {
    final bytes = await File(sourcePath).readAsBytes();
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    final codec = await ui.instantiateImageCodecWithSize(
      buffer,
      getTargetSize: (w, h) {
        final scale = math.min(1.0, maxSide / math.max(w, h));
        return ui.TargetImageSize(
          width: (w * scale).round(),
          height: (h * scale).round(),
        );
      },
    );
    final frame = await codec.getNextFrame();
    codec.dispose();
    final image = frame.image;

    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final dir = await getTemporaryDirectory();
    final out = File('${dir.path}/qr_gallery_normalized.png');
    await out.writeAsBytes(png!.buffer.asUint8List(), flush: true);
    return NormalizedImage._(image, out.path);
  }

  void dispose() => image.dispose();
}
