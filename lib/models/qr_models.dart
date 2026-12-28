import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

enum QrInputMode {
  single('Text'),
  wifi('WiFi'),
  vcard('vCard'),
  event('Event'),
  batch('Batch');

  const QrInputMode(this.label);
  final String label;
}

/// 14 Dot shapes: all 8 from delphitools + 6 creative studio shapes (Star, Heart, Sparkle, Hexagon, Cross, Liquid).
enum QrDotType {
  square('Boxy'),
  rounded('Bouba'),
  dots('Braille'),
  classy('Calligraph'),
  classyRounded('Kiki'),
  extraRounded('Blobby'),
  diamond('Diamond'),
  cushion('Cushion'),
  star('Star'),
  heart('Heart'),
  sparkle('Sparkle'),
  hexagon('Hex'),
  cross('Cross'),
  liquid('Liquid');

  const QrDotType(this.label);
  final String label;
}

/// 8 Eye (outer finder ring) shapes.
enum QrEyeType {
  square('Boxy'),
  dot('Circle'),
  extraRounded('Rounded'),
  leaf('Leaf'),
  shield('Shield'),
  diamond('Diamond'),
  cutCorner('Cut'),
  heart('Heart');

  const QrEyeType(this.label);
  final String label;
}

/// 9 Pupil (inner finder dot) shapes.
enum QrPupilType {
  square('Square'),
  dot('Circle'),
  rounded('Rounded'),
  diamond('Diamond'),
  leaf('Leaf'),
  cushion('Cushion'),
  star('Star'),
  heart('Heart'),
  sparkle('Sparkle');

  const QrPupilType(this.label);
  final String label;
}

enum QrErrorLevel {
  low('L', 'Low (7%)', '7%', 0.07),
  medium('M', 'Med (15%)', '15%', 0.15),
  quartile('Q', 'Qrt (25%)', '25%', 0.25),
  high('H', 'High (30%)', '30%', 0.30);

  const QrErrorLevel(this.code, this.title, this.share, this.hiddenShare);
  final String code;
  final String title;
  final String share;
  final double hiddenShare;
}

enum QrExportFormat {
  png('PNG'),
  svg('SVG'),
  pdf('PDF'),
  jpg('JPG');

  const QrExportFormat(this.label);
  final String label;
}

enum QrGradientType {
  none('Solid'),
  horizontal('Horiz'),
  vertical('Vert'),
  diagonal('Diag');

  const QrGradientType(this.label);
  final String label;
}

enum QrBgMode {
  color('Color'),
  image('Image'),
  transparent('Transp.');

  const QrBgMode(this.label);
  final String label;
}

enum QrFrameStyle {
  none('None'),
  minimal('Label'),
  brutal('Brutal'),
  doubleLine('Double'),
  corners('Corners'),
  ticket('Ticket'),
  neon('Neon'),
  polaroid('Polaroid');

  const QrFrameStyle(this.label);
  final String label;
}

enum QrLogoBorderStyle {
  none('None'),
  brutal('Brutal'),
  clean('Clean'),
  circle('Circle'),
  rounded('Pill'),
  doubleLine('Double');

  const QrLogoBorderStyle(this.label);
  final String label;
}

enum QrTextFont {
  grotesk('Grotesk', 'SpaceGrotesk'),
  mono('Mono', 'JetBrainsMono'),
  serif('Playfair', 'PlayfairDisplay'),
  syne('Syne', 'Syne'),
  outfit('Outfit', 'Outfit'),
  bungee('Bungee', 'Bungee'),
  bebas('Bebas', 'BebasNeue'),
  oswald('Oswald', 'Oswald'),
  caveat('Caveat', 'Caveat'),
  pacifico('Pacifico', 'Pacifico'),
  lobster('Lobster', 'Lobster'),
  cairo('Cairo', 'Cairo'),
  tajawal('Tajawal', 'Tajawal'),
  amiri('Amiri', 'Amiri'),
  display('Upper', 'SpaceGrotesk');

  const QrTextFont(this.label, this.family);
  final String label;
  final String family;
}

enum QrTextPillStyle {
  none('None'),
  flat('Flat'),
  brutal('Brutal'),
  outline('Outline'),
  ribbon('Ribbon');

  const QrTextPillStyle(this.label);
  final String label;
}

enum WifiSecurityType {
  nopass('nopass', 'Open'),
  wpa('WPA', 'WPA/WPA2'),
  wep('WEP', 'WEP');

  const WifiSecurityType(this.code, this.label);
  final String code;
  final String label;
}

class QrPreset {
  const QrPreset({
    required this.label,
    required this.dotType,
    required this.eyeType,
    required this.pupilType,
    required this.foreground,
    required this.background,
    this.gradientType = QrGradientType.none,
    this.gradientEnd,
  });

  final String label;
  final QrDotType dotType;
  final QrEyeType eyeType;
  final QrPupilType pupilType;
  final Color foreground;
  final Color background;
  final QrGradientType gradientType;
  final Color? gradientEnd;
}

