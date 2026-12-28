import 'package:flutter/material.dart';

enum AppLanguage {
  en('en', 'English', 'EN', TextDirection.ltr),
  ar('ar', 'العربية', 'AR', TextDirection.rtl),
  fr('fr', 'Français', 'FR', TextDirection.ltr);

  const AppLanguage(this.code, this.nativeName, this.shortCode, this.direction);
  final String code;
  final String nativeName;
  final String shortCode;
  final TextDirection direction;
}

class AppStrings {
  const AppStrings(this.lang);
  final AppLanguage lang;

  String _pick(String en, String ar, String fr) => switch (lang) {
        AppLanguage.en => en,
        AppLanguage.ar => ar,
        AppLanguage.fr => fr,
      };

  // Global / Header
  String get appTag => _pick('Free · Offline', 'مجاني · أوفلاين', 'Gratuit · Hors-ligne');
  String get solo => _pick('Solo', 'فردي', 'Solo');
  String get batch => _pick('Batch', 'دفعة', 'Lot');
  String get export => _pick('Export', 'تصدير', 'Exporter');
  String get copy => _pick('Copy', 'نسخ', 'Copier');
  String get save => _pick('Save', 'حفظ', 'Sauvegarder');
  String get history => _pick('History', 'السجل', 'Historique');
  String get settings => _pick('Settings', 'الإعدادات', 'Paramètres');
  String get actions => _pick('Actions', 'إجراءات', 'Actions');
  String get reset => _pick('Reset', 'إعادة ضبط', 'Réinitialiser');
  String get undo => _pick('Undo', 'تراجع', 'Annuler');
  String get redo => _pick('Redo', 'إعادة', 'Rétablir');
  String get cancel => _pick('Cancel', 'إلغاء', 'Annuler');
  String get apply => _pick('Apply', 'تطبيق', 'Appliquer');
  String get clear => _pick('Clear', 'مسح', 'Effacer');
  String get close => _pick('Close', 'إغلاق', 'Fermer');
  String get load => _pick('Load', 'تحميل', 'Charger');
  String get change => _pick('Change', 'تغيير', 'Changer');
  String get upload => _pick('Upload', 'رفع', 'Importer');
  String get remove => _pick('Remove', 'حذف', 'Supprimer');
  String get done => _pick('Done', 'تم', 'Terminé');
  String get replaySplash => _pick('Replay splash', 'إعادة شاشة البداية', 'Rejouer intro');

  // Tabs (Mobile)
  String get tabContent => _pick('Content', 'المحتوى', 'Contenu');
  String get tabStyle => _pick('Style', 'التصميم', 'Style');
  String get tabStudio => _pick('Studio', 'ستوديو', 'Studio');
  String get tabExport => _pick('Export', 'تصدير', 'Export');

  // Accordion Section Titles
  String get secContent => _pick('Content', 'المحتوى', 'Contenu');
  String get secPresets => _pick('Presets', 'قوالب جاهزة', 'Préréglages');
  String get secShapes => _pick('Shapes', 'الأشكال', 'Formes');
  String get secBackground => _pick('Background', 'الخلفية', 'Arrière-plan');
  String get secLogo => _pick('Logo & Border', 'الشعار والحدود', 'Logo et bordure');
  String get secTextStudio => _pick('Text Studio', 'استوديو النص', 'Studio texte');
  String get secColors => _pick('Colors & Frame', 'الألوان والإطار', 'Couleurs et cadre');
  String get secOutput => _pick('Output', 'الإخراج', 'Sortie');

  // Subheaders
  String get dots => _pick('Dots', 'النقاط', 'Points');
  String get eyes => _pick('Eyes', 'العيون', 'Yeux');
  String get pupils => _pick('Pupils', 'البؤبؤ', 'Pupilles');
  String get socialTemplates => _pick('Social & Quick', 'التواصل وقوالب', 'Réseaux & Modèles');
  String get color => _pick('Color', 'لون', 'Couleur');
  String get image => _pick('Image', 'صورة', 'Image');
  String get transparent => _pick('Transparent', 'شفاف', 'Transparent');
  String get foreground => _pick('Foreground', 'الأمامية', 'Premier plan');
  String get backgroundColor => _pick('Background', 'الخلفية', 'Fond');
  String get gradient => _pick('Gradient', 'تدرج', 'Dégradé');
  String get gradientEnd => _pick('Gradient end', 'نهاية التدرج', 'Fin dégradé');
  String get frame => _pick('Frame', 'إطار', 'Cadre');
  String get frameLabel => _pick('Frame label', 'نص الإطار', 'Texte du cadre');
  String get infoFooter => _pick('Info footer', 'معلومات أسفل', 'Infos en bas');
  String get uploadBg => _pick('Upload background', 'رفع خلفية', 'Importer fond');
  String get uploadLogo => _pick('Upload logo', 'رفع شعار', 'Importer logo');
  String get logoSize => _pick('Logo size', 'حجم الشعار', 'Taille logo');
  String get logoMargin => _pick('Logo margin', 'هامش الشعار', 'Marge logo');
  String get logoBorder => _pick('Logo border', 'حدود الشعار', 'Bordure logo');
  String get borderWidth => _pick('Border width', 'سمك الحد', 'Épaisseur');
  String get borderRadius => _pick('Corner radius', 'استدارة الحواف', 'Arrondi');
  String get borderColor => _pick('Border color', 'لون الحد', 'Couleur bordure');
  String get logoBg => _pick('Badge fill', 'لون الخلفية', 'Fond badge');
  String get opacity => _pick('Opacity', 'الشفافية', 'Opacité');
  String get overlay => _pick('Veil', 'طبقة تفتيح/تغميق', 'Voile');
  String get lightVeil => _pick('Light veil', 'فاتح', 'Voile clair');
  String get darkVeil => _pick('Dark veil', 'داكن', 'Voile sombre');
  String get safeCard => _pick('Backing card', 'بطاقة أمان', 'Carte support');

