import 'package:flutter/material.dart';
import '../core/qr_engine.dart';
import '../models/qr_models.dart';
import '../theme/neo_theme.dart';

class QrSwatchTile extends StatelessWidget {
  const QrSwatchTile({
    super.key,
    required this.label,
    required this.selected,
    required this.paper,
    required this.painter,
    required this.onTap,
    this.transparent = false,
  });

  final String label;
  final bool selected;
  final Color paper;
  final CustomPainter painter;
  final VoidCallback onTap;
  final bool transparent;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: selected ? NeoColors.accent : NeoColors.surface,
            borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
            border: Border.all(
              color: NeoColors.border,
              width: selected ? 3 : 1.8,
            ),
            boxShadow: selected
                ? [BoxShadow(color: NeoColors.shadow, offset: const Offset(2.5, 2.5), blurRadius: 0)]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Container(
                  decoration: BoxDecoration(
                    color: transparent ? NeoColors.checkerA : paper,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: NeoColors.onAccent, width: 1.3),
                  ),
                  padding: const EdgeInsets.all(5),
                  child: CustomPaint(painter: painter),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: NeoText.body(
                  10.5,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? NeoColors.onAccent : NeoColors.ink,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class DotSwatchPainter extends CustomPainter {
  const DotSwatchPainter({required this.dotType, required this.ink});
  final QrDotType dotType;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    QrEngine.drawDotSwatch(canvas, side, dotType, ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant DotSwatchPainter old) => old.dotType != dotType || old.ink != ink;
}

class EyeSwatchPainter extends CustomPainter {
  const EyeSwatchPainter({required this.eyeType, required this.pupilType, required this.ink});
  final QrEyeType eyeType;
  final QrPupilType pupilType;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    QrEngine.drawEyeSwatch(canvas, side, eyeType, pupilType, ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant EyeSwatchPainter old) =>
      old.eyeType != eyeType || old.pupilType != pupilType || old.ink != ink;
}

class PresetSwatchPainter extends CustomPainter {
  const PresetSwatchPainter({required this.preset});
  final QrPreset preset;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    QrEngine.drawPresetSwatch(canvas, side, preset);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant PresetSwatchPainter old) => old.preset != preset;
}