const List<QrPreset> kQrPresets = [
  QrPreset(
    label: 'Classic',
    dotType: QrDotType.square,
    eyeType: QrEyeType.square,
    pupilType: QrPupilType.square,
    foreground: Color(0xFF000000),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Rounded',
    dotType: QrDotType.rounded,
    eyeType: QrEyeType.extraRounded,
    pupilType: QrPupilType.dot,
    foreground: Color(0xFF000000),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Dots',
    dotType: QrDotType.dots,
    eyeType: QrEyeType.dot,
    pupilType: QrPupilType.dot,
    foreground: Color(0xFF000000),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Classy',
    dotType: QrDotType.classyRounded,
    eyeType: QrEyeType.extraRounded,
    pupilType: QrPupilType.dot,
    foreground: Color(0xFF000000),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Stars',
    dotType: QrDotType.star,
    eyeType: QrEyeType.shield,
    pupilType: QrPupilType.star,
    foreground: Color(0xFF0D0D0D),
    background: Color(0xFFFFE135),
  ),
  QrPreset(
    label: 'Hearts',
    dotType: QrDotType.heart,
    eyeType: QrEyeType.heart,
    pupilType: QrPupilType.heart,
    foreground: Color(0xFFE11D48),
    background: Color(0xFFFFF1F2),
  ),
  QrPreset(
    label: 'Indigo',
    dotType: QrDotType.rounded,
    eyeType: QrEyeType.extraRounded,
    pupilType: QrPupilType.dot,
    foreground: Color(0xFF6366F1),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Teal',
    dotType: QrDotType.classy,
    eyeType: QrEyeType.square,
    pupilType: QrPupilType.square,
    foreground: Color(0xFF0D9488),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Amber',
    dotType: QrDotType.rounded,
    eyeType: QrEyeType.extraRounded,
    pupilType: QrPupilType.dot,
    foreground: Color(0xFFD97706),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Violet',
    dotType: QrDotType.classyRounded,
    eyeType: QrEyeType.extraRounded,
    pupilType: QrPupilType.sparkle,
    foreground: Color(0xFF7C3AED),
    background: Color(0xFFFFFFFF),
  ),
  QrPreset(
    label: 'Lime',
    dotType: QrDotType.diamond,
    eyeType: QrEyeType.diamond,
    pupilType: QrPupilType.diamond,
    foreground: Color(0xFF0D0D0D),
    background: Color(0xFFB8FF57),
  ),
  QrPreset(
    label: 'Volt',
    dotType: QrDotType.extraRounded,
    eyeType: QrEyeType.leaf,
    pupilType: QrPupilType.leaf,
    foreground: Color(0xFF0B132B),
    background: Color(0xFF5CE1E6),
    gradientType: QrGradientType.diagonal,
    gradientEnd: Color(0xFF6D28D9),
  ),
];

