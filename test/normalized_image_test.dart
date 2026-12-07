import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:qr_scanner/src/gallery/normalized_image.dart';

void main() {
  testWidgets('прозрачный фон становится белым', (tester) async {
    final dir = Directory.systemTemp.createTempSync('qr_normalized_');
    addTearDown(() => dir.deleteSync(recursive: true));

    // Чёрный квадрат на прозрачном фоне: так выглядят PNG многих генераторов.
    final src = img.Image(width: 40, height: 40, numChannels: 4);
    img.fill(src, color: img.ColorRgba8(0, 0, 0, 0));
    img.fillRect(
      src,
      x1: 10,
      y1: 10,
      x2: 29,
      y2: 29,
      color: img.ColorRgba8(0, 0, 0, 255),
    );
    final input = File('${dir.path}/transparent.png')
      ..writeAsBytesSync(img.encodePng(src));

    final normalized = await tester.runAsync(
      () => NormalizedImage.fromFile(input.path, outputDir: dir),
    );
    addTearDown(normalized!.dispose);

    final out = img.decodePng(File(normalized.path).readAsBytesSync())!;
    final corner = out.getPixel(0, 0);
    expect([corner.r, corner.g, corner.b, corner.a], [255, 255, 255, 255]);
    final center = out.getPixel(20, 20);
    expect([center.r, center.g, center.b, center.a], [0, 0, 0, 255]);
  });
}
