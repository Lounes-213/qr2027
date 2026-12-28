import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../models/qr_models.dart';
import '../theme/neo_theme.dart';

enum _GlyphKind { rect, diamond, star, heart, sparkle, hexagon, cross }

/// Geometric shape primitive inside a square — supports delphitools shapes + Star, Heart, Sparkle, Hexagon, Cross, Liquid.
class _ModuleShape {
  const _ModuleShape({
    this.tl = 0.0,
    this.tr = 0.0,
    this.br = 0.0,
    this.bl = 0.0,
  })  : inset = 0.0,
        kind = _GlyphKind.rect;

  const _ModuleShape.uniform(double r, {this.inset = 0.0})
      : tl = r,
        tr = r,
        br = r,
        bl = r,
        kind = _GlyphKind.rect;

  const _ModuleShape.glyph(this.kind, {this.inset = 0.0})
      : tl = 0,
        tr = 0,
        br = 0,
        bl = 0;

  final double inset;
  final double tl;
  final double tr;
  final double br;
  final double bl;
  final _GlyphKind kind;

  static const _ModuleShape square = _ModuleShape();
  static const _ModuleShape dot = _ModuleShape.uniform(0.5);

  static _ModuleShape turned(double tl, double tr, double br, double bl, int quarters) {
    final src = [tl, tr, br, bl];
    final out = List<double>.filled(4, 0.0);
    for (var i = 0; i < 4; i++) {
      out[(i + quarters + 4) % 4] = src[i];
    }
    return _ModuleShape(tl: out[0], tr: out[1], br: out[2], bl: out[3]);
  }

  List<Offset> _starPoints(double cx, double cy, double outerR, double innerR, int n) {
    final pts = <Offset>[];
    for (var i = 0; i < n * 2; i++) {
      final a = -math.pi / 2 + i * math.pi / n;
      final r = i.isEven ? outerR : innerR;
      pts.add(Offset(cx + math.cos(a) * r, cy + math.sin(a) * r));
    }
    return pts;
  }

  List<Offset> _hexPoints(double cx, double cy, double r) {
    final pts = <Offset>[];
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3;
      pts.add(Offset(cx + math.cos(a) * r, cy + math.sin(a) * r));
    }
    return pts;
  }

  void addToPath(Path path, double x, double y, double side) {
    final cut = inset * side;
    final l = x + cut;
    final t = y + cut;
    final w = side - 2 * cut;
    final cx = l + w / 2;
    final cy = t + w / 2;

    switch (kind) {
      case _GlyphKind.diamond:
        path
          ..moveTo(cx, t)
          ..lineTo(l + w, cy)
          ..lineTo(cx, t + w)
          ..lineTo(l, cy)
          ..close();
      case _GlyphKind.star:
        final pts = _starPoints(cx, cy, w * 0.50, w * 0.22, 5);
        path.moveTo(pts.first.dx, pts.first.dy);
        for (var i = 1; i < pts.length; i++) {
          path.lineTo(pts[i].dx, pts[i].dy);
        }
        path.close();
      case _GlyphKind.sparkle:
        final pts = _starPoints(cx, cy, w * 0.52, w * 0.16, 4);
        path.moveTo(pts.first.dx, pts.first.dy);
        for (var i = 1; i < pts.length; i++) {
          path.lineTo(pts[i].dx, pts[i].dy);
        }
        path.close();
      case _GlyphKind.heart:
        path
          ..moveTo(cx, t + w * 0.90)
          ..cubicTo(l - w * 0.06, t + w * 0.54, l + w * 0.04, t + w * 0.06, cx, t + w * 0.30)
          ..cubicTo(l + w * 0.96, t + w * 0.06, l + w * 1.06, t + w * 0.54, cx, t + w * 0.90)
          ..close();
      case _GlyphKind.hexagon:
        final pts = _hexPoints(cx, cy, w * 0.49);
        path.moveTo(pts.first.dx, pts.first.dy);
        for (var i = 1; i < pts.length; i++) {
          path.lineTo(pts[i].dx, pts[i].dy);
        }
        path.close();
      case _GlyphKind.cross:
        final k = w * 0.31;
        path
          ..moveTo(l + k, t)
          ..lineTo(l + w - k, t)
          ..lineTo(l + w - k, t + k)
          ..lineTo(l + w, t + k)
          ..lineTo(l + w, t + w - k)
          ..lineTo(l + w - k, t + w - k)
          ..lineTo(l + w - k, t + w)
          ..lineTo(l + k, t + w)
          ..lineTo(l + k, t + w - k)
          ..lineTo(l, t + w - k)
          ..lineTo(l, t + k)
          ..lineTo(l + k, t + k)
          ..close();
      case _GlyphKind.rect:
        if (tl == 0 && tr == 0 && br == 0 && bl == 0) {
          path.addRect(Rect.fromLTWH(l, t, w, w));
          return;
        }
        final maxR = w / 2;
        path.addRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(l, t, w, w),
            topLeft: Radius.circular((tl * side).clamp(0, maxR)),
            topRight: Radius.circular((tr * side).clamp(0, maxR)),
            bottomRight: Radius.circular((br * side).clamp(0, maxR)),
            bottomLeft: Radius.circular((bl * side).clamp(0, maxR)),
          ),
        );
    }
  }

  String toSvgPath(double x, double y, double side) {
    String f(double n) {
      final s = n.toStringAsFixed(2);
      final stripped = s.replaceAll(RegExp(r'\.?0+$'), '');
      return stripped.isEmpty ? '0' : stripped;
    }

    final cut = inset * side;
    final l = x + cut;
    final t = y + cut;
    final w = side - 2 * cut;
    final cx = l + w / 2;
    final cy = t + w / 2;

    String poly(List<Offset> pts) {
      final b = StringBuffer('M${f(pts.first.dx)} ${f(pts.first.dy)}');
      for (var i = 1; i < pts.length; i++) {
        b.write('L${f(pts[i].dx)} ${f(pts[i].dy)}');
      }
      b.write('Z');
      return b.toString();
    }

    switch (kind) {
      case _GlyphKind.diamond:
        return 'M${f(cx)} ${f(t)}L${f(l + w)} ${f(cy)}L${f(cx)} ${f(t + w)}L${f(l)} ${f(cy)}Z';
      case _GlyphKind.star:
        return poly(_starPoints(cx, cy, w * 0.50, w * 0.22, 5));
      case _GlyphKind.sparkle:
        return poly(_starPoints(cx, cy, w * 0.52, w * 0.16, 4));
      case _GlyphKind.hexagon:
        return poly(_hexPoints(cx, cy, w * 0.49));
      case _GlyphKind.heart:
        return 'M${f(cx)} ${f(t + w * 0.90)}'
            'C${f(l - w * 0.06)} ${f(t + w * 0.54)} ${f(l + w * 0.04)} ${f(t + w * 0.06)} ${f(cx)} ${f(t + w * 0.30)}'
            'C${f(l + w * 0.96)} ${f(t + w * 0.06)} ${f(l + w * 1.06)} ${f(t + w * 0.54)} ${f(cx)} ${f(t + w * 0.90)}Z';
      case _GlyphKind.cross:
        final k = w * 0.31;
        return poly([
          Offset(l + k, t),
          Offset(l + w - k, t),
          Offset(l + w - k, t + k),
          Offset(l + w, t + k),
          Offset(l + w, t + w - k),
          Offset(l + w - k, t + w - k),
          Offset(l + w - k, t + w),
          Offset(l + k, t + w),
          Offset(l + k, t + w - k),
          Offset(l, t + w - k),
          Offset(l, t + k),
          Offset(l + k, t + k),
        ]);
      case _GlyphKind.rect:
        final maxR = w / 2;
        final rtl = (tl * side).clamp(0.0, maxR);
        final rtr = (tr * side).clamp(0.0, maxR);
        final rbr = (br * side).clamp(0.0, maxR);
        final rbl = (bl * side).clamp(0.0, maxR);
        String arc(double r, double ex, double ey) =>
            r > 0 ? 'A${f(r)} ${f(r)} 0 0 1 ${f(ex)} ${f(ey)}' : '';
        return 'M${f(l + rtl)} ${f(t)}'
            'H${f(l + w - rtr)}${arc(rtr, l + w, t + rtr)}'
            'V${f(t + w - rbr)}${arc(rbr, l + w - rbr, t + w)}'
            'H${f(l + rbl)}${arc(rbl, l, t + w - rbl)}'
            'V${f(t + rtl)}${arc(rtl, l + rtl, t)}Z';
    }
  }
}

