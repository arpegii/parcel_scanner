import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:parcel_scanner/models/rider.dart';

class ScannerScreen extends StatefulWidget {
  final Rider rider;
  const ScannerScreen({super.key, required this.rider});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with WidgetsBindingObserver {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    facing: CameraFacing.back,
    torchEnabled: false,
  );

  final List<int> _scannedIds = [];
  final Set<int> _duplicateGuard = {};
  String? _lastScannedLabel;
  bool _torchOn = false;
  bool _isQrMode = true; // true = QR, false = Barcode

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _controller.start();
    } else if (state == AppLifecycleState.paused) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;

    final parcelId = int.tryParse(raw.trim());
    if (parcelId == null) {
      setState(() => _lastScannedLabel = 'Invalid: "$raw"');
      HapticFeedback.lightImpact();
      return;
    }

    if (_duplicateGuard.contains(parcelId)) {
      setState(() => _lastScannedLabel = 'Already scanned #$parcelId');
      return;
    }

    HapticFeedback.mediumImpact();
    _duplicateGuard.add(parcelId);
    setState(() {
      _scannedIds.add(parcelId);
      _lastScannedLabel = 'Parcel #$parcelId added ✓';
    });
  }

  void _removeParcel(int id) {
    setState(() {
      _scannedIds.remove(id);
      _duplicateGuard.remove(id);
    });
  }

  void _toggleMode() {
    setState(() {
      _isQrMode = !_isQrMode;
      _lastScannedLabel =
          _isQrMode ? 'Switched to QR Code mode' : 'Switched to Barcode mode';
    });
  }

  void _goToReview() {
    if (_scannedIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Scan at least one parcel first!')),
      );
      return;
    }
    context.push('/review', extra: {
      'rider': widget.rider,
      'scannedIds': List<int>.from(_scannedIds),
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // ── CAMERA ───────────────────────────────────────
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),

          // ── SCAN OVERLAY ─────────────────────────────────
          _ScanOverlay(isQrMode: _isQrMode),

          // ── TOP BAR ──────────────────────────────────────
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  // Back
                  _CircleButton(
                    icon: Icons.arrow_back_rounded,
                    onTap: () => context.pop(),
                  ),

                  const Spacer(),

                  // Rider chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: const Color(0xFFE53935).withOpacity(0.6)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_rounded,
                            color: Color(0xFFE53935), size: 16),
                        const SizedBox(width: 6),
                        Text(
                          widget.rider.fname ??
                              widget.rider.username ??
                              'Rider',
                          style: GoogleFonts.spaceGrotesk(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const Spacer(),

                  // Torch
                  _CircleButton(
                    icon: _torchOn
                        ? Icons.flashlight_on_rounded
                        : Icons.flashlight_off_rounded,
                    onTap: () {
                      _controller.toggleTorch();
                      setState(() => _torchOn = !_torchOn);
                    },
                    isActive: _torchOn,
                  ),
                ],
              ),
            ),
          ),

          // ── MODE TOGGLE ───────────────────────────────────
          Positioned(
            top: MediaQuery.of(context).padding.top + 70,
            left: 0,
            right: 0,
            child: Center(
              child: GestureDetector(
                onTap: _toggleMode,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.75),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white.withOpacity(0.15)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ModeTab(
                        label: 'QR Code',
                        icon: Icons.qr_code_rounded,
                        isActive: _isQrMode,
                      ),
                      const SizedBox(width: 4),
                      _ModeTab(
                        label: 'Barcode',
                        icon: Icons.barcode_reader,
                        isActive: !_isQrMode,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ── SCAN LABEL ────────────────────────────────────
          if (_lastScannedLabel != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 126,
              left: 0,
              right: 0,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Container(
                    key: ValueKey(_lastScannedLabel),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: (_lastScannedLabel!.contains('Invalid') ||
                              _lastScannedLabel!.contains('Already') ||
                              _lastScannedLabel!.contains('Switched'))
                          ? (_lastScannedLabel!.contains('Switched')
                              ? Colors.blue.withOpacity(0.9)
                              : const Color(0xFFFF453A).withOpacity(0.9))
                          : const Color(0xFF34C759).withOpacity(0.9),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      _lastScannedLabel!,
                      style: GoogleFonts.spaceGrotesk(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // ── BOTTOM PANEL ──────────────────────────────────
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _BottomPanel(
              scannedIds: _scannedIds,
              onRemove: _removeParcel,
              onConfirm: _goToReview,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── MODE TAB ─────────────────────────────────────────────────

class _ModeTab extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isActive;

  const _ModeTab({
    required this.label,
    required this.icon,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFE53935) : Colors.transparent,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isActive ? Colors.white : Colors.white60,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: GoogleFonts.spaceGrotesk(
              color: isActive ? Colors.white : Colors.white60,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// ─── SCAN OVERLAY ─────────────────────────────────────────────

class _ScanOverlay extends StatelessWidget {
  final bool isQrMode;
  const _ScanOverlay({required this.isQrMode});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _OverlayPainter(isQrMode: isQrMode),
      child: const SizedBox.expand(),
    );
  }
}

class _OverlayPainter extends CustomPainter {
  final bool isQrMode;
  const _OverlayPainter({required this.isQrMode});

  @override
  void paint(Canvas canvas, Size size) {
    // QR = square, Barcode = wide rectangle
    final scanRect = isQrMode
        ? Rect.fromCenter(
            center: Offset(size.width / 2, size.height * 0.44),
            width: size.width * 0.72,
            height: size.width * 0.72, // square
          )
        : Rect.fromCenter(
            center: Offset(size.width / 2, size.height * 0.44),
            width: size.width * 0.85,
            height: 130, // wide rectangle
          );

    // Dark overlay
    final paint = Paint()..color = Colors.black.withOpacity(0.55);
    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(16)))
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(path, paint);

    // Corner brackets
    final cp = Paint()
      ..color = const Color(0xFFE53935)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const cl = 28.0;
    const r = 12.0;

    // Top-left
    canvas.drawLine(Offset(scanRect.left + r, scanRect.top),
        Offset(scanRect.left + r + cl, scanRect.top), cp);
    canvas.drawLine(Offset(scanRect.left, scanRect.top + r),
        Offset(scanRect.left, scanRect.top + r + cl), cp);
    // Top-right
    canvas.drawLine(Offset(scanRect.right - r - cl, scanRect.top),
        Offset(scanRect.right - r, scanRect.top), cp);
    canvas.drawLine(Offset(scanRect.right, scanRect.top + r),
        Offset(scanRect.right, scanRect.top + r + cl), cp);
    // Bottom-left
    canvas.drawLine(Offset(scanRect.left + r, scanRect.bottom),
        Offset(scanRect.left + r + cl, scanRect.bottom), cp);
    canvas.drawLine(Offset(scanRect.left, scanRect.bottom - r - cl),
        Offset(scanRect.left, scanRect.bottom - r), cp);
    // Bottom-right
    canvas.drawLine(Offset(scanRect.right - r - cl, scanRect.bottom),
        Offset(scanRect.right - r, scanRect.bottom), cp);
    canvas.drawLine(Offset(scanRect.right, scanRect.bottom - r - cl),
        Offset(scanRect.right, scanRect.bottom - r), cp);

    // Mode label inside scan area
    final textPainter = TextPainter(
      text: TextSpan(
        text: isQrMode ? 'Point at QR Code' : 'Align barcode horizontally',
        style: TextStyle(
          color: Colors.white.withOpacity(0.7),
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        scanRect.center.dx - textPainter.width / 2,
        scanRect.bottom + 10,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _OverlayPainter old) => old.isQrMode != isQrMode;
}

// ─── BOTTOM PANEL ─────────────────────────────────────────────

class _BottomPanel extends StatelessWidget {
  final List<int> scannedIds;
  final void Function(int) onRemove;
  final VoidCallback onConfirm;

  const _BottomPanel({
    required this.scannedIds,
    required this.onRemove,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF0A0A0A),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFF3A3A3C),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.inventory_2_outlined,
                          color: Color(0xFFE53935), size: 16),
                      const SizedBox(width: 6),
                      Text(
                        '${scannedIds.length} scanned',
                        style: GoogleFonts.spaceGrotesk(
                          color: const Color(0xFFE53935),
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  'Swipe left to remove',
                  style: GoogleFonts.spaceGrotesk(
                    color: const Color(0xFF8E8E93),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Scanned list
          if (scannedIds.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 150),
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: scannedIds.length,
                reverse: true,
                itemBuilder: (_, index) {
                  final id = scannedIds[index];
                  return Dismissible(
                    key: Key('parcel_$id'),
                    direction: DismissDirection.endToStart,
                    onDismissed: (_) => onRemove(id),
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF453A).withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.delete_outline,
                          color: Color(0xFFFF453A)),
                    ),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1C1C1E),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF2C2C2E)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline,
                              color: Color(0xFF34C759), size: 16),
                          const SizedBox(width: 10),
                          Text(
                            'Parcel #$id',
                            style: GoogleFonts.spaceGrotesk(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '#${index + 1}',
                            style: const TextStyle(
                                color: Color(0xFF8E8E93), fontSize: 12),
                          ),
                        ],
                      ),
                    ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.3),
                  );
                },
              ),
            ),

          // Confirm button
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 12, 20, MediaQuery.of(context).padding.bottom + 16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: scannedIds.isEmpty ? null : onConfirm,
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(
                  scannedIds.isEmpty
                      ? 'Scan parcels to continue'
                      : 'Review ${scannedIds.length} Parcel${scannedIds.length != 1 ? 's' : ''}',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── CIRCLE BUTTON ────────────────────────────────────────────

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool isActive;

  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: isActive
              ? const Color(0xFFE53935).withOpacity(0.3)
              : Colors.black.withOpacity(0.6),
          shape: BoxShape.circle,
          border: Border.all(
            color: isActive
                ? const Color(0xFFE53935)
                : Colors.white.withOpacity(0.2),
          ),
        ),
        child: Icon(
          icon,
          color: isActive ? const Color(0xFFE53935) : Colors.white,
          size: 22,
        ),
      ),
    );
  }
}
