import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../core/qr_engine.dart';
import '../models/qr_models.dart';
import '../theme/neo_theme.dart';

/// Exact 1:1 proportional QR preview stage — matches the exported PNG/SVG/PDF geometry pixel-for-pixel.
class QrLiveCanvas extends StatelessWidget {
  const QrLiveCanvas({
    super.key,
    required this.matrix,
    required this.config,
    required this.infoTexts,
    required this.emptyMessage,
    this.logoImage,
    this.bgImage,
    this.maxDimension = 340,
    this.onTap,
  });

  final QrMatrixData? matrix;
  final QrConfig config;
  final List<String> infoTexts;
  final String emptyMessage;
  final ui.Image? logoImage;
  final ui.Image? bgImage;
  final double maxDimension;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isTransp = config.bgMode == QrBgMode.transparent || config.transparent;

    Widget content;
    if (matrix == null) {
      content = AspectRatio(
        aspectRatio: 1,
        child: Container(
          decoration: BoxDecoration(
            color: NeoColors.surfaceMuted,
            borderRadius: BorderRadius.circular(NeoMetrics.radiusMd),
            border: Border.all(color: NeoColors.border, width: 2),
          ),
          padding: const EdgeInsets.all(16),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.qr_code_2, size: 36, color: NeoColors.textMuted),
                const SizedBox(height: 6),
                Text(
                  emptyMessage,
                  textAlign: TextAlign.center,
                  style: NeoText.body(12, weight: FontWeight.w600, color: NeoColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      content = LayoutBuilder(
        builder: (context, constraints) {
          final availW = constraints.maxWidth.isFinite
              ? constraints.maxWidth.clamp(80.0, maxDimension)
              : maxDimension;
          // Exact ratio derived directly from config.size export dimensions!
          final refGeo = QrEngine.computeExportGeometry(
            config: config,
            baseSize: config.size.toDouble(),
            infoTexts: infoTexts,
          );
          final ratio = availW / refGeo.width;
          final drawBase = config.size.toDouble() * ratio;
          final drawW = refGeo.width * ratio;
          final drawH = refGeo.height * ratio;

          return SizedBox(
            width: drawW,
            height: drawH,
            child: Stack(
              fit: StackFit.expand,
              clipBehavior: Clip.none,
              children: [
                if (isTransp) CustomPaint(painter: _CheckerboardPainter()),
                CustomPaint(
                  painter: _QrPainter(
                    data: matrix!,
                    config: config,
                    baseSize: drawBase,
                    infoTexts: infoTexts,
                    logoImage: logoImage,
                    bgImage: bgImage,
                  ),
                ),
              ],
            ),
          );
        },
      );
    }

    if (onTap == null || matrix == null) return content;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: content),
    );
  }
}

class _QrPainter extends CustomPainter {
  _QrPainter({
    required this.data,
    required this.config,
    required this.baseSize,
    required this.infoTexts,
    this.logoImage,
    this.bgImage,
  });

  final QrMatrixData data;
  final QrConfig config;
  final double baseSize;
  final List<String> infoTexts;
  final ui.Image? logoImage;
  final ui.Image? bgImage;

  @override
  void paint(Canvas canvas, Size size) {
    QrEngine.paintQr(
      canvas: canvas,
      data: data,
      config: config,
      targetSize: baseSize,
      infoTexts: infoTexts,
      logoImage: logoImage,
      bgImage: bgImage,
      drawBackground: true,
    );
  }

  @override
  bool shouldRepaint(covariant _QrPainter old) =>
      old.data != data ||
      old.config != config ||
      old.baseSize != baseSize ||
      old.logoImage != logoImage ||
      old.bgImage != bgImage ||
      old.infoTexts.join('|') != infoTexts.join('|');
}

class _CheckerboardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const cell = 11.0;
    final pA = Paint()..color = NeoColors.checkerA;
    final pB = Paint()..color = NeoColors.checkerB;
    for (var y = 0.0; y < size.height; y += cell) {
      for (var x = 0.0; x < size.width; x += cell) {
        final even = ((x ~/ cell) + (y ~/ cell)).isEven;
        canvas.drawRect(Rect.fromLTWH(x, y, cell, cell), even ? pA : pB);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