class QrLayout {
  const QrLayout({required this.count, required this.dot, required this.offset});
  final int count;
  final int dot;
  final int offset;
}

class LogoSpace {
  const LogoSpace({required this.hideX, required this.hideY, required this.width, required this.height});
  final int hideX;
  final int hideY;
  final int width;
  final int height;
}

class QrMatrixData {
  const QrMatrixData({required this.matrix, required this.version, required this.payloadBytes});
  final List<List<bool>> matrix;
  final int version;
  final int payloadBytes;
  int get count => matrix.length;
}

class ExportGeometry {
  const ExportGeometry({
    required this.width,
    required this.height,
    required this.qrOriginX,
    required this.qrOriginY,
    required this.qrSize,
    required this.topBlockH,
    required this.bottomBlockH,
    required this.infoLines,
    required this.infoFontSize,
    required this.infoLineHeight,
    required this.footerTop,
    required this.cardWidth,
    required this.cardHeight,
    required this.shadowShift,
  });

  final double width;
  final double height;
  final double qrOriginX;
  final double qrOriginY;
  final double qrSize;
  final double topBlockH;
  final double bottomBlockH;
  final List<String> infoLines;
  final double infoFontSize;
  final double infoLineHeight;
  final double footerTop;
  final double cardWidth;
  final double cardHeight;
  final double shadowShift;
}

abstract final class QrEngine {
  static int toQrErrorLevel(QrErrorLevel level) => switch (level) {
        QrErrorLevel.low => QrErrorCorrectLevel.L,
        QrErrorLevel.medium => QrErrorCorrectLevel.M,
        QrErrorLevel.quartile => QrErrorCorrectLevel.Q,
        QrErrorLevel.high => QrErrorCorrectLevel.H,
      };

  static final _numericRe = RegExp(r'^[0-9]*$');
  static final _alnumRe = RegExp(r'^[0-9A-Z $%*+\-./:]*$');

  static QrMatrixData? buildMatrix(String data, QrErrorLevel level) {
    if (data.trim().isEmpty) return null;
    try {
      final bytes = utf8.encode(data);
      final QrCode qr;
      if (_numericRe.hasMatch(data) || _alnumRe.hasMatch(data)) {
        qr = QrCode.fromData(data: data, errorCorrectLevel: toQrErrorLevel(level));
      } else {
        qr = QrCode.fromUint8List(
          data: Uint8List.fromList(bytes),
          errorCorrectLevel: toQrErrorLevel(level),
        );
      }
      final image = QrImage(qr);
      final n = image.moduleCount;
      final matrix = List<List<bool>>.generate(
        n,
        (r) => List<bool>.generate(n, (c) => image.isDark(r, c)),
      );
      return QrMatrixData(matrix: matrix, version: (n - 17) ~/ 4, payloadBytes: bytes.length);
    } catch (_) {
      return null;
    }
  }

  static bool inFinder(int r, int c, int count) =>
      (r < 7 && c < 7) || (r < 7 && c >= count - 7) || (c < 7 && r >= count - 7);

  static QrLayout? computeLayout(int count, int size, int margin) {
    if (count > size) return null;
    final inner = size - 2 * math.min(margin, size);
    final dot = inner ~/ count;
    if (dot < 1) return null;
    return QrLayout(count: count, dot: dot, offset: (size - count * dot) ~/ 2);
  }

  static LogoSpace computeLogoSpace({
    required int count,
    required int dot,
    required int imageWidth,
    required int imageHeight,
    required double imageSize,
    required QrErrorLevel level,
  }) {
    final maxHidden = (imageSize * level.hiddenShare * count * count).floor();
    final maxAxis = count - 14;
    if (imageHeight <= 0 || imageWidth <= 0 || maxHidden <= 0 || dot <= 0) {
      return const LogoSpace(hideX: 0, hideY: 0, width: 0, height: 0);
    }
    final k = imageHeight / imageWidth;
    var hideX = math.sqrt(maxHidden / k).floor();
    if (hideX <= 0) hideX = 1;
    if (maxAxis > 0 && maxAxis < hideX) hideX = maxAxis;
    if (hideX % 2 == 0) hideX--;
    var width = hideX * dot;
    var hideY = 1 + 2 * ((hideX * k - 1) / 2).ceil();
    var height = (width * k).round();
    if (hideY * hideX > maxHidden || (maxAxis > 0 && maxAxis < hideY)) {
      if (maxAxis > 0 && maxAxis < hideY) {
        hideY = maxAxis;
        if (hideY % 2 == 0) hideX--;
      } else {
        hideY -= 2;
      }
      if (hideY < 1) hideY = 1;
      height = hideY * dot;
      hideX = 1 + 2 * ((hideY / k - 1) / 2).ceil();
      if (hideX < 1) hideX = 1;
      width = (height / k).round();
    }
    return LogoSpace(hideX: hideX, hideY: hideY, width: width, height: height);
  }

  static _ModuleShape _dotShape(
    QrDotType type,
    bool left,
    bool right,
    bool top,
    bool bottom,
  ) {
    final count = (left ? 1 : 0) + (right ? 1 : 0) + (top ? 1 : 0) + (bottom ? 1 : 0);
    switch (type) {
      case QrDotType.dots:
        return _ModuleShape.dot;
      case QrDotType.diamond:
        return const _ModuleShape.glyph(_GlyphKind.diamond, inset: 0.04);
      case QrDotType.star:
        return const _ModuleShape.glyph(_GlyphKind.star, inset: -0.02);
      case QrDotType.heart:
        return const _ModuleShape.glyph(_GlyphKind.heart, inset: 0.0);
      case QrDotType.sparkle:
        return const _ModuleShape.glyph(_GlyphKind.sparkle, inset: -0.03);
      case QrDotType.hexagon:
        return const _ModuleShape.glyph(_GlyphKind.hexagon, inset: 0.01);
      case QrDotType.cross:
        return const _ModuleShape.glyph(_GlyphKind.cross, inset: 0.02);
      case QrDotType.cushion:
        return const _ModuleShape.uniform(0.35, inset: 0.05);
      case QrDotType.liquid:
        if (count == 0) return const _ModuleShape.uniform(0.45, inset: 0.08);
        return _ModuleShape(
          tl: (!left && !top) ? 0.45 : 0.08,
          tr: (!right && !top) ? 0.45 : 0.08,
          br: (!right && !bottom) ? 0.45 : 0.08,
          bl: (!left && !bottom) ? 0.45 : 0.08,
        );
      case QrDotType.rounded:
      case QrDotType.extraRounded:
        if (count == 0) return _ModuleShape.dot;
        if (count > 2 || (left && right) || (top && bottom)) return _ModuleShape.square;
        if (count == 2) {
          final r = type == QrDotType.rounded ? 0.5 : 1.0;
          final quarters = (left && top)
              ? 1
              : (top && right)
                  ? 2
                  : (right && bottom)
                      ? -1
                      : 0;
          return _ModuleShape.turned(0, r, 0, 0, quarters);
        }
        final quarters = top
            ? 1
            : right
                ? 2
                : bottom
                    ? -1
                    : 0;
        return _ModuleShape.turned(0, 0.5, 0.5, 0, quarters);
      case QrDotType.classy:
      case QrDotType.classyRounded:
        final r = type == QrDotType.classy ? 0.5 : 1.0;
        if (count == 0) return const _ModuleShape(tl: 0.5, tr: 0, br: 0.5, bl: 0);
        if (!left && !top) return _ModuleShape(tl: r, tr: 0, br: 0, bl: 0);
        if (!right && !bottom) return _ModuleShape(tl: 0, tr: 0, br: r, bl: 0);
        return _ModuleShape.square;
      case QrDotType.square:
        return _ModuleShape.square;
    }
  }

