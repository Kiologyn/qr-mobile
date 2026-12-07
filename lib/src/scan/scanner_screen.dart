import 'dart:async';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../l10n/l10n.dart';
import '../gallery/gallery_screen.dart';
import '../history/history_screen.dart';
import '../history/history_store.dart';
import '../payload/qr_payload.dart';
import '../result/result_sheet.dart';
import 'frame_painter.dart';
import 'geometry.dart';
import 'lock_on.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key, this.history});

  /// История; если не передана, экран создаёт свою с файлом по умолчанию.
  final HistoryStore? history;

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionTimeoutMs: 100,
  );
  final _tracker = LockOnTracker();
  late final HistoryStore _history = widget.history ?? HistoryStore();
  Timer? _lostTimer;

  Size _viewSize = Size.zero;
  List<Offset>? _target;
  bool _locked = false;

  /// Камера нужна, только когда сверху нет формы и экрана с фото.
  bool _busy = false;

  /// Сигналы от Android: плитка в шторке нажата при уже открытом приложении.
  static const _platform = MethodChannel('qr_scanner/intents');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _platform.setMethodCallHandler((call) async {
      if (call.method == 'openScanner' && mounted) {
        // Закрыть форму, фото или историю: камера включится сама.
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    });
    _lostTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!_busy && _tracker.checkLost(DateTime.now()) && mounted) {
        setState(() => _target = null);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _platform.setMethodCallHandler(null);
    _lostTimer?.cancel();
    unawaited(_controller.dispose());
    if (widget.history == null) _history.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Своя обработка вместо встроенной в MobileScanner: та включает камеру
    // при любом возврате в приложение, даже под открытой формой.
    if (!_controller.value.hasCameraPermission) return;
    switch (state) {
      case AppLifecycleState.inactive:
        if (!_busy) unawaited(_controller.stop());
      case AppLifecycleState.resumed:
        if (!_busy) unawaited(_controller.start());
      case _:
        break;
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy || _viewSize.isEmpty || capture.size.isEmpty) return;
    // Кадр анализа и превью могут иметь разное разрешение: углы переводятся
    // в доли кадра анализа, а затем вписываются по размеру превью.
    final preview = _controller.value.size;
    final frame = preview.isEmpty ? capture.size : preview;
    final sx = frame.width / capture.size.width;
    final sy = frame.height / capture.size.height;
    final codes = [
      for (final b in capture.barcodes)
        if (b.rawValue != null && b.corners.length == 4)
          (
            b.rawValue!,
            mapPoints(
              [for (final p in b.corners) Offset(p.dx * sx, p.dy * sy)],
              frame,
              _viewSize,
              BoxFit.cover,
            ),
          ),
    ].where((c) => c.$2.length == 4).toList();
    if (codes.isEmpty) return;

    final i = nearestTo([
      for (final c in codes) c.$2,
    ], _viewSize.center(Offset.zero));
    final (value, quad) = codes[i];
    final locked = _tracker.onDetected(value, DateTime.now());
    setState(() => _target = quad);
    if (locked) unawaited(_openResult(value));
  }

  Future<void> _openResult(String value) async {
    _busy = true;
    setState(() => _locked = true);
    unawaited(HapticFeedback.mediumImpact());
    // Пауза оставляет на экране последний кадр с захваченным кодом.
    await _controller.pause();
    if (!mounted) return;
    unawaited(_history.add(value));
    await showResultSheet(context, QrPayload.parse(value));
    if (!mounted) return;
    _resume();
  }

  void _resume() {
    _tracker.reset();
    setState(() {
      _target = null;
      _locked = false;
    });
    _busy = false;
    unawaited(_controller.start());
  }

  /// Выключает камеру на время [action] (другой экран поверх сканера).
  Future<void> _withCameraOff(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    await _controller.stop();
    try {
      await action();
    } finally {
      if (mounted) _resume();
    }
  }

  Future<void> _pickImage() => _withCameraOff(() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      requestFullMetadata: false,
    );
    if (file == null || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GalleryScreen(
          imagePath: file.path,
          onResult: (value) => unawaited(_history.add(value)),
        ),
      ),
    );
  });

  Future<void> _openHistory() => _withCameraOff(
    () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => HistoryScreen(store: _history)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(
          builder: (context, constraints) {
            _viewSize = constraints.biggest;
            return Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _controller,
                  fit: BoxFit.cover,
                  useAppLifecycleState: false,
                  onDetect: _onDetect,
                  placeholderBuilder: (_) =>
                      const ColoredBox(color: Colors.black),
                  errorBuilder: (context, error) => _CameraError(
                    error: error,
                    onRetry: () => unawaited(_controller.start()),
                  ),
                ),
                IgnorePointer(
                  child: AnimatedScanFrame(target: _target, locked: _locked),
                ),
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomLeft,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _RoundButton(
                        key: const Key('history-button'),
                        icon: Icons.history,
                        tooltip: context.l10n.history,
                        onPressed: _openHistory,
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _RoundButton(
                        key: const Key('gallery-button'),
                        icon: Icons.photo_library_outlined,
                        tooltip: context.l10n.openPhoto,
                        onPressed: _pickImage,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(side: BorderSide(color: Colors.white24)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 60,
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
      ),
    );
  }
}

class _CameraError extends StatelessWidget {
  const _CameraError({required this.error, required this.onRetry});

  final MobileScannerException error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final denied = error.errorCode == MobileScannerErrorCode.permissionDenied;
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                color: Colors.white70,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                denied
                    ? context.l10n.cameraNoPermission
                    : context.l10n.cameraUnavailable,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onRetry,
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                child: Text(context.l10n.retry),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
