import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../payload/qr_payload.dart';
import '../result/result_sheet.dart';
import '../scan/code_detector.dart';
import '../scan/frame_painter.dart';
import '../scan/geometry.dart';
import 'normalized_image.dart';

/// Подготовленная картинка: пиксели для показа и путь к файлу для анализа.
typedef ImageLoader = Future<({ui.Image image, String path})> Function(
  String sourcePath,
);

Future<({ui.Image image, String path})> _defaultLoader(String p) async {
  final n = await NormalizedImage.fromFile(p);
  return (image: n.image, path: n.path);
}

class GalleryScreen extends StatefulWidget {
  const GalleryScreen({
    super.key,
    required this.imagePath,
    this.detector,
    this.loader = _defaultLoader,
    this.onResult,
  });

  final String imagePath;
  final CodeDetector? detector;
  final ImageLoader loader;

  /// Вызывается с содержимым кода, когда открывается форма (для истории).
  final void Function(String value)? onResult;

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  ui.Image? _image;
  List<DetectedCode>? _codes;
  Object? _error;
  int? _selected;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _image?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final loaded = await widget.loader(widget.imagePath);
      if (!mounted) {
        loaded.image.dispose();
        return;
      }
      setState(() => _image = loaded.image);
      final detector = widget.detector ?? MobileScannerDetector();
      final codes = await detector.detect(loaded.path);
      if (!mounted) return;
      setState(() => _codes = codes);
      if (codes.length == 1) {
        unawaited(HapticFeedback.mediumImpact());
        unawaited(_open(0));
      } else if (codes.length > 1) {
        unawaited(HapticFeedback.selectionClick());
      }
    } on Exception catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  Future<void> _open(int index) async {
    setState(() => _selected = index);
    final value = _codes![index].value;
    widget.onResult?.call(value);
    await showResultSheet(context, QrPayload.parse(value));
  }

  void _onTap(Offset pos, Size viewSize) {
    final codes = _codes;
    final image = _image;
    if (codes == null || image == null || codes.isEmpty) return;
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    final quads = [
      for (final c in codes)
        expandQuad(
          mapPoints(c.corners, imageSize, viewSize, BoxFit.contain),
          16,
        ),
    ];
    final hits = [
      for (var i = 0; i < quads.length; i++)
        if (containsPoint(quads[i], pos)) i,
    ];
    if (hits.isEmpty) return;
    // Если рамки пересекаются, берём ту, чей центр ближе к пальцу.
    final best = hits.length == 1
        ? hits.first
        : hits[nearestTo([for (final i in hits) quads[i]], pos)];
    unawaited(HapticFeedback.selectionClick());
    unawaited(_open(best));
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    final codes = _codes;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          foregroundColor: Colors.white,
          elevation: 0,
        ),
        body: Stack(
          fit: StackFit.expand,
          children: [
            if (image != null)
              LayoutBuilder(
                builder: (context, constraints) {
                  final viewSize = constraints.biggest;
                  final imageSize = Size(
                    image.width.toDouble(),
                    image.height.toDouble(),
                  );
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _onTap(d.localPosition, viewSize),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RawImage(image: image, fit: BoxFit.contain),
                        if (codes != null && codes.isNotEmpty)
                          CustomPaint(
                            key: const Key('code-frames'),
                            painter: CodeFramesPainter(
                              frames: [
                                for (final (i, c) in codes.indexed)
                                  FrameSpec(
                                    mapPoints(
                                      c.corners,
                                      imageSize,
                                      viewSize,
                                      BoxFit.contain,
                                    ),
                                    color: i == _selected
                                        ? const Color(0xFF4CD964)
                                        : Colors.white,
                                    emphasized: i == _selected,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            if (_error != null)
              const _Message(
                icon: Icons.broken_image_outlined,
                text: 'Не удалось открыть изображение',
              )
            else if (image == null || codes == null)
              const Center(child: CircularProgressIndicator())
            else if (codes.isEmpty)
              const _Message(
                icon: Icons.qr_code_2,
                text: 'QR-код на изображении не найден',
              )
            else if (codes.length > 1)
              SafeArea(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: _Pill(
                      'Найдено кодов: ${codes.length}. Нажмите на нужный',
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black87,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black87,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white70, size: 40),
              const SizedBox(height: 12),
              Text(text, style: const TextStyle(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}