  static (_ModuleShape ring, _ModuleShape hole) _eyeShapes(QrEyeType type) => switch (type) {
        QrEyeType.square => (_ModuleShape.square, _ModuleShape.square),
        QrEyeType.dot => (_ModuleShape.dot, _ModuleShape.dot),
        QrEyeType.extraRounded => (
            const _ModuleShape.uniform(2.5 / 7),
            const _ModuleShape.uniform(1.5 / 5),
          ),
        QrEyeType.leaf => (
            const _ModuleShape(tl: 0.5, tr: 0, br: 0.5, bl: 0),
            const _ModuleShape(tl: 0.5, tr: 0, br: 0.5, bl: 0),
          ),
        QrEyeType.shield => (
            const _ModuleShape(tl: 2 / 7, tr: 2 / 7, br: 0, bl: 0),
            const _ModuleShape(tl: 1.2 / 5, tr: 1.2 / 5, br: 0, bl: 0),
          ),
        QrEyeType.diamond => (
            const _ModuleShape.glyph(_GlyphKind.diamond),
            const _ModuleShape.glyph(_GlyphKind.diamond),
          ),
        QrEyeType.cutCorner => (
            const _ModuleShape(tl: 0, tr: 0.35, br: 0, bl: 0.35),
            const _ModuleShape(tl: 0, tr: 0.30, br: 0, bl: 0.30),
          ),
        QrEyeType.heart => (
            const _ModuleShape.glyph(_GlyphKind.heart, inset: -0.04),
            const _ModuleShape.glyph(_GlyphKind.heart, inset: -0.04),
          ),
      };

  static _ModuleShape _pupilShape(QrPupilType type) => switch (type) {
        QrPupilType.square => _ModuleShape.square,
        QrPupilType.dot => _ModuleShape.dot,
        QrPupilType.rounded => const _ModuleShape.uniform(0.8 / 3),
        QrPupilType.diamond => const _ModuleShape.glyph(_GlyphKind.diamond),
        QrPupilType.leaf => const _ModuleShape(tl: 0.5, tr: 0, br: 0.5, bl: 0),
        QrPupilType.cushion => const _ModuleShape.uniform(0.35, inset: 0.05),
        QrPupilType.star => const _ModuleShape.glyph(_GlyphKind.star, inset: -0.05),
        QrPupilType.heart => const _ModuleShape.glyph(_GlyphKind.heart, inset: -0.04),
        QrPupilType.sparkle => const _ModuleShape.glyph(_GlyphKind.sparkle, inset: -0.06),
      };

  static Paint buildInkPaint(QrConfig config, Rect bounds) {
    final paint = Paint()..isAntiAlias = true;
    switch (config.gradientType) {
      case QrGradientType.none:
        paint.color = config.foreground;
      case QrGradientType.horizontal:
        paint.shader = ui.Gradient.linear(
          bounds.centerLeft,
          bounds.centerRight,
          [config.foreground, config.gradientEnd],
        );
      case QrGradientType.vertical:
        paint.shader = ui.Gradient.linear(
          bounds.topCenter,
          bounds.bottomCenter,
          [config.foreground, config.gradientEnd],
        );
      case QrGradientType.diagonal:
        paint.shader = ui.Gradient.linear(
          bounds.topLeft,
          bounds.bottomRight,
          [config.foreground, config.gradientEnd],
        );
    }
    return paint;
  }

  static void drawDotSwatch(Canvas canvas, double side, QrDotType type, Color ink) {
    const patch = [
      [true, true, false],
      [true, false, true],
      [false, true, true],
    ];
    final m = side / 3;
    bool dark(int r, int c) => r >= 0 && r < 3 && c >= 0 && c < 3 && patch[r][c];
    final path = Path();
    for (var r = 0; r < 3; r++) {
      for (var c = 0; c < 3; c++) {
        if (!dark(r, c)) continue;
        _dotShape(type, dark(r, c - 1), dark(r, c + 1), dark(r - 1, c), dark(r + 1, c))
            .addToPath(path, c * m, r * m, m);
      }
    }
    canvas.drawPath(path, Paint()..color = ink..isAntiAlias = true);
  }

  static void drawEyeSwatch(Canvas canvas, double side, QrEyeType eye, QrPupilType pupil, Color ink) {
    final m = side / 7;
    final (ring, hole) = _eyeShapes(eye);
    final eyePath = Path()..fillType = PathFillType.evenOdd;
    ring.addToPath(eyePath, 0, 0, 7 * m);
    hole.addToPath(eyePath, m, m, 5 * m);
    final pupilPath = Path();
    _pupilShape(pupil).addToPath(pupilPath, 2 * m, 2 * m, 3 * m);
    final paint = Paint()..color = ink..isAntiAlias = true;
    canvas.drawPath(eyePath, paint);
    canvas.drawPath(pupilPath, paint);
  }

  static void drawPresetSwatch(Canvas canvas, double side, QrPreset preset) {
    final m = side / 10;
    final rect = Offset.zero & Size(side, side);
    final paint = Paint()..isAntiAlias = true;
    if (preset.gradientType != QrGradientType.none && preset.gradientEnd != null) {
      paint.shader = ui.Gradient.linear(
        rect.topLeft,
        rect.bottomRight,
        [preset.foreground, preset.gradientEnd!],
      );
    } else {
      paint.color = preset.foreground;
    }
    final (ring, hole) = _eyeShapes(preset.eyeType);
    final eyePath = Path()..fillType = PathFillType.evenOdd;
    ring.addToPath(eyePath, 0, 0, 7 * m);
    hole.addToPath(eyePath, m, m, 5 * m);
    final pupilPath = Path();
    _pupilShape(preset.pupilType).addToPath(pupilPath, 2 * m, 2 * m, 3 * m);
    canvas.drawPath(eyePath, paint);
    canvas.drawPath(pupilPath, paint);

    const coords = [
      (0, 8), (1, 8), (1, 9), (3, 9),
      (8, 0), (8, 1), (9, 1), (9, 3),
      (8, 5), (9, 5), (9, 6), (7, 8),
      (8, 8), (8, 9),
    ];
    final grid = List.generate(10, (_) => List.filled(10, false));
    for (final (r, c) in coords) {
      grid[r][c] = true;
    }
    bool dark(int r, int c) => r >= 0 && r < 10 && c >= 0 && c < 10 && grid[r][c];
    final dotPath = Path();
    for (final (r, c) in coords) {
      _dotShape(preset.dotType, dark(r, c - 1), dark(r, c + 1), dark(r - 1, c), dark(r + 1, c))
          .addToPath(dotPath, c * m, r * m, m);
    }
    canvas.drawPath(dotPath, paint);
  }

