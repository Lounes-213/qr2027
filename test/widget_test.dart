import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_app/core/qr_engine.dart';
import 'package:qr_app/models/qr_models.dart';

void main() {
  test('WiFi payload escapes special characters and omits empty password for nopass', () {
    const open = WifiData(ssid: 'Cafe;Guest', security: WifiSecurityType.nopass);
    expect(open.toPayload(), 'WIFI:T:nopass;S:Cafe\\;Guest;;');

    const wpa = WifiData(ssid: 'Home', password: 'a:b,c', security: WifiSecurityType.wpa, isHidden: true);
    expect(wpa.toPayload(), 'WIFI:T:WPA;S:Home;P:a\\:b\\,c;H:true;;');
  });

  test('vCard and Event payloads encode cleanly', () {
    const vcard = VCardData(firstName: 'Amina', lastName: 'Benali', phone: '+213555000000');
    expect(vcard.toPayload(), contains('BEGIN:VCARD'));
    expect(vcard.toPayload(), contains('FN:Amina Benali'));
    expect(vcard.toPayload(), contains('TEL:+213555000000'));

    final ev = EventData(
      title: 'Demo Day',
      allDay: true,
      start: DateTime(2026, 6, 15),
      end: DateTime(2026, 6, 16),
    );
    expect(ev.endsBeforeStart, isFalse);
    expect(ev.toPayload(), contains('DTSTART;VALUE=DATE:20260615'));
    expect(ev.toPayload(), contains('DTEND;VALUE=DATE:20260617'));
  });

  test('QR engine builds matrix and valid SVG for all dot/eye/pupil styles', () {
    final matrix = QrEngine.buildMatrix('https://example.com', QrErrorLevel.high);
    expect(matrix, isNotNull);
    expect(matrix!.count, greaterThanOrEqualTo(21));

    for (final dot in QrDotType.values) {
      final cfg = QrConfig(dotType: dot, frameStyle: QrFrameStyle.brutal, showInfo: true);
      final svg = QrEngine.buildSvg(
        data: matrix,
        config: cfg,
        infoTexts: const ['Content: https://example.com'],
      );
      expect(svg, startsWith('<svg'));
      expect(svg, endsWith('</svg>'));
    }
  });

  test('SVG embeds background image, scrim, and safe backing card', () {
    final matrix = QrEngine.buildMatrix('https://example.com', QrErrorLevel.medium)!;
    final bg = QrBackgroundAsset(
      bytes: Uint8List.fromList([137, 80, 78, 71]),
      width: 100,
      height: 100,
      mimeType: 'image/png',
      id: 'test-bg',
      label: 'Test',
    );
    final svg = QrEngine.buildSvg(
      data: matrix,
      config: QrConfig(bgMode: QrBgMode.image, backgroundImage: bg, bgImageCard: true, bgImageScrim: 0.25),
      infoTexts: const [],
    );
    expect(svg, contains('<clipPath id="bgClip">'));
    expect(svg, contains('data:image/png;base64,'));
    expect(svg, contains('opacity="0.25"'));
    expect(svg, contains('opacity="0.88"'));
  });

  test('Creative dot shapes (star, heart, sparkle) and independent Text Studio export valid SVG', () {
    final matrix = QrEngine.buildMatrix('QR Studio by lns.dv', QrErrorLevel.high)!;
    final svg = QrEngine.buildSvg(
      data: matrix,
      config: const QrConfig(
        dotType: QrDotType.star,
        eyeType: QrEyeType.heart,
        pupilType: QrPupilType.sparkle,
        textStudio: QrTextStudioConfig(
          top: QrTextLineStyle(text: 'FOLLOW US', font: QrTextFont.bungee, pillStyle: QrTextPillStyle.outline),
          bottom: QrTextLineStyle(text: 'SCAN ME', font: QrTextFont.cairo, pillStyle: QrTextPillStyle.brutal),
        ),
      ),
      infoTexts: const [],
    );
    expect(svg, contains('FOLLOW US'));
    expect(svg, contains('SCAN ME'));
    expect(svg, contains('Bungee'));
    expect(svg, contains('Cairo'));

    // Empty bottom text must NEVER render a fallback label box
    final emptyBottomSvg = QrEngine.buildSvg(
      data: matrix,
      config: const QrConfig(
        frameStyle: QrFrameStyle.brutal,
        textStudio: QrTextStudioConfig(
          top: QrTextLineStyle(text: ''),
          bottom: QrTextLineStyle(text: ''),
        ),
      ),
      infoTexts: const [],
    );
    expect(emptyBottomSvg, isNot(contains('SCAN ME')));
    expect(emptyBottomSvg, isNot(contains('<text')));
  });
}
