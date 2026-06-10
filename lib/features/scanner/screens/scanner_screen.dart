import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../data/product_lookup_repository.dart';
import '../../pantry/screens/add_item_sheet.dart';
import '../../pantry/models/pantry_item.dart';
import '../../auth/providers/auth_provider.dart';

enum _ScanState { scanning, loading, found, notFound }

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  final _controller = MobileScannerController();
  final _repo = ProductLookupRepository();

  _ScanState _state = _ScanState.scanning;
  bool _torchOn = false;
  String? _lastBarcode;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    final barcode = capture.barcodes.firstOrNull?.rawValue;
    if (barcode == null || barcode == _lastBarcode) return;
    if (_state != _ScanState.scanning) return;

    _lastBarcode = barcode;
    setState(() => _state = _ScanState.loading);
    await _controller.stop();

    final info = await _repo.lookup(barcode);

    if (!mounted) return;

    if (info != null) {
      setState(() => _state = _ScanState.found);
      await _openSheet(info);
    } else {
      setState(() => _state = _ScanState.notFound);
      await _openSheet(null);
    }
  }

  Future<void> _openSheet(ProductInfo? info) async {
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    PantryItem? prefilled;
    if (info != null) {
      prefilled = PantryItem(
        id: '',
        userId: user.uid,
        name: info.name,
        quantity: 1,
        unit: 'број',
        category: info.category,
        createdAt: DateTime.now(),
      );
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AddItemSheet(item: prefilled, isScanMode: true),
    );

    if (mounted) {
      setState(() {
        _state = _ScanState.scanning;
        _lastBarcode = null;
      });
      await _controller.start();
    }
  }

  void _toggleTorch() {
    _controller.toggleTorch();
    setState(() => _torchOn = !_torchOn);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          _ScanOverlay(),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => context.pop(),
                  ),
                  const Text(
                    'Скенирај производ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      _torchOn ? Icons.flash_on : Icons.flash_off,
                      color: _torchOn ? Colors.yellow : Colors.white,
                    ),
                    onPressed: _toggleTorch,
                  ),
                ],
              ),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 48),
                child: _StatusBadge(state: _state),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScanOverlay extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _OverlayPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const windowSize = 260.0;
    final cx = size.width / 2;
    final cy = size.height / 2 - 40;
    final rect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: windowSize,
      height: windowSize,
    );

    final bgPaint = Paint()..color = Colors.black.withValues(alpha: 0.55);
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(rect, const Radius.circular(12)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, bgPaint);

    final cornerPaint = Paint()
      ..color = const Color(0xFF2E7D32)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const cLen = 24.0;
    const r = 12.0;

    canvas.drawLine(Offset(rect.left + r, rect.top), Offset(rect.left + r + cLen, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.top + r), Offset(rect.left, rect.top + r + cLen), cornerPaint);
    canvas.drawLine(Offset(rect.right - r - cLen, rect.top), Offset(rect.right - r, rect.top), cornerPaint);
    canvas.drawLine(Offset(rect.right, rect.top + r), Offset(rect.right, rect.top + r + cLen), cornerPaint);
    canvas.drawLine(Offset(rect.left + r, rect.bottom), Offset(rect.left + r + cLen, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.left, rect.bottom - r - cLen), Offset(rect.left, rect.bottom - r), cornerPaint);
    canvas.drawLine(Offset(rect.right - r - cLen, rect.bottom), Offset(rect.right - r, rect.bottom), cornerPaint);
    canvas.drawLine(Offset(rect.right, rect.bottom - r - cLen), Offset(rect.right, rect.bottom - r), cornerPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StatusBadge extends StatelessWidget {
  final _ScanState state;
  const _StatusBadge({required this.state});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: switch (state) {
        _ScanState.scanning => _badge(
            key: const ValueKey('scan'),
            icon: Icons.qr_code_scanner,
            text: 'Насочи ја камерата кон баркодот',
            color: Colors.white70,
          ),
        _ScanState.loading => _badge(
            key: const ValueKey('load'),
            icon: Icons.search,
            text: 'Се пребарува производот...',
            color: Colors.white,
            loading: true,
          ),
        _ScanState.found => _badge(
            key: const ValueKey('found'),
            icon: Icons.check_circle_outline,
            text: 'Производот е пронајден!',
            color: Colors.greenAccent,
          ),
        _ScanState.notFound => _badge(
            key: const ValueKey('nf'),
            icon: Icons.help_outline,
            text: 'Производот не е во базата — внеси рачно',
            color: Colors.orangeAccent,
          ),
      },
    );
  }

  Widget _badge({
    required Key key,
    required IconData icon,
    required String text,
    required Color color,
    bool loading = false,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          loading
              ? SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                )
              : Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Text(text, style: TextStyle(color: color, fontSize: 13)),
        ],
      ),
    );
  }
}