  static ExportGeometry computeExportGeometry({
    required QrConfig config,
    required double baseSize,
    required List<String> infoTexts,
  }) {
    final frame = config.frameStyle;
    final pad = switch (frame) {
      QrFrameStyle.none => 0.0,
      QrFrameStyle.minimal => baseSize * 0.055,
      QrFrameStyle.polaroid => baseSize * 0.065,
      QrFrameStyle.ticket => baseSize * 0.075,
      QrFrameStyle.doubleLine => baseSize * 0.08,
      QrFrameStyle.corners => baseSize * 0.075,
      QrFrameStyle.neon => baseSize * 0.07,
      QrFrameStyle.brutal => baseSize * 0.07,
    };
    final shadowShift = frame == QrFrameStyle.brutal ? baseSize * 0.028 : 0.0;
    final scale = baseSize / config.size;
    final ts = config.textStudio;
    double lineHeightFor(QrTextLineStyle line) {
      if (!line.hasText) return 0.0;
      final fp = (line.fontSize * scale).clamp(1.0, baseSize * 0.22);
      final pillExtra = line.pillStyle == QrTextPillStyle.none ? 0.0 : fp * 0.65;
      return fp * 1.35 + pillExtra + line.offset * scale;
    }

    final topBlockH = lineHeightFor(ts.top);
    final bottomTextH = lineHeightFor(ts.bottom);
    // Never show an automatic fallback label box when bottom text is empty.
    final frameLabelH = 0.0;

    final hasInfo = config.showInfo && config.mode != QrInputMode.batch && infoTexts.isNotEmpty;
    final infoFontSize = baseSize * 0.045;
    final infoLineHeight = infoFontSize * 1.4;
    final infoLines = <String>[];
    if (hasInfo) {
      for (final text in infoTexts) {
        infoLines.addAll(_wrapTextSimple(text, baseSize * 0.86, infoFontSize));
      }
    }
    final infoH = infoLines.isEmpty ? 0.0 : infoLines.length * infoLineHeight + infoFontSize * 0.8;

    final cardW = baseSize + pad * 2;
    final cardH = baseSize + pad * 2 + topBlockH + bottomTextH + frameLabelH + infoH;
    return ExportGeometry(
      width: cardW + shadowShift,
      height: cardH + shadowShift,
      qrOriginX: pad,
      qrOriginY: pad + topBlockH,
      qrSize: baseSize,
      topBlockH: topBlockH,
      bottomBlockH: bottomTextH + frameLabelH,
      infoLines: infoLines,
      infoFontSize: infoFontSize,
      infoLineHeight: infoLineHeight,
      footerTop: pad + topBlockH + baseSize + bottomTextH + frameLabelH,
      cardWidth: cardW,
      cardHeight: cardH,
      shadowShift: shadowShift,
    );
  }

  static List<String> _wrapTextSimple(String text, double maxWidth, double fontSize) {
    final maxChars = math.max(10, (maxWidth / (fontSize * 0.56)).floor());
    final lines = <String>[];
    var current = '';
    for (final raw in text.split(RegExp(r'\s+'))) {
      var word = raw;
      while (word.length > maxChars) {
        if (current.isNotEmpty) {
          lines.add(current);
          current = '';
        }
        lines.add(word.substring(0, maxChars));
        word = word.substring(maxChars);
      }
      final next = current.isEmpty ? word : '$current $word';
      if (next.length <= maxChars) {
        current = next;
      } else {
        if (current.isNotEmpty) lines.add(current);
        current = word;
      }
    }
    if (current.isNotEmpty) lines.add(current);
    return lines;
  }

  static bool _shouldUseBgImage(QrConfig config, ui.Image? bgImage) =>
      config.bgMode == QrBgMode.image && bgImage != null;

  static bool _isTransparent(QrConfig config) =>
      config.bgMode == QrBgMode.transparent || config.transparent;