class SocialTemplate {
  const SocialTemplate({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final Color color;
  final IconData icon;
}

const List<SocialTemplate> kSocialTemplates = [
  SocialTemplate(label: 'Instagram', value: 'https://instagram.com/username', color: Color(0xFFFF6B9D), icon: Icons.camera_alt_outlined),
  SocialTemplate(label: 'TikTok', value: 'https://tiktok.com/@username', color: Color(0xFF5CE1E6), icon: Icons.music_note),
  SocialTemplate(label: 'YouTube', value: 'https://youtube.com/@channel', color: Color(0xFFFF595E), icon: Icons.play_arrow_rounded),
  SocialTemplate(label: 'WhatsApp', value: 'https://wa.me/213555000000', color: Color(0xFFB8FF57), icon: Icons.chat_bubble_outline),
  SocialTemplate(label: 'Telegram', value: 'https://t.me/username', color: Color(0xFF7DD3FC), icon: Icons.send_outlined),
  SocialTemplate(label: 'X', value: 'https://x.com/username', color: Color(0xFFE5E7EB), icon: Icons.alternate_email),
  SocialTemplate(label: 'LinkedIn', value: 'https://linkedin.com/in/username', color: Color(0xFF93C5FD), icon: Icons.work_outline),
  SocialTemplate(label: 'Facebook', value: 'https://facebook.com/username', color: Color(0xFFA5B4FC), icon: Icons.public),
  SocialTemplate(label: 'URL', value: 'https://example.com', color: Color(0xFFFFE135), icon: Icons.link),
  SocialTemplate(label: 'Email', value: 'mailto:hello@example.com', color: Color(0xFFC4B5FD), icon: Icons.mail_outline),
  SocialTemplate(label: 'Phone', value: 'tel:+213555000000', color: Color(0xFFFDE047), icon: Icons.call_outlined),
  SocialTemplate(label: 'SMS', value: 'sms:+213555000000?body=Hello', color: Color(0xFFFDBA74), icon: Icons.sms_outlined),
  SocialTemplate(label: 'Geo', value: 'geo:36.7538,3.0588', color: Color(0xFF86EFAC), icon: Icons.location_on_outlined),
];

class BuiltInBackground {
  const BuiltInBackground({
    required this.id,
    required this.label,
    required this.assetPath,
    required this.isDark,
    required this.suggestedInk,
  });

  final String id;
  final String label;
  final String assetPath;
  final bool isDark;
  final Color suggestedInk;
}

/// 12 Studio-generated offline background images.
const List<BuiltInBackground> kBuiltInBackgrounds = [
  BuiltInBackground(id: 'acid_abstract', label: 'Acid Pop', assetPath: 'assets/backgrounds/acid_abstract.png', isDark: false, suggestedInk: Color(0xFF0D0D0D)),
  BuiltInBackground(id: 'brutal_halftone', label: 'Halftone', assetPath: 'assets/backgrounds/brutal_halftone.png', isDark: false, suggestedInk: Color(0xFF0D0D0D)),
  BuiltInBackground(id: 'pastel_mesh', label: 'Pastel', assetPath: 'assets/backgrounds/pastel_mesh.png', isDark: false, suggestedInk: Color(0xFF0F172A)),
  BuiltInBackground(id: 'ocean_glass', label: 'Ocean', assetPath: 'assets/backgrounds/ocean_glass.png', isDark: false, suggestedInk: Color(0xFF0C4A6E)),
  BuiltInBackground(id: 'rose_quartz', label: 'Quartz', assetPath: 'assets/backgrounds/rose_quartz.png', isDark: false, suggestedInk: Color(0xFF4C0519)),
  BuiltInBackground(id: 'sunset_silk', label: 'Sunset', assetPath: 'assets/backgrounds/sunset_silk.png', isDark: false, suggestedInk: Color(0xFF2B1218)),
  BuiltInBackground(id: 'botanical_paper', label: 'Botanical', assetPath: 'assets/backgrounds/botanical_paper.png', isDark: false, suggestedInk: Color(0xFF1F2A1F)),
  BuiltInBackground(id: 'marble_gold', label: 'Marble', assetPath: 'assets/backgrounds/marble_gold.png', isDark: false, suggestedInk: Color(0xFF111827)),
  BuiltInBackground(id: 'cyber_grid', label: 'Cyber', assetPath: 'assets/backgrounds/cyber_grid.png', isDark: true, suggestedInk: Color(0xFFFFE135)),
  BuiltInBackground(id: 'aurora_night', label: 'Aurora', assetPath: 'assets/backgrounds/aurora_night.png', isDark: true, suggestedInk: Color(0xFFB8FF57)),
  BuiltInBackground(id: 'blueprint_tech', label: 'Blueprint', assetPath: 'assets/backgrounds/blueprint_tech.png', isDark: true, suggestedInk: Color(0xFFFFFFFF)),
  BuiltInBackground(id: 'gold_obsidian', label: 'Obsidian', assetPath: 'assets/backgrounds/gold_obsidian.png', isDark: true, suggestedInk: Color(0xFFE5C16D)),
];

class QrTextLineStyle {
  const QrTextLineStyle({
    this.text = '',
    this.font = QrTextFont.outfit,
    this.fontSize = 22,
    this.isBold = true,
    this.isItalic = false,
    this.letterSpacing = 1.0,
    this.color = const Color(0xFF0D0D0D),
    this.offset = 10,
    this.align = TextAlign.center,
    this.pillStyle = QrTextPillStyle.brutal,
    this.pillColor = const Color(0xFFFFE135),
    this.dx = 0.0,
    this.dy = 0.0,
  });

  final String text;
  final QrTextFont font;
  final double fontSize;
  final bool isBold;
  final bool isItalic;
  final double letterSpacing;
  final Color color;
  final double offset;
  final TextAlign align;
  final QrTextPillStyle pillStyle;
  final Color pillColor;
  /// Normalized drag offset (-0.5..0.5 of base QR size) for Touch Canvas mode.
  final double dx;
  final double dy;

  bool get hasText => text.trim().isNotEmpty;

  QrTextLineStyle copyWith({
    String? text,
    QrTextFont? font,
    double? fontSize,
    bool? isBold,
    bool? isItalic,
    double? letterSpacing,
    Color? color,
    double? offset,
    TextAlign? align,
    QrTextPillStyle? pillStyle,
    Color? pillColor,
    double? dx,
    double? dy,
  }) =>
      QrTextLineStyle(
        text: text ?? this.text,
        font: font ?? this.font,
        fontSize: fontSize ?? this.fontSize,
        isBold: isBold ?? this.isBold,
        isItalic: isItalic ?? this.isItalic,
        letterSpacing: letterSpacing ?? this.letterSpacing,
        color: color ?? this.color,
        offset: offset ?? this.offset,
        align: align ?? this.align,
        pillStyle: pillStyle ?? this.pillStyle,
        pillColor: pillColor ?? this.pillColor,
        dx: dx ?? this.dx,
        dy: dy ?? this.dy,
      );

  Map<String, dynamic> toJson() => {
        'text': text,
        'font': font.name,
        'fontSize': fontSize,
        'isBold': isBold,
        'isItalic': isItalic,
        'letterSpacing': letterSpacing,
        'color': color.toARGB32(),
        'offset': offset,
        'align': align.index,
        'pillStyle': pillStyle.name,
        'pillColor': pillColor.toARGB32(),
        'dx': dx,
        'dy': dy,
      };

  static QrTextLineStyle fromJson(Map<String, dynamic>? j, {required QrTextLineStyle fallback}) {
    if (j == null) return fallback;
    T byName<T extends Enum>(List<T> values, String? name, T def) {
      if (name == null) return def;
      for (final v in values) {
        if (v.name == name) return v;
      }
      return def;
    }

    final alignIdx = (j['align'] as int?) ?? fallback.align.index;
    final safeAlign = (alignIdx >= 0 && alignIdx < TextAlign.values.length)
        ? TextAlign.values[alignIdx]
        : fallback.align;
    return QrTextLineStyle(
      text: (j['text'] as String?) ?? fallback.text,
      font: byName(QrTextFont.values, j['font'] as String?, fallback.font),
      fontSize: (j['fontSize'] as num?)?.toDouble() ?? fallback.fontSize,
      isBold: (j['isBold'] as bool?) ?? fallback.isBold,
      isItalic: (j['isItalic'] as bool?) ?? fallback.isItalic,
      letterSpacing: (j['letterSpacing'] as num?)?.toDouble() ?? fallback.letterSpacing,
      color: Color((j['color'] as int?) ?? fallback.color.toARGB32()),
      offset: (j['offset'] as num?)?.toDouble() ?? fallback.offset,
      align: safeAlign,
      pillStyle: byName(QrTextPillStyle.values, j['pillStyle'] as String?, fallback.pillStyle),
      pillColor: Color((j['pillColor'] as int?) ?? fallback.pillColor.toARGB32()),
      dx: (j['dx'] as num?)?.toDouble() ?? fallback.dx,
      dy: (j['dy'] as num?)?.toDouble() ?? fallback.dy,
    );
  }
}

class QrTextStudioConfig {
  const QrTextStudioConfig({
    this.top = const QrTextLineStyle(
      text: 'FOLLOW US',
      font: QrTextFont.outfit,
      fontSize: 20,
      pillStyle: QrTextPillStyle.brutal,
      pillColor: Color(0xFFFFE135),
      offset: 10,
    ),
    this.bottom = const QrTextLineStyle(
      text: 'SCAN ME',
      font: QrTextFont.outfit,
      fontSize: 22,
      pillStyle: QrTextPillStyle.brutal,
      pillColor: Color(0xFFFFE135),
      offset: 10,
    ),
  });

  final QrTextLineStyle top;
  final QrTextLineStyle bottom;

  bool get hasTop => top.hasText;
  bool get hasBottom => bottom.hasText;
  bool get hasAny => hasTop || hasBottom;
  String get topText => top.text;
  String get bottomText => bottom.text;

  QrTextStudioConfig copyWith({
    QrTextLineStyle? top,
    QrTextLineStyle? bottom,
  }) =>
      QrTextStudioConfig(
        top: top ?? this.top,
        bottom: bottom ?? this.bottom,
      );
}

class WifiData {
  const WifiData({
    this.ssid = '',
    this.password = '',
    this.security = WifiSecurityType.nopass,
    this.isHidden = false,
  });

  final String ssid;
  final String password;
  final WifiSecurityType security;
  final bool isHidden;

  WifiData copyWith({
    String? ssid,
    String? password,
    WifiSecurityType? security,
    bool? isHidden,
  }) =>
      WifiData(
        ssid: ssid ?? this.ssid,
        password: password ?? this.password,
        security: security ?? this.security,
        isHidden: isHidden ?? this.isHidden,
      );

  bool get isSecured => security != WifiSecurityType.nopass;
  bool get needsPassword => isSecured && ssid.trim().isNotEmpty && password.isEmpty;

  static String _escapeWifi(String value) =>
      value.replaceAllMapped(RegExp(r'[\\;,":]'), (m) => '\\${m[0]}');

  String toPayload() {
    if (ssid.trim().isEmpty) return '';
    if (isSecured && password.isEmpty) return '';
    final buf = StringBuffer('WIFI:T:${security.code};S:${_escapeWifi(ssid)}');
    if (isSecured) buf.write(';P:${_escapeWifi(password)}');
    if (isHidden) buf.write(';H:true');
    buf.write(';;');
    return buf.toString();
  }
}

class VCardData {
  const VCardData({
    this.firstName = '',
    this.lastName = '',
    this.organization = '',
    this.title = '',
    this.email = '',
    this.phone = '',
    this.website = '',
    this.address = '',
  });

  final String firstName;
  final String lastName;
  final String organization;
  final String title;
  final String email;
  final String phone;
  final String website;
  final String address;

  VCardData copyWith({
    String? firstName,
    String? lastName,
    String? organization,
    String? title,
    String? email,
    String? phone,
    String? website,
    String? address,
  }) =>
      VCardData(
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        organization: organization ?? this.organization,
        title: title ?? this.title,
        email: email ?? this.email,
        phone: phone ?? this.phone,
        website: website ?? this.website,
        address: address ?? this.address,
      );

  bool get hasAny =>
      firstName.isNotEmpty ||
      lastName.isNotEmpty ||
      organization.isNotEmpty ||
      title.isNotEmpty ||
      email.isNotEmpty ||
      phone.isNotEmpty ||
      website.isNotEmpty ||
      address.isNotEmpty;

  String toPayload() {
    if (!hasAny) return '';
    final lines = <String>['BEGIN:VCARD', 'VERSION:3.0'];
    if (firstName.isNotEmpty || lastName.isNotEmpty) {
      lines.add('N:$lastName;$firstName;;;');
      lines.add('FN:${'$firstName $lastName'.trim()}');
    }
    if (organization.isNotEmpty) lines.add('ORG:$organization');
    if (title.isNotEmpty) lines.add('TITLE:$title');
    if (email.isNotEmpty) lines.add('EMAIL:$email');
    if (phone.isNotEmpty) lines.add('TEL:$phone');
    if (website.isNotEmpty) lines.add('URL:$website');
    if (address.isNotEmpty) lines.add('ADR:;;$address;;;;');
    lines.add('END:VCARD');
    return lines.join('\n');
  }
}

class EventData {
  const EventData({
    this.title = '',
    this.location = '',
    this.notes = '',
    this.allDay = false,
    this.start,
    this.end,
  });

  final String title;
  final String location;
  final String notes;
  final bool allDay;
  final DateTime? start;
  final DateTime? end;

  EventData copyWith({
    String? title,
    String? location,
    String? notes,
    bool? allDay,
    DateTime? start,
    DateTime? end,
  }) =>
      EventData(
        title: title ?? this.title,
        location: location ?? this.location,
        notes: notes ?? this.notes,
        allDay: allDay ?? this.allDay,
        start: start ?? this.start,
        end: end ?? this.end,
      );

  bool get endsBeforeStart {
    if (start == null || end == null) return false;
    if (allDay) {
      return DateTime(end!.year, end!.month, end!.day)
          .isBefore(DateTime(start!.year, start!.month, start!.day));
    }
    return end!.isBefore(start!);
  }

  static String _escapeIcs(String value) => value
      .replaceAllMapped(RegExp(r'[\\;,]'), (m) => '\\${m[0]}')
      .replaceAll(RegExp(r'\r?\n'), r'\n');

  static String _p(int n) => n.toString().padLeft(2, '0');

  static String _dateStamp(DateTime dt, {int addDays = 0}) {
    final d = DateTime.utc(dt.year, dt.month, dt.day).add(Duration(days: addDays));
    return '${d.year}${_p(d.month)}${_p(d.day)}';
  }

  static String _utcStamp(DateTime dt) {
    final u = dt.toUtc();
    return '${u.year}${_p(u.month)}${_p(u.day)}T${_p(u.hour)}${_p(u.minute)}00Z';
  }

  String toPayload() {
    if (title.trim().isEmpty || start == null || endsBeforeStart) return '';
    final lines = <String>['BEGIN:VEVENT', 'SUMMARY:${_escapeIcs(title)}'];
    if (allDay) {
      lines.add('DTSTART;VALUE=DATE:${_dateStamp(start!)}');
      lines.add('DTEND;VALUE=DATE:${_dateStamp(end ?? start!, addDays: 1)}');
    } else {
      lines.add('DTSTART:${_utcStamp(start!)}');
      if (end != null) lines.add('DTEND:${_utcStamp(end!)}');
    }
    if (location.isNotEmpty) lines.add('LOCATION:${_escapeIcs(location)}');
    if (notes.isNotEmpty) lines.add('DESCRIPTION:${_escapeIcs(notes)}');
    lines.add('END:VEVENT');
    return lines.join('\n');
  }
}

class QrLogoAsset {
  const QrLogoAsset({
    required this.bytes,
    required this.width,
    required this.height,
    required this.mimeType,
    required this.id,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final String mimeType;
  final String id;

  String get dataUri => 'data:$mimeType;base64,${base64Encode(bytes)}';
  String get dimensionsLabel => '$width × $height px';
}

class QrBackgroundAsset {
  const QrBackgroundAsset({
    required this.bytes,
    required this.width,
    required this.height,
    required this.mimeType,
    required this.id,
    this.label = 'Custom',
    this.assetPath,
  });

  final Uint8List bytes;
  final int width;
  final int height;
  final String mimeType;
  final String id;
  final String label;
  final String? assetPath;

  String get dataUri => 'data:$mimeType;base64,${base64Encode(bytes)}';
}

enum BatchStatus { pending, generating, done, error }

class BatchItem {
  BatchItem({
    required this.id,
    this.content = '',
    this.status = BatchStatus.pending,
    this.pngBytes,
  });

  final String id;
  String content;
  BatchStatus status;
  Uint8List? pngBytes;
}

class QrConfig {
  const QrConfig({
    this.mode = QrInputMode.single,
    this.content = 'QR Studio by lns.dv',
    this.wifi = const WifiData(),
    this.vcard = const VCardData(),
    this.event = const EventData(),
    this.size = 400,
    this.padding = 2,
    this.foreground = const Color(0xFF0D0D0D),
    this.gradientEnd = const Color(0xFF6366F1),
    this.gradientType = QrGradientType.none,
    this.background = const Color(0xFFFFFFFF),
    this.transparent = false,
    this.bgMode = QrBgMode.image,
    this.dotType = QrDotType.rounded,
    this.eyeType = QrEyeType.extraRounded,
    this.pupilType = QrPupilType.dot,
    this.errorLevel = QrErrorLevel.medium,
    this.logo,
    this.logoSize = 0.30,
    this.logoMargin = 4,
    this.logoBorderStyle = QrLogoBorderStyle.brutal,
    this.logoBorderWidth = 3.0,
    this.logoBorderRadius = 0.22,
    this.logoBorderColor = const Color(0xFF0D0D0D),
    this.logoBgColor = const Color(0xFFFFFFFF),
    this.logoOffsetX = 0.0,
    this.logoOffsetY = 0.0,
    this.backgroundImage,
    this.bgAssetPathMemo,
    this.bgImageOpacity = 1.0,
    this.bgImageScrim = 0.08,
    this.bgImageDarkScrim = false,
    this.bgImageCard = false,
    this.textStudio = const QrTextStudioConfig(),
    this.showInfo = false,
    this.frameStyle = QrFrameStyle.brutal,
    this.frameLabel = 'SCAN ME',
    this.exportFormat = QrExportFormat.png,
    this.exportScale = 2,
  });

  final QrInputMode mode;
  final String content;
  final WifiData wifi;
  final VCardData vcard;
  final EventData event;
  final int size;
  final int padding;
  final Color foreground;
  final Color gradientEnd;
  final QrGradientType gradientType;
  final Color background;
  final bool transparent;
  final QrBgMode bgMode;
  final QrDotType dotType;
  final QrEyeType eyeType;
  final QrPupilType pupilType;
  final QrErrorLevel errorLevel;
  final QrLogoAsset? logo;
  final double logoSize;
  final int logoMargin;
  final QrLogoBorderStyle logoBorderStyle;
  final double logoBorderWidth;
  final double logoBorderRadius;
  final Color logoBorderColor;
  final Color logoBgColor;
  final double logoOffsetX;
  final double logoOffsetY;
  final QrBackgroundAsset? backgroundImage;
  final String? bgAssetPathMemo;
  final double bgImageOpacity;
  final double bgImageScrim;
  final bool bgImageDarkScrim;
  final bool bgImageCard;
  final QrTextStudioConfig textStudio;
  final bool showInfo;
  final QrFrameStyle frameStyle;
  final String frameLabel;
  final QrExportFormat exportFormat;
  final int exportScale;

  QrConfig copyWith({
    QrInputMode? mode,
    String? content,
    WifiData? wifi,
    VCardData? vcard,
    EventData? event,
    int? size,
    int? padding,
    Color? foreground,
    Color? gradientEnd,
    QrGradientType? gradientType,
    Color? background,
    bool? transparent,
    QrBgMode? bgMode,
    QrDotType? dotType,
    QrEyeType? eyeType,
    QrPupilType? pupilType,
    QrErrorLevel? errorLevel,
    QrLogoAsset? logo,
    bool clearLogo = false,
    double? logoSize,
    int? logoMargin,
    QrLogoBorderStyle? logoBorderStyle,
    double? logoBorderWidth,
    double? logoBorderRadius,
    Color? logoBorderColor,
    Color? logoBgColor,
    double? logoOffsetX,
    double? logoOffsetY,
    QrBackgroundAsset? backgroundImage,
    bool clearBackgroundImage = false,
    String? bgAssetPathMemo,
    double? bgImageOpacity,
    double? bgImageScrim,
    bool? bgImageDarkScrim,
    bool? bgImageCard,
    QrTextStudioConfig? textStudio,
    bool? showInfo,
    QrFrameStyle? frameStyle,
    String? frameLabel,
    QrExportFormat? exportFormat,
    int? exportScale,
  }) {
    final nextMode = bgMode ?? this.bgMode;
    return QrConfig(
      mode: mode ?? this.mode,
      content: content ?? this.content,
      wifi: wifi ?? this.wifi,
      vcard: vcard ?? this.vcard,
      event: event ?? this.event,
      size: size ?? this.size,
      padding: padding ?? this.padding,
      foreground: foreground ?? this.foreground,
      gradientEnd: gradientEnd ?? this.gradientEnd,
      gradientType: gradientType ?? this.gradientType,
      background: background ?? this.background,
      transparent: transparent ?? (nextMode == QrBgMode.transparent),
      bgMode: nextMode,
      dotType: dotType ?? this.dotType,
      eyeType: eyeType ?? this.eyeType,
      pupilType: pupilType ?? this.pupilType,
      errorLevel: errorLevel ?? this.errorLevel,
      logo: clearLogo ? null : (logo ?? this.logo),
      logoSize: logoSize ?? this.logoSize,
      logoMargin: logoMargin ?? this.logoMargin,
      logoBorderStyle: logoBorderStyle ?? this.logoBorderStyle,
      logoBorderWidth: logoBorderWidth ?? this.logoBorderWidth,
      logoBorderRadius: logoBorderRadius ?? this.logoBorderRadius,
      logoBorderColor: logoBorderColor ?? this.logoBorderColor,
      logoBgColor: logoBgColor ?? this.logoBgColor,
      logoOffsetX: logoOffsetX ?? this.logoOffsetX,
      logoOffsetY: logoOffsetY ?? this.logoOffsetY,
      backgroundImage: clearBackgroundImage ? null : (backgroundImage ?? this.backgroundImage),
      bgAssetPathMemo: clearBackgroundImage ? null : (bgAssetPathMemo ?? backgroundImage?.assetPath ?? this.bgAssetPathMemo),
      bgImageOpacity: bgImageOpacity ?? this.bgImageOpacity,
      bgImageScrim: bgImageScrim ?? this.bgImageScrim,
      bgImageDarkScrim: bgImageDarkScrim ?? this.bgImageDarkScrim,
      bgImageCard: bgImageCard ?? this.bgImageCard,
      textStudio: textStudio ?? this.textStudio,
      showInfo: showInfo ?? this.showInfo,
      frameStyle: frameStyle ?? this.frameStyle,
      frameLabel: frameLabel ?? this.frameLabel,
      exportFormat: exportFormat ?? this.exportFormat,
      exportScale: exportScale ?? this.exportScale,
    );
  }

  String resolvePayload({String? batchOverride}) {
    switch (mode) {
      case QrInputMode.single:
        return content;
      case QrInputMode.wifi:
        return wifi.toPayload();
      case QrInputMode.vcard:
        return vcard.toPayload();
      case QrInputMode.event:
        return event.toPayload();
      case QrInputMode.batch:
        return batchOverride ?? '';
    }
  }

  bool get hasExtendedChars {
    for (final unit in resolvePayload().codeUnits) {
      if (unit > 127) return true;
    }
    return false;
  }

  List<String> get infoTexts {
    final entries = <String>[];
    String fmtDate(DateTime? dt, bool allDay) {
      if (dt == null) return '';
      String p(int n) => n.toString().padLeft(2, '0');
      final date = '${dt.year}-${p(dt.month)}-${p(dt.day)}';
      return allDay ? date : '$date ${p(dt.hour)}:${p(dt.minute)}';
    }

    switch (mode) {
      case QrInputMode.wifi:
        if (wifi.ssid.trim().isNotEmpty) entries.add('Network: ${wifi.ssid.trim()}');
        if (wifi.isSecured && wifi.password.isNotEmpty) entries.add('Password: ${wifi.password}');
        if (wifi.isHidden) entries.add('Hidden network');
      case QrInputMode.vcard:
        final full = '${vcard.firstName} ${vcard.lastName}'.trim();
        if (full.isNotEmpty) entries.add(full);
        if (vcard.organization.isNotEmpty) entries.add(vcard.organization);
        if (vcard.email.isNotEmpty) entries.add(vcard.email);
        if (vcard.phone.isNotEmpty) entries.add(vcard.phone);
      case QrInputMode.event:
        if (event.title.trim().isNotEmpty) entries.add(event.title.trim());
        final s = fmtDate(event.start, event.allDay);
        if (s.isNotEmpty) entries.add(s);
        if (event.location.isNotEmpty) entries.add(event.location);
      case QrInputMode.single:
        if (content.trim().isNotEmpty) entries.add(content.trim());
      case QrInputMode.batch:
        break;
    }
    return entries;
  }

  Map<String, dynamic> toHistoryJson() => {
        'mode': mode.name,
        'content': content,
        'dotType': dotType.name,
        'eyeType': eyeType.name,
        'pupilType': pupilType.name,
        'foreground': foreground.toARGB32(),
        'gradientEnd': gradientEnd.toARGB32(),
        'gradientType': gradientType.name,
        'background': background.toARGB32(),
        'transparent': transparent,
        'bgMode': bgMode.name,
        'errorLevel': errorLevel.name,
        'size': size,
        'padding': padding,
        'showInfo': showInfo,
        'frameStyle': frameStyle.name,
        'frameLabel': frameLabel,
        'topStyle': textStudio.top.toJson(),
        'bottomStyle': textStudio.bottom.toJson(),
        'bgAssetPath': backgroundImage?.assetPath,
        'bgImageOpacity': bgImageOpacity,
        'bgImageScrim': bgImageScrim,
        'bgImageDarkScrim': bgImageDarkScrim,
        'bgImageCard': bgImageCard,
        'wifiSsid': wifi.ssid,
        'wifiPassword': wifi.password,
        'wifiSecurity': wifi.security.name,
        'wifiHidden': wifi.isHidden,
        'vcFirst': vcard.firstName,
        'vcLast': vcard.lastName,
        'vcOrg': vcard.organization,
        'vcTitle': vcard.title,
        'vcEmail': vcard.email,
        'vcPhone': vcard.phone,
        'vcWeb': vcard.website,
        'vcAddr': vcard.address,
        'evTitle': event.title,
        'evLoc': event.location,
        'evNotes': event.notes,
        'evAllDay': event.allDay,
        'evStart': event.start?.toIso8601String(),
        'evEnd': event.end?.toIso8601String(),
      };

  static QrConfig fromHistoryJson(Map<String, dynamic> j) {
    T byName<T extends Enum>(List<T> values, String? name, T fallback) {
      if (name == null) return fallback;
      for (final v in values) {
        if (v.name == name) return v;
      }
      return fallback;
    }

    return QrConfig(
      mode: byName(QrInputMode.values, j['mode'] as String?, QrInputMode.single),
      content: (j['content'] as String?) ?? '',
      dotType: byName(QrDotType.values, j['dotType'] as String?, QrDotType.rounded),
      eyeType: byName(QrEyeType.values, j['eyeType'] as String?, QrEyeType.extraRounded),
      pupilType: byName(QrPupilType.values, j['pupilType'] as String?, QrPupilType.dot),
      foreground: Color((j['foreground'] as int?) ?? 0xFF0D0D0D),
      gradientEnd: Color((j['gradientEnd'] as int?) ?? 0xFF6366F1),
      gradientType: byName(QrGradientType.values, j['gradientType'] as String?, QrGradientType.none),
      background: Color((j['background'] as int?) ?? 0xFFFFFFFF),
      transparent: (j['transparent'] as bool?) ?? false,
      bgMode: byName(QrBgMode.values, j['bgMode'] as String?, QrBgMode.color),
      errorLevel: byName(QrErrorLevel.values, j['errorLevel'] as String?, QrErrorLevel.medium),
      size: (j['size'] as int?) ?? 400,
      padding: (j['padding'] as int?) ?? 2,
      showInfo: (j['showInfo'] as bool?) ?? false,
      frameStyle: byName(QrFrameStyle.values, j['frameStyle'] as String?, QrFrameStyle.none),
      frameLabel: (j['frameLabel'] as String?) ?? 'SCAN ME',
      textStudio: QrTextStudioConfig(
        top: QrTextLineStyle.fromJson(
          j['topStyle'] as Map<String, dynamic>?,
          fallback: QrTextLineStyle(
            text: (j['topText'] as String?) ?? '',
            font: QrTextFont.outfit,
            fontSize: 20,
            pillStyle: QrTextPillStyle.brutal,
            offset: 10,
          ),
        ),
        bottom: QrTextLineStyle.fromJson(
          j['bottomStyle'] as Map<String, dynamic>?,
          fallback: QrTextLineStyle(
            text: (j['bottomText'] as String?) ?? '',
            font: QrTextFont.outfit,
            fontSize: 22,
            pillStyle: QrTextPillStyle.brutal,
            offset: 10,
          ),
        ),
      ),
      bgAssetPathMemo: j['bgAssetPath'] as String?,
      bgImageOpacity: (j['bgImageOpacity'] as num?)?.toDouble() ?? 1.0,
      bgImageScrim: (j['bgImageScrim'] as num?)?.toDouble() ?? 0.08,
      bgImageDarkScrim: (j['bgImageDarkScrim'] as bool?) ?? false,
      bgImageCard: (j['bgImageCard'] as bool?) ?? false,
      wifi: WifiData(
        ssid: (j['wifiSsid'] as String?) ?? '',
        password: (j['wifiPassword'] as String?) ?? '',
        security: byName(WifiSecurityType.values, j['wifiSecurity'] as String?, WifiSecurityType.nopass),
        isHidden: (j['wifiHidden'] as bool?) ?? false,
      ),
      vcard: VCardData(
        firstName: (j['vcFirst'] as String?) ?? '',
        lastName: (j['vcLast'] as String?) ?? '',
        organization: (j['vcOrg'] as String?) ?? '',
        title: (j['vcTitle'] as String?) ?? '',
        email: (j['vcEmail'] as String?) ?? '',
        phone: (j['vcPhone'] as String?) ?? '',
        website: (j['vcWeb'] as String?) ?? '',
        address: (j['vcAddr'] as String?) ?? '',
      ),
      event: EventData(
        title: (j['evTitle'] as String?) ?? '',
        location: (j['evLoc'] as String?) ?? '',
        notes: (j['evNotes'] as String?) ?? '',
        allDay: (j['evAllDay'] as bool?) ?? false,
        start: j['evStart'] != null ? DateTime.tryParse(j['evStart'] as String) : null,
        end: j['evEnd'] != null ? DateTime.tryParse(j['evEnd'] as String) : null,
      ),
    );
  }
}

class SavedQrItem {
  const SavedQrItem({
    required this.id,
    required this.label,
    required this.savedAt,
    required this.config,
  });

  final String id;
  final String label;
  final DateTime savedAt;
  final QrConfig config;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'savedAt': savedAt.toIso8601String(),
        'config': config.toHistoryJson(),
      };

  static SavedQrItem? fromJson(Map<String, dynamic> j) {
    final id = j['id'] as String?;
    final cfg = j['config'] as Map<String, dynamic>?;
    if (id == null || cfg == null) return null;
    return SavedQrItem(
      id: id,
      label: (j['label'] as String?) ?? 'QR Code',
      savedAt: DateTime.tryParse((j['savedAt'] as String?) ?? '') ?? DateTime.now(),
      config: QrConfig.fromHistoryJson(cfg),
    );
  }
}