  // Text Studio
  String get topText => _pick('Top text', 'نص علوي', 'Texte haut');
  String get bottomText => _pick('Bottom text', 'نص سفلي', 'Texte bas');
  String get font => _pick('Font', 'الخط', 'Police');
  String get fontSize => _pick('Size', 'الحجم', 'Taille');
  String get letterSpacing => _pick('Spacing', 'تباعد', 'Espacement');
  String get textOffset => _pick('Distance', 'المسافة', 'Distance');
  String get textColor => _pick('Text color', 'لون النص', 'Couleur texte');
  String get pillStyle => _pick('Label box', 'خلفية النص', 'Boîte texte');
  String get align => _pick('Align', 'محاذاة', 'Alignement');
  String get bold => _pick('Bold', 'عريض', 'Gras');
  String get italic => _pick('Italic', 'مائل', 'Italique');

  // Output / Diagnostics
  String get errorCorrection => _pick('Error correction', 'تصحيح الخطأ', 'Correction erreur');
  String get baseSize => _pick('Size', 'المقاس', 'Taille');
  String get padding => _pick('Padding', 'الهامش', 'Marge');
  String get resolution => _pick('Resolution', 'الدقة', 'Résolution');
  String get format => _pick('Format', 'الصيغة', 'Format');
  String get version => _pick('Version', 'الإصدار', 'Version');
  String get modules => _pick('Modules', 'وحدات', 'Modules');
  String get payload => _pick('Payload', 'الحجم', 'Poids');
  String get contrast => _pick('Contrast', 'التباين', 'Contraste');

  // Modes / Fields
  String get wifiSsid => _pick('Network (SSID)', 'اسم الشبكة', 'Réseau (SSID)');
  String get password => _pick('Password', 'كلمة المرور', 'Mot de passe');
  String get security => _pick('Security', 'الأمان', 'Sécurité');
  String get hiddenNet => _pick('Hidden network', 'شبكة مخفية', 'Réseau masqué');
  String get firstName => _pick('First name', 'الاسم', 'Prénom');
  String get lastName => _pick('Last name', 'اللقب', 'Nom');
  String get org => _pick('Organisation', 'المؤسسة', 'Organisation');
  String get jobTitle => _pick('Title', 'المنصب', 'Poste');
  String get email => _pick('Email', 'البريد', 'E-mail');
  String get phone => _pick('Phone', 'الهاتف', 'Téléphone');
  String get website => _pick('Website', 'الموقع', 'Site web');
  String get address => _pick('Address', 'العنوان', 'Adresse');
  String get eventTitle => _pick('Title', 'العنوان', 'Titre');
  String get location => _pick('Location', 'المكان', 'Lieu');
  String get allDay => _pick('All day', 'طوال اليوم', 'Toute la journée');
  String get notes => _pick('Notes', 'ملاحظات', 'Notes');
  String get start => _pick('Start', 'البداية', 'Début');
  String get end => _pick('End', 'النهاية', 'Fin');

  // Batch
  String get addItem => _pick('Add', 'إضافة', 'Ajouter');
  String get pasteList => _pick('Paste list', 'لصق قائمة', 'Coller liste');
  String get uploadTxt => _pick('Upload .txt', 'رفع ملف', 'Importer .txt');
  String get downloadZip => _pick('Download ZIP', 'تحميل ZIP', 'Télécharger ZIP');

  // Settings
  String get language => _pick('Language', 'اللغة', 'Langue');
  String get theme => _pick('Theme', 'المظهر', 'Thème');
  String get light => _pick('Light', 'فاتح', 'Clair');
  String get dark => _pick('Dark', 'داكن', 'Sombre');
  String get emptyHistory => _pick('No saved codes yet', 'لا توجد رموز محفوظة', 'Aucun code enregistré');
  String get savedQr => _pick('Saved QR codes', 'الرموز المحفوظة', 'QR enregistrés');
  String get tapFullscreen => _pick('Fullscreen', 'ملء الشاشة', 'Plein écran');
  String get tapToSkip => _pick('Tap to skip', 'اضغط للتخطي', 'Appuyer pour passer');
  String get subtitle => _pick('Pro Studio', 'استوديو احترافي', 'Studio Pro');
}