  static void paintQr({
    required Canvas canvas,
    required QrMatrixData data,
    required QrConfig config,
    required double targetSize,
    required List<String> infoTexts,
    ui.Image? logoImage,
    ui.Image? bgImage,
    bool drawBackground = true,
  }) {
    final geo = computeExportGeometry(
      config: config,
      baseSize: targetSize,
      infoTexts: infoTexts,
    );
    final frame = config.frameStyle;
    final useBgImg = _shouldUseBgImage(config, bgImage);
    final isTransp = _isTransparent(config);
    final cardRect = Rect.fromLTWH(0, 0, geo.cardWidth, geo.cardHeight);
    final cardRad = frame == QrFrameStyle.none
        ? Radius.zero
        : Radius.circular(targetSize * 0.045);

    void drawCoverImage(Rect rect, Radius radius) {
      if (bgImage == null) return;
      canvas.save();
      canvas.clipRRect(RRect.fromRectAndRadius(rect, radius));
      final srcW = bgImage.width.toDouble();
      final srcH = bgImage.height.toDouble();
      final srcAspect = srcW / srcH;
      final dstAspect = rect.width / rect.height;
      final Rect srcRect = srcAspect > dstAspect
          ? Rect.fromLTWH((srcW - srcH * dstAspect) / 2, 0, srcH * dstAspect, srcH)
          : Rect.fromLTWH(0, (srcH - srcW / dstAspect) / 2, srcW, srcW / dstAspect);
      canvas.drawImageRect(
        bgImage,
        srcRect,
        rect,
        Paint()
          ..filterQuality = FilterQuality.high
          ..color = Color.fromRGBO(255, 255, 255, config.bgImageOpacity.clamp(0.0, 1.0)),
      );
      if (config.bgImageScrim > 0.001) {
        final scrim = config.bgImageDarkScrim ? const Color(0xFF0B0E18) : Colors.white;
        canvas.drawRect(
          rect,
          Paint()..color = scrim.withValues(alpha: config.bgImageScrim.clamp(0.0, 0.9)),
        );
      }
      canvas.restore();
    }

    // Outer frame shadow & fill (purely proportional stroke so preview == export 1:1!)
    final strokeW = targetSize * 0.014;
    final drawRect = (frame == QrFrameStyle.brutal || frame == QrFrameStyle.doubleLine || frame == QrFrameStyle.ticket || frame == QrFrameStyle.neon || frame == QrFrameStyle.polaroid)
        ? cardRect.deflate(strokeW * 0.5)
        : cardRect;

    if (frame == QrFrameStyle.brutal) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(drawRect.shift(Offset(geo.shadowShift, geo.shadowShift)), cardRad),
        Paint()..color = const Color(0xFF0D0D0D),
      );
      if (!isTransp || useBgImg) {
        canvas.drawRRect(RRect.fromRectAndRadius(drawRect, cardRad), Paint()..color = isTransp ? Colors.white : config.background);
      }
      if (useBgImg) drawCoverImage(drawRect, cardRad);
      canvas.drawRRect(
        RRect.fromRectAndRadius(drawRect, cardRad),
        Paint()..color = const Color(0xFF0D0D0D)..style = PaintingStyle.stroke..strokeWidth = strokeW,
      );
    } else if (frame == QrFrameStyle.doubleLine) {
      if (!isTransp || useBgImg) {
        canvas.drawRRect(RRect.fromRectAndRadius(drawRect, cardRad), Paint()..color = isTransp ? Colors.white : config.background);
      }
      if (useBgImg) drawCoverImage(drawRect, cardRad);
      canvas.drawRRect(RRect.fromRectAndRadius(drawRect, cardRad), Paint()..color = config.foreground..style = PaintingStyle.stroke..strokeWidth = strokeW * 0.65);
      final innerR = drawRect.deflate(strokeW * 1.45);
      canvas.drawRRect(RRect.fromRectAndRadius(innerR, Radius.circular(math.max(2, cardRad.x - strokeW))), Paint()..color = config.foreground..style = PaintingStyle.stroke..strokeWidth = strokeW * 0.35);
    } else if (frame == QrFrameStyle.ticket) {
      if (!isTransp || useBgImg) {
        canvas.drawRRect(RRect.fromRectAndRadius(drawRect, Radius.circular(targetSize * 0.03)), Paint()..color = isTransp ? Colors.white : config.background);
      }
      if (useBgImg) drawCoverImage(drawRect, Radius.circular(targetSize * 0.03));
      // Dashed border path
      final path = Path()..addRRect(RRect.fromRectAndRadius(drawRect, Radius.circular(targetSize * 0.03)));
      final dashPaint = Paint()..color = config.foreground..style = PaintingStyle.stroke..strokeWidth = strokeW * 0.72;
      for (final metric in path.computeMetrics()) {
        var d = 0.0;
        final dashLen = targetSize * 0.035;
        final gapLen = targetSize * 0.02;
        while (d < metric.length) {
          canvas.drawPath(metric.extractPath(d, math.min(d + dashLen, metric.length)), dashPaint);
          d += dashLen + gapLen;
        }
      }
    } else if (frame == QrFrameStyle.neon) {
      if (!isTransp || useBgImg) {
        canvas.drawRRect(RRect.fromRectAndRadius(drawRect, cardRad), Paint()..color = isTransp ? const Color(0xFF0D111D) : config.background);
      }
      if (useBgImg) drawCoverImage(drawRect, cardRad);
      final glowCol = config.gradientType != QrGradientType.none ? config.gradientEnd : NeoColors.cyan;
      canvas.drawRRect(
        RRect.fromRectAndRadius(drawRect, cardRad),
        Paint()..color = glowCol.withValues(alpha: 0.45)..style = PaintingStyle.stroke..strokeWidth = strokeW * 2.2..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(drawRect, cardRad),
        Paint()..color = glowCol..style = PaintingStyle.stroke..strokeWidth = strokeW * 0.85,
      );
    } else if (frame == QrFrameStyle.polaroid) {
      canvas.drawRect(drawRect.shift(Offset(strokeW * 0.6, strokeW * 0.7)), Paint()..color = const Color(0x33000000));
      canvas.drawRect(drawRect, Paint()..color = isTransp ? Colors.white : config.background);
      if (useBgImg) drawCoverImage(drawRect, Radius.zero);
      canvas.drawRect(drawRect, Paint()..color = const Color(0xFF0D0D0D)..style = PaintingStyle.stroke..strokeWidth = strokeW * 0.7);
    } else if (frame == QrFrameStyle.corners) {
      if (drawBackground && !isTransp) {
        canvas.drawRRect(RRect.fromRectAndRadius(cardRect, Radius.circular(targetSize * 0.025)), Paint()..color = config.background);
      }
      if (useBgImg) drawCoverImage(cardRect, Radius.circular(targetSize * 0.025));
      final cl = targetSize * 0.13;
      final cw = math.max(3.0, strokeW * 1.15);
      final cp = Paint()..color = config.foreground..style = PaintingStyle.stroke..strokeWidth = cw..strokeCap = StrokeCap.square;
      final r = cardRect.deflate(cw / 2);
      canvas.drawPath(Path()..moveTo(r.left, r.top + cl)..lineTo(r.left, r.top)..lineTo(r.left + cl, r.top), cp);
      canvas.drawPath(Path()..moveTo(r.right - cl, r.top)..lineTo(r.right, r.top)..lineTo(r.right, r.top + cl), cp);
      canvas.drawPath(Path()..moveTo(r.left, r.bottom - cl)..lineTo(r.left, r.bottom)..lineTo(r.left + cl, r.bottom), cp);
      canvas.drawPath(Path()..moveTo(r.right - cl, r.bottom)..lineTo(r.right, r.bottom)..lineTo(r.right, r.bottom - cl), cp);
    } else if (useBgImg) {
      if (drawBackground && !isTransp) {
        canvas.drawRRect(RRect.fromRectAndRadius(cardRect, cardRad), Paint()..color = config.background);
      }
      drawCoverImage(cardRect, cardRad);
    } else if (drawBackground && !isTransp) {
      canvas.drawRRect(RRect.fromRectAndRadius(cardRect, cardRad), Paint()..color = config.background);
    }

    // QR layout
    final marginPx = config.padding * 4 * (targetSize / config.size);
    final count = data.count;
    final inner = math.max(count.toDouble(), targetSize - 2 * math.min(marginPx, targetSize * 0.35));
    final dot = inner / count;
    final offsetX = geo.qrOriginX + (targetSize - count * dot) / 2;
    final offsetY = geo.qrOriginY + (targetSize - count * dot) / 2;

    LogoSpace? space;
    if (config.logo != null && logoImage != null) {
      space = computeLogoSpace(
        count: count,
        dot: math.max(1, dot.floor()),
        imageWidth: config.logo!.width,
        imageHeight: config.logo!.height,
        imageSize: config.logoSize,
        level: config.errorLevel,
      );
    }
    bool hidden(int r, int c) {
      if (space == null || space.hideX <= 0 || space.hideY <= 0) return false;
      return r >= (count - space.hideY) / 2 &&
          r < (count + space.hideY) / 2 &&
          c >= (count - space.hideX) / 2 &&
          c < (count + space.hideX) / 2;
    }

    bool dark(int r, int c) {
      if (r < 0 || r >= count || c < 0 || c >= count) return false;
      if (inFinder(r, c, count) || hidden(r, c)) return false;
      return data.matrix[r][c];
    }

    // Optional safe backing card behind QR modules
    final qrBounds = Rect.fromLTWH(offsetX, offsetY, count * dot, count * dot);
    if (useBgImg && config.bgImageCard) {
      final padCard = math.max(dot * 1.15, targetSize * 0.03);
      final backRect = qrBounds.inflate(padCard);
      final backR = Radius.circular(targetSize * 0.04);
      final cardCol = config.bgImageDarkScrim
          ? const Color(0xFF0D111D).withValues(alpha: 0.85)
          : Colors.white.withValues(alpha: 0.88);
      canvas.drawRRect(RRect.fromRectAndRadius(backRect, backR), Paint()..color = cardCol);
      if (frame == QrFrameStyle.brutal) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(backRect, backR),
          Paint()
            ..color = const Color(0xFF0D0D0D)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2, targetSize * 0.008),
        );
      }
    }

    // Draw modules, eyes, pupils
    final modulesPath = Path();
    for (var r = 0; r < count; r++) {
      for (var c = 0; c < count; c++) {
        if (!dark(r, c)) continue;
        _dotShape(config.dotType, dark(r, c - 1), dark(r, c + 1), dark(r - 1, c), dark(r + 1, c))
            .addToPath(modulesPath, offsetX + c * dot, offsetY + r * dot, dot);
      }
    }
    final eyesPath = Path()..fillType = PathFillType.evenOdd;
    final pupilsPath = Path();
    final (ring, hole) = _eyeShapes(config.eyeType);
    final pupil = _pupilShape(config.pupilType);
    for (final (fx, fy) in const [(0, 0), (1, 0), (0, 1)]) {
      final ex = offsetX + fx * (count - 7) * dot;
      final ey = offsetY + fy * (count - 7) * dot;
      ring.addToPath(eyesPath, ex, ey, 7 * dot);
      hole.addToPath(eyesPath, ex + dot, ey + dot, 5 * dot);
      pupil.addToPath(pupilsPath, ex + 2 * dot, ey + 2 * dot, 3 * dot);
    }

    final inkPaint = buildInkPaint(config, qrBounds);
    canvas.drawPath(modulesPath, inkPaint);
    canvas.drawPath(eyesPath, inkPaint);
    canvas.drawPath(pupilsPath, inkPaint);

    // Draw Logo with FULL Logo Border Studio + Touch Canvas offset
    if (logoImage != null && config.logo != null && space != null && space.width > 0) {
      final boxW = space.hideX * dot;
      final boxH = space.hideY * dot;
      final center = Offset(
        offsetX + (count * dot) / 2 + config.logoOffsetX * targetSize,
        offsetY + (count * dot) / 2 + config.logoOffsetY * targetSize,
      );
      final scaleF = targetSize / config.size;
      final scaledMargin = config.logoMargin * scaleF;
      final badgeRect = Rect.fromCenter(center: center, width: boxW, height: boxH);
      final imgW = math.max(2.0, boxW - 2 * scaledMargin);
      final imgH = math.max(2.0, boxH - 2 * scaledMargin);
      final dst = Rect.fromCenter(center: center, width: imgW, height: imgH);
      final bStyle = config.logoBorderStyle;
      final bw = config.logoBorderWidth * scaleF;
      final radPx = bStyle == QrLogoBorderStyle.circle
          ? math.max(boxW, boxH) / 2
          : (bStyle == QrLogoBorderStyle.rounded
              ? math.min(boxW, boxH) * 0.42
              : math.min(boxW, boxH) * config.logoBorderRadius.clamp(0.0, 0.5));
      final badgeR = Radius.circular(radPx);

      if (bStyle != QrLogoBorderStyle.none) {
        if (bStyle == QrLogoBorderStyle.brutal) {
          final sh = math.max(2.0, bw * 1.15);
          canvas.drawRRect(
            RRect.fromRectAndRadius(badgeRect.shift(Offset(sh, sh)), badgeR),
            Paint()..color = config.logoBorderColor,
          );
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(badgeRect, badgeR),
          Paint()..color = config.logoBgColor,
        );
      }

      canvas.save();
      if (bStyle != QrLogoBorderStyle.none) {
        canvas.clipRRect(RRect.fromRectAndRadius(dst, Radius.circular(math.max(0, radPx - scaledMargin))));
      }
      canvas.drawImageRect(
        logoImage,
        Rect.fromLTWH(0, 0, logoImage.width.toDouble(), logoImage.height.toDouble()),
        dst,
        Paint()..filterQuality = FilterQuality.high,
      );
      canvas.restore();

      if (bStyle != QrLogoBorderStyle.none) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(badgeRect, badgeR),
          Paint()
            ..color = config.logoBorderColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(1.0, bw),
        );
        if (bStyle == QrLogoBorderStyle.doubleLine) {
          final insetRect = badgeRect.deflate(math.max(2.0, bw * 1.35));
          canvas.drawRRect(
            RRect.fromRectAndRadius(insetRect, Radius.circular(math.max(0, radPx - bw))),
            Paint()
              ..color = config.logoBorderColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(0.8, bw * 0.55),
          );
        }
      }
    }

    // Text Studio helper with independent Top/Bottom styles, auto Arabic RTL detection & 5 pill styles
    final ts = config.textStudio;
    final scaleF = targetSize / config.size;
    bool containsArabic(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s);
    void paintStudioLine(QrTextLineStyle line, double centerY) {
      if (!line.hasText) return;
      final fontPx = (line.fontSize * scaleF).clamp(1.0, targetSize * 0.22);
      final text = line.font == QrTextFont.display ? line.text.trim().toUpperCase() : line.text.trim();
      final isRtl = containsArabic(text);
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: line.font.family,
            fontSize: fontPx,
            fontWeight: line.isBold || line.font == QrTextFont.display ? FontWeight.w700 : FontWeight.w500,
            fontStyle: line.isItalic ? FontStyle.italic : FontStyle.normal,
            letterSpacing: isRtl ? 0.0 : line.letterSpacing * scaleF,
            color: line.color,
          ),
        ),
        textDirection: isRtl ? TextDirection.rtl : TextDirection.ltr,
        textAlign: line.align,
      )..layout(maxWidth: geo.cardWidth - geo.qrOriginX * 1.2 - fontPx * 0.8);

      final pillPadX = line.pillStyle == QrTextPillStyle.none
          ? 0.0
          : (line.pillStyle == QrTextPillStyle.ribbon ? fontPx * 1.2 : fontPx * 0.72);
      final pillPadY = line.pillStyle == QrTextPillStyle.none ? 0.0 : fontPx * 0.30;
      final totalW = line.pillStyle == QrTextPillStyle.ribbon
          ? geo.cardWidth - geo.qrOriginX * 1.6
          : tp.width + pillPadX * 2;
      final totalH = tp.height + pillPadY * 2;
      final edgeX = geo.qrOriginX + fontPx * 0.25;
      final left = line.pillStyle == QrTextPillStyle.ribbon
          ? (geo.cardWidth - totalW) / 2
          : switch (line.align) {
              TextAlign.left || TextAlign.start => edgeX,
              TextAlign.right || TextAlign.end => geo.cardWidth - edgeX - totalW,
              _ => (geo.cardWidth - totalW) / 2,
            };
      final pillRect = Rect.fromLTWH(
        left + line.dx * targetSize,
        centerY - totalH / 2 + line.dy * targetSize,
        totalW,
        totalH,
      );
      final rad = Radius.circular(line.pillStyle == QrTextPillStyle.ribbon ? 4 : totalH * 0.25);

      if (line.pillStyle == QrTextPillStyle.brutal) {
        final sh = fontPx * 0.14;
        canvas.drawRRect(RRect.fromRectAndRadius(pillRect.shift(Offset(sh, sh)), rad), Paint()..color = const Color(0xFF0D0D0D));
        canvas.drawRRect(RRect.fromRectAndRadius(pillRect, rad), Paint()..color = line.pillColor);
        canvas.drawRRect(RRect.fromRectAndRadius(pillRect, rad), Paint()..color = const Color(0xFF0D0D0D)..style = PaintingStyle.stroke..strokeWidth = fontPx * 0.10);
      } else if (line.pillStyle == QrTextPillStyle.flat) {
        canvas.drawRRect(RRect.fromRectAndRadius(pillRect, rad), Paint()..color = line.pillColor);
      } else if (line.pillStyle == QrTextPillStyle.outline) {
        canvas.drawRRect(RRect.fromRectAndRadius(pillRect, rad), Paint()..color = line.pillColor..style = PaintingStyle.stroke..strokeWidth = fontPx * 0.11);
      } else if (line.pillStyle == QrTextPillStyle.ribbon) {
        canvas.drawRRect(RRect.fromRectAndRadius(pillRect, rad), Paint()..color = line.pillColor);
      }
      final tx = line.pillStyle == QrTextPillStyle.ribbon ? pillRect.center.dx - tp.width / 2 : pillRect.left + pillPadX;
      tp.paint(canvas, Offset(tx, pillRect.top + pillPadY));
    }

    if (ts.hasTop) {
      paintStudioLine(ts.top, geo.qrOriginY - geo.topBlockH / 2 + (frame == QrFrameStyle.none ? 0 : targetSize * 0.025));
    }
    if (ts.hasBottom) {
      paintStudioLine(ts.bottom, geo.qrOriginY + targetSize + geo.bottomBlockH / 2);
    }

    // Optional info footer lines
    if (geo.infoLines.isNotEmpty) {
      final textCol = (frame == QrFrameStyle.brutal || useBgImg)
          ? (config.bgImageDarkScrim && useBgImg ? Colors.white : const Color(0xFF0D0D0D))
          : (isTransp ? config.foreground : ColorUtils.foregroundOn(config.background));
      var y = geo.footerTop + geo.infoFontSize * 0.12;
      for (final line in geo.infoLines) {
        final tp = TextPainter(
          text: TextSpan(
            text: line,
            style: TextStyle(fontFamily: NeoText.displayFont, fontSize: geo.infoFontSize, fontWeight: FontWeight.w500, color: textCol),
          ),
          textDirection: TextDirection.ltr,
          textAlign: TextAlign.center,
        )..layout(maxWidth: targetSize * 0.9);
        tp.paint(canvas, Offset(geo.cardWidth / 2 - tp.width / 2, y));
        y += geo.infoLineHeight;
      }
    }
  }

  static String buildSvg({
    required QrMatrixData data,
    required QrConfig config,
    required List<String> infoTexts,
  }) {
    final size = config.size.toDouble();
    final geo = computeExportGeometry(config: config, baseSize: size, infoTexts: infoTexts);
    final marginPx = config.padding * 4.0;
    final layout = computeLayout(data.count, config.size, marginPx.round());
    final dot = layout?.dot.toDouble() ?? ((size - 2 * marginPx) / data.count);
    final offsetX = geo.qrOriginX + (size - data.count * dot) / 2;
    final offsetY = geo.qrOriginY + (size - data.count * dot) / 2;
    final count = data.count;
    final useBgImg = config.bgMode == QrBgMode.image && config.backgroundImage != null;
    final isTransp = _isTransparent(config);

    LogoSpace? space;
    if (config.logo != null) {
      space = computeLogoSpace(
        count: count,
        dot: math.max(1, dot.floor()),
        imageWidth: config.logo!.width,
        imageHeight: config.logo!.height,
        imageSize: config.logoSize,
        level: config.errorLevel,
      );
    }
    bool hidden(int r, int c) =>
        space != null &&
        space.hideX > 0 &&
        r >= (count - space.hideY) / 2 &&
        r < (count + space.hideY) / 2 &&
        c >= (count - space.hideX) / 2 &&
        c < (count + space.hideX) / 2;
    bool dark(int r, int c) =>
        r >= 0 && r < count && c >= 0 && c < count && !inFinder(r, c, count) && !hidden(r, c) && data.matrix[r][c];

    final modBuf = StringBuffer();
    for (var r = 0; r < count; r++) {
      for (var c = 0; c < count; c++) {
        if (!dark(r, c)) continue;
        modBuf.write(
          _dotShape(config.dotType, dark(r, c - 1), dark(r, c + 1), dark(r - 1, c), dark(r + 1, c))
              .toSvgPath(offsetX + c * dot, offsetY + r * dot, dot),
        );
      }
    }
    final (ring, hole) = _eyeShapes(config.eyeType);
    final pupil = _pupilShape(config.pupilType);
    final eyeBuf = StringBuffer();
    final pupilBuf = StringBuffer();
    for (final (fx, fy) in const [(0, 0), (1, 0), (0, 1)]) {
      final ex = offsetX + fx * (count - 7) * dot;
      final ey = offsetY + fy * (count - 7) * dot;
      eyeBuf.write(ring.toSvgPath(ex, ey, 7 * dot));
      eyeBuf.write(hole.toSvgPath(ex + dot, ey + dot, 5 * dot));
      pupilBuf.write(pupil.toSvgPath(ex + 2 * dot, ey + 2 * dot, 3 * dot));
    }

    String esc(String s) => s
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&apos;');

    final fgHex = ColorUtils.toHex(config.foreground);
    final bgHex = ColorUtils.toHex(config.background);
    final gradHex = ColorUtils.toHex(config.gradientEnd);
    final cw = geo.cardWidth.toStringAsFixed(1);
    final ch = geo.cardHeight.toStringAsFixed(1);
    final rad = (config.frameStyle == QrFrameStyle.none ? 0.0 : size * 0.045).toStringAsFixed(1);

    final parts = <String>[
      '<svg xmlns="http://www.w3.org/2000/svg" width="${geo.width.round()}" height="${geo.height.round()}" viewBox="0 0 ${geo.width.toStringAsFixed(1)} ${geo.height.toStringAsFixed(1)}">',
    ];

    final hasGrad = config.gradientType != QrGradientType.none;
    if (hasGrad) {
      final coords = switch (config.gradientType) {
        QrGradientType.horizontal => 'x1="0%" y1="50%" x2="100%" y2="50%"',
        QrGradientType.vertical => 'x1="50%" y1="0%" x2="50%" y2="100%"',
        _ => 'x1="0%" y1="0%" x2="100%" y2="100%"',
      };
      parts.add('<defs><linearGradient id="qrInk" $coords><stop offset="0%" stop-color="$fgHex"/><stop offset="100%" stop-color="$gradHex"/></linearGradient></defs>');
    }
    final fillAttr = hasGrad ? 'url(#qrInk)' : fgHex;

    if (config.frameStyle == QrFrameStyle.brutal) {
      final sh = geo.shadowShift.toStringAsFixed(1);
      parts.add('<rect x="$sh" y="$sh" width="$cw" height="$ch" rx="$rad" fill="#0D0D0D"/>');
      if (!isTransp || useBgImg) {
        parts.add('<rect x="0" y="0" width="$cw" height="$ch" rx="$rad" fill="${isTransp ? '#FFFFFF' : bgHex}"/>');
      }
    } else if (!isTransp) {
      parts.add('<rect width="$cw" height="$ch" rx="$rad" fill="$bgHex"/>');
    }

    if (useBgImg) {
      final scrimHex = config.bgImageDarkScrim ? '#0B0E18' : '#FFFFFF';
      parts.add(
        '<defs><clipPath id="bgClip"><rect x="0" y="0" width="$cw" height="$ch" rx="$rad"/></clipPath></defs>'
        '<g clip-path="url(#bgClip)">'
        '<image href="${esc(config.backgroundImage!.dataUri)}" x="0" y="0" width="$cw" height="$ch" preserveAspectRatio="xMidYMid slice" opacity="${config.bgImageOpacity.toStringAsFixed(2)}"/>'
        '<rect x="0" y="0" width="$cw" height="$ch" fill="$scrimHex" opacity="${config.bgImageScrim.toStringAsFixed(2)}"/>'
        '</g>',
      );
    }

    if (config.frameStyle == QrFrameStyle.brutal) {
      final sw = math.max(3.0, size * 0.015).toStringAsFixed(1);
      parts.add('<rect x="0" y="0" width="$cw" height="$ch" rx="$rad" fill="none" stroke="#0D0D0D" stroke-width="$sw"/>');
    }

    if (useBgImg && config.bgImageCard) {
      final padCard = math.max(dot * 1.15, size * 0.03);
      parts.add(
        '<rect x="${(offsetX - padCard).toStringAsFixed(1)}" y="${(offsetY - padCard).toStringAsFixed(1)}" '
        'width="${(count * dot + padCard * 2).toStringAsFixed(1)}" height="${(count * dot + padCard * 2).toStringAsFixed(1)}" '
        'rx="${(size * 0.04).toStringAsFixed(1)}" fill="${config.bgImageDarkScrim ? '#0D111D' : '#FFFFFF'}" opacity="${config.bgImageDarkScrim ? '0.85' : '0.88'}"/>',
      );
    }

    parts.add('<path fill="$fillAttr" d="$modBuf"/>');
    parts.add('<path fill="$fillAttr" fill-rule="evenodd" d="$eyeBuf"/>');
    parts.add('<path fill="$fillAttr" d="$pupilBuf"/>');

    if (config.logo != null && space != null && space.width > 0) {
      final boxW = space.hideX * dot;
      final boxH = space.hideY * dot;
      final bx = offsetX + (count * dot - boxW) / 2 + config.logoOffsetX * size;
      final by = offsetY + (count * dot - boxH) / 2 + config.logoOffsetY * size;
      final drawW = boxW - 2 * config.logoMargin;
      final drawH = boxH - 2 * config.logoMargin;
      final bs = config.logoBorderStyle;
      final br = bs == QrLogoBorderStyle.circle
          ? math.max(boxW, boxH) / 2
          : (bs == QrLogoBorderStyle.rounded ? math.min(boxW, boxH) * 0.42 : math.min(boxW, boxH) * config.logoBorderRadius);
      if (bs != QrLogoBorderStyle.none) {
        final bCol = ColorUtils.toHex(config.logoBorderColor);
        final bgCol = ColorUtils.toHex(config.logoBgColor);
        if (bs == QrLogoBorderStyle.brutal) {
          final sh = math.max(2.0, config.logoBorderWidth * 1.15);
          parts.add('<rect x="${(bx + sh).toStringAsFixed(1)}" y="${(by + sh).toStringAsFixed(1)}" width="${boxW.toStringAsFixed(1)}" height="${boxH.toStringAsFixed(1)}" rx="${br.toStringAsFixed(1)}" fill="$bCol"/>');
        }
        parts.add('<rect x="${bx.toStringAsFixed(1)}" y="${by.toStringAsFixed(1)}" width="${boxW.toStringAsFixed(1)}" height="${boxH.toStringAsFixed(1)}" rx="${br.toStringAsFixed(1)}" fill="$bgCol" stroke="$bCol" stroke-width="${config.logoBorderWidth.toStringAsFixed(1)}"/>');
      }
      if (drawW > 0 && drawH > 0) {
        parts.add('<image href="${esc(config.logo!.dataUri)}" x="${(bx + config.logoMargin).toStringAsFixed(1)}" y="${(by + config.logoMargin).toStringAsFixed(1)}" width="${drawW.toStringAsFixed(1)}" height="${drawH.toStringAsFixed(1)}" preserveAspectRatio="none"/>');
      }
    }

    final ts = config.textStudio;
    void addSvgLine(QrTextLineStyle line, double cy) {
      if (!line.hasText) return;
      final raw = line.text.trim();
      final label = esc(line.font == QrTextFont.display ? raw.toUpperCase() : raw);
      final fsz = line.fontSize;
      final tHex = ColorUtils.toHex(line.color);
      final pHex = ColorUtils.toHex(line.pillColor);
      final shiftX = line.dx * size;
      final shiftY = line.dy * size;
      final cyShifted = cy + shiftY;
      final cx = switch (line.align) {
        TextAlign.left || TextAlign.start => geo.qrOriginX + raw.length * fsz * 0.34 + fsz * 0.75,
        TextAlign.right || TextAlign.end => geo.cardWidth - geo.qrOriginX - raw.length * fsz * 0.34 - fsz * 0.75,
        _ => geo.cardWidth / 2,
      } + shiftX;
      if (line.pillStyle != QrTextPillStyle.none) {
        final pw = line.pillStyle == QrTextPillStyle.ribbon
            ? geo.cardWidth - geo.qrOriginX * 1.6
            : math.min(geo.cardWidth - 16, raw.length * fsz * 0.68 + fsz * 1.5);
        final ph = fsz * 1.8;
        final px = line.pillStyle == QrTextPillStyle.ribbon ? (geo.cardWidth - pw) / 2 + shiftX : cx - pw / 2;
        final py = cyShifted - ph / 2;
        final rx = (line.pillStyle == QrTextPillStyle.ribbon ? 4.0 : ph * 0.25).toStringAsFixed(1);
        if (line.pillStyle == QrTextPillStyle.brutal) {
          parts.add('<rect x="${(px + 3).toStringAsFixed(1)}" y="${(py + 3).toStringAsFixed(1)}" width="${pw.toStringAsFixed(1)}" height="${ph.toStringAsFixed(1)}" rx="$rx" fill="#0D0D0D"/>');
          parts.add('<rect x="${px.toStringAsFixed(1)}" y="${py.toStringAsFixed(1)}" width="${pw.toStringAsFixed(1)}" height="${ph.toStringAsFixed(1)}" rx="$rx" fill="$pHex" stroke="#0D0D0D" stroke-width="2"/>');
        } else if (line.pillStyle == QrTextPillStyle.outline) {
          parts.add('<rect x="${px.toStringAsFixed(1)}" y="${py.toStringAsFixed(1)}" width="${pw.toStringAsFixed(1)}" height="${ph.toStringAsFixed(1)}" rx="$rx" fill="none" stroke="$pHex" stroke-width="2"/>');
        } else {
          parts.add('<rect x="${px.toStringAsFixed(1)}" y="${py.toStringAsFixed(1)}" width="${pw.toStringAsFixed(1)}" height="${ph.toStringAsFixed(1)}" rx="$rx" fill="$pHex"/>');
        }
      }
      final anchorX = line.pillStyle == QrTextPillStyle.ribbon ? geo.cardWidth / 2 + shiftX : cx;
      parts.add(
        '<text x="${anchorX.toStringAsFixed(1)}" y="${(cyShifted + fsz * 0.34).toStringAsFixed(1)}" '
        'text-anchor="middle" fill="$tHex" font-family="${line.font.family}, system-ui, sans-serif" '
        'font-size="${fsz.toStringAsFixed(1)}" font-weight="${line.isBold ? 700 : 500}" '
        'font-style="${line.isItalic ? 'italic' : 'normal'}" letter-spacing="${line.letterSpacing.toStringAsFixed(1)}">$label</text>',
      );
    }

    if (ts.hasTop) addSvgLine(ts.top, geo.qrOriginY - geo.topBlockH / 2 + (config.frameStyle == QrFrameStyle.none ? 0 : size * 0.025));
    if (ts.hasBottom) addSvgLine(ts.bottom, geo.qrOriginY + size + geo.bottomBlockH / 2);

    parts.add('</svg>');
    return parts.join('');
  }

  static Future<ui.Image?> decodeLogo(Uint8List bytes) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List?> renderPngBytes({
    required QrMatrixData data,
    required QrConfig config,
    required List<String> infoTexts,
    ui.Image? logoImage,
    ui.Image? bgImage,
    int? scaleOverride,
    bool forceOpaqueBackground = false,
  }) async {
    final scale = (scaleOverride ?? config.exportScale).clamp(1, 4);
    final renderSize = (config.size * scale).toDouble();
    final effectiveConfig = forceOpaqueBackground
        ? config.copyWith(transparent: false, bgMode: config.bgMode == QrBgMode.transparent ? QrBgMode.color : config.bgMode)
        : config;
    final geo = computeExportGeometry(config: effectiveConfig, baseSize: renderSize, infoTexts: infoTexts);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    if (forceOpaqueBackground && _isTransparent(config)) {
      canvas.drawRect(Rect.fromLTWH(0, 0, geo.width, geo.height), Paint()..color = Colors.white);
    }
    paintQr(
      canvas: canvas,
      data: data,
      config: effectiveConfig,
      targetSize: renderSize,
      infoTexts: infoTexts,
      logoImage: logoImage,
      bgImage: bgImage,
      drawBackground: true,
    );
    final picture = recorder.endRecording();
    final img = await picture.toImage(geo.width.ceil(), geo.height.ceil());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    return byteData?.buffer.asUint8List();
  }
}
