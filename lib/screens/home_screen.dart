import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/exporter.dart';
import '../core/i18n.dart';
import '../core/qr_engine.dart';
import '../core/storage.dart';
import '../models/qr_models.dart';
import '../theme/neo_theme.dart';
import '../widgets/color_picker_dialog.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/qr_canvas.dart';
import '../widgets/qr_swatch_painter.dart';
import 'canvas_editor_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.isDark,
    required this.language,
    required this.onDarkChanged,
    required this.onLanguageChanged,
    required this.onReplaySplash,
  });

  final bool isDark;
  final AppLanguage language;
  final ValueChanged<bool> onDarkChanged;
  final ValueChanged<AppLanguage> onLanguageChanged;
  final VoidCallback onReplaySplash;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  QrConfig _config = const QrConfig();
  ui.Image? _logoImage;
  ui.Image? _bgImage;

  // Collapsible pro studio state
  final Set<String> _openSections = {'content', 'presets', 'shapes', 'bg', 'logo', 'text', 'colors', 'output'};
  bool _actionsOpen = false;
  int _editingTextSlot = 1; // 0 = Top, 1 = Bottom

  // Undo / Redo
  final List<QrConfig> _undoStack = [];
  final List<QrConfig> _redoStack = [];
  DateTime _lastUndoPush = DateTime.fromMillisecondsSinceEpoch(0);

  // Batch mode
  final List<BatchItem> _batchItems = [
    BatchItem(id: 'b1', content: 'https://instagram.com/lns.dev'),
    BatchItem(id: 'b2', content: 'WIFI:T:WPA;S:Studio;P:12345678;;'),
  ];
  int _batchIndex = 0;
  bool _batchBusy = false;

  // History
  List<SavedQrItem> _history = [];

  // Mobile bottom tab
  int _mobileTab = 0;
  bool _exporting = false;
  bool _showWifiPassword = false;

  // URL validator
  Timer? _urlTimer;
  Timer? _saveTimer;
  bool? _urlValid;
  String _urlMessage = '';

  // Controllers
  late final TextEditingController _contentCtrl;
  late final TextEditingController _ssidCtrl;
  late final TextEditingController _wifiPassCtrl;
  late final TextEditingController _vcFirstCtrl;
  late final TextEditingController _vcLastCtrl;
  late final TextEditingController _vcOrgCtrl;
  late final TextEditingController _vcTitleCtrl;
  late final TextEditingController _vcEmailCtrl;
  late final TextEditingController _vcPhoneCtrl;
  late final TextEditingController _vcWebCtrl;
  late final TextEditingController _vcAddrCtrl;
  late final TextEditingController _evTitleCtrl;
  late final TextEditingController _evLocCtrl;
  late final TextEditingController _evNotesCtrl;
  late final TextEditingController _frameLabelCtrl;
  late final TextEditingController _topTextCtrl;
  late final TextEditingController _bottomTextCtrl;

  // Toast
  String? _toastText;
  Color _toastColor = NeoColors.accent;
  VoidCallback? _toastUndo;
  Timer? _toastTimer;

  // Matrix cache
  QrMatrixData? _cachedMatrix;
  String _cachedKey = '';

  AppStrings get s => AppStrings(widget.language);

  @override
  void initState() {
    super.initState();
    _contentCtrl = TextEditingController(text: _config.content);
    _ssidCtrl = TextEditingController();
    _wifiPassCtrl = TextEditingController();
    _vcFirstCtrl = TextEditingController();
    _vcLastCtrl = TextEditingController();
    _vcOrgCtrl = TextEditingController();
    _vcTitleCtrl = TextEditingController();
    _vcEmailCtrl = TextEditingController();
    _vcPhoneCtrl = TextEditingController();
    _vcWebCtrl = TextEditingController();
    _vcAddrCtrl = TextEditingController();
    _evTitleCtrl = TextEditingController();
    _evLocCtrl = TextEditingController();
    _evNotesCtrl = TextEditingController();
    _frameLabelCtrl = TextEditingController(text: _config.frameLabel);
    _topTextCtrl = TextEditingController(text: _config.textStudio.top.text);
    _bottomTextCtrl = TextEditingController(text: _config.textStudio.bottom.text);
    _queueUrlCheck(_config.content);
    _loadPersisted();
    _preloadDefaultBackground();
  }

  Future<void> _preloadDefaultBackground() async {
    if (_config.bgMode != QrBgMode.image || _config.backgroundImage != null) return;
    await _selectBuiltInBg(kBuiltInBackgrounds.first, showFeedback: false, pushUndo: false);
  }

  Future<void> _loadPersisted() async {
    final last = await QrStorage.loadLastContent();
    final history = await QrStorage.loadHistory();
    if (!mounted) return;
    setState(() {
      _history = history;
      if (last != null && last.isNotEmpty) {
        _config = _config.copyWith(content: last);
        _contentCtrl.text = last;
        _queueUrlCheck(last);
      }
    });
  }

  @override
  void dispose() {
    _urlTimer?.cancel();
    _saveTimer?.cancel();
    _toastTimer?.cancel();
    _logoImage?.dispose();
    _bgImage?.dispose();
    for (final c in [
      _contentCtrl, _ssidCtrl, _wifiPassCtrl, _vcFirstCtrl, _vcLastCtrl,
      _vcOrgCtrl, _vcTitleCtrl, _vcEmailCtrl, _vcPhoneCtrl, _vcWebCtrl,
      _vcAddrCtrl, _evTitleCtrl, _evLocCtrl, _evNotesCtrl, _frameLabelCtrl,
      _topTextCtrl, _bottomTextCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _toggleSection(String key) {
    setState(() {
      if (_openSections.contains(key)) {
        _openSections.remove(key);
      } else {
        _openSections.add(key);
      }
    });
  }

  void _showToast(String text, {Color bg = NeoColors.lime, VoidCallback? onUndo}) {
    _toastTimer?.cancel();
    setState(() {
      _toastText = text;
      _toastColor = bg;
      _toastUndo = onUndo;
    });
    _toastTimer = Timer(Duration(seconds: onUndo != null ? 4 : 2), () {
      if (mounted) setState(() => _toastText = null);
    });
  }

  void _pushUndo({bool throttle = true}) {
    final now = DateTime.now();
    if (!throttle || now.difference(_lastUndoPush).inMilliseconds > 550) {
      _undoStack.add(_config);
      if (_undoStack.length > 80) _undoStack.removeAt(0);
      _redoStack.clear();
    }
    _lastUndoPush = now;
  }

  void _update(QrConfig next, {bool recordUndo = true, bool throttleUndo = true}) {
    if (recordUndo) _pushUndo(throttle: throttleUndo);
    setState(() => _config = next);
  }

  void _syncControllers(QrConfig c) {
    _contentCtrl.text = c.content;
    _ssidCtrl.text = c.wifi.ssid;
    _wifiPassCtrl.text = c.wifi.password;
    _vcFirstCtrl.text = c.vcard.firstName;
    _vcLastCtrl.text = c.vcard.lastName;
    _vcOrgCtrl.text = c.vcard.organization;
    _vcTitleCtrl.text = c.vcard.title;
    _vcEmailCtrl.text = c.vcard.email;
    _vcPhoneCtrl.text = c.vcard.phone;
    _vcWebCtrl.text = c.vcard.website;
    _vcAddrCtrl.text = c.vcard.address;
    _evTitleCtrl.text = c.event.title;
    _evLocCtrl.text = c.event.location;
    _evNotesCtrl.text = c.event.notes;
    _frameLabelCtrl.text = c.frameLabel;
    _topTextCtrl.text = c.textStudio.top.text;
    _bottomTextCtrl.text = c.textStudio.bottom.text;
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(_config);
    final prev = _undoStack.removeLast();
    setState(() {
      _config = prev;
      _syncControllers(prev);
      _lastUndoPush = DateTime.fromMillisecondsSinceEpoch(0);
    });
    _queueUrlCheck(prev.content);
    _showToast(s.undo, bg: NeoColors.cyan);
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(_config);
    final next = _redoStack.removeLast();
    setState(() {
      _config = next;
      _syncControllers(next);
      _lastUndoPush = DateTime.fromMillisecondsSinceEpoch(0);
    });
    _queueUrlCheck(next.content);
    _showToast(s.redo, bg: NeoColors.cyan);
  }

  void _queueUrlCheck(String value) {
    _urlTimer?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty || !RegExp(r'^https?://.+', caseSensitive: false).hasMatch(trimmed)) {
      _urlValid = null;
      _urlMessage = '';
      return;
    }
    _urlTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final uri = Uri.tryParse(trimmed);
      final valid = uri != null && uri.hasScheme && uri.host.contains('.');
      setState(() {
        _urlValid = valid;
        _urlMessage = valid ? 'Valid URL' : 'Invalid URL';
      });
    });
  }

  void _persistContentSoon(String value) {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 350), () => QrStorage.saveLastContent(value));
  }

  String get _activePayload {
    if (_config.mode == QrInputMode.batch) {
      if (_batchItems.isEmpty) return '';
      return _batchItems[_batchIndex.clamp(0, _batchItems.length - 1)].content;
    }
    return _config.resolvePayload();
  }

  QrMatrixData? get _matrix {
    final key = '${_config.errorLevel.code}\n$_activePayload';
    if (_cachedKey != key) {
      _cachedKey = key;
      _cachedMatrix = QrEngine.buildMatrix(_activePayload, _config.errorLevel);
    }
    return _cachedMatrix;
  }

  int? get _activePresetIndex {
    final fg = ColorUtils.toHex(_config.foreground);
    final bg = ColorUtils.toHex(_config.background);
    for (var i = 0; i < kQrPresets.length; i++) {
      final p = kQrPresets[i];
      if (p.dotType == _config.dotType &&
          p.eyeType == _config.eyeType &&
          p.pupilType == _config.pupilType &&
          ColorUtils.toHex(p.foreground) == fg &&
          ColorUtils.toHex(p.background) == bg &&
          p.gradientType == _config.gradientType) {
        return i;
      }
    }
    return null;
  }

  void _applyPreset(QrPreset p) {
    _update(
      _config.copyWith(
        dotType: p.dotType,
        eyeType: p.eyeType,
        pupilType: p.pupilType,
        foreground: p.foreground,
        background: p.background,
        bgMode: _config.bgMode == QrBgMode.image ? QrBgMode.image : QrBgMode.color,
        transparent: false,
        gradientType: p.gradientType,
        gradientEnd: p.gradientEnd ?? _config.gradientEnd,
      ),
      throttleUndo: false,
    );
  }

  Future<void> _pickLogo() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final decoded = await QrEngine.decodeLogo(bytes);
      if (decoded == null || !mounted) return;
      final ext = (file.extension ?? 'png').toLowerCase();
      final mime = ext == 'jpg' || ext == 'jpeg'
          ? 'image/jpeg'
          : (ext == 'webp' ? 'image/webp' : 'image/png');
      _logoImage?.dispose();
      setState(() {
        _logoImage = decoded;
        _config = _config.copyWith(
          logo: QrLogoAsset(
            bytes: bytes,
            width: decoded.width,
            height: decoded.height,
            mimeType: mime,
            id: DateTime.now().microsecondsSinceEpoch.toString(),
          ),
          errorLevel: _config.errorLevel == QrErrorLevel.low ? QrErrorLevel.high : _config.errorLevel,
        );
      });
      _showToast('Logo ${decoded.width}×${decoded.height}');
    } catch (_) {}
  }

  Future<void> _selectBuiltInBg(
    BuiltInBackground preset, {
    bool showFeedback = true,
    bool pushUndo = true,
  }) async {
    try {
      final data = await rootBundle.load(preset.assetPath);
      final bytes = data.buffer.asUint8List();
      final decoded = await QrEngine.decodeLogo(bytes);
      if (decoded == null || !mounted) return;
      if (pushUndo) _pushUndo(throttle: false);
      _bgImage?.dispose();
      setState(() {
        _bgImage = decoded;
        _config = _config.copyWith(
          bgMode: QrBgMode.image,
          transparent: false,
          backgroundImage: QrBackgroundAsset(
            bytes: bytes,
            width: decoded.width,
            height: decoded.height,
            mimeType: 'image/png',
            id: preset.id,
            label: preset.label,
            assetPath: preset.assetPath,
          ),
          bgAssetPathMemo: preset.assetPath,
          foreground: preset.suggestedInk,
          gradientType: QrGradientType.none,
          bgImageOpacity: 1.0,
          bgImageScrim: preset.isDark ? 0.08 : 0.06,
          bgImageDarkScrim: preset.isDark,
        );
      });
      if (showFeedback) _showToast(preset.label);
    } catch (_) {}
  }

  Future<void> _restoreSavedBgAsset(String? assetPath) async {
    if (assetPath == null) {
      _bgImage?.dispose();
      if (mounted) setState(() => _bgImage = null);
      return;
    }
    try {
      final data = await rootBundle.load(assetPath);
      final bytes = data.buffer.asUint8List();
      final decoded = await QrEngine.decodeLogo(bytes);
      if (decoded == null || !mounted) return;
      final preset = kBuiltInBackgrounds.where((b) => b.assetPath == assetPath).firstOrNull;
      _bgImage?.dispose();
      setState(() {
        _bgImage = decoded;
        _config = _config.copyWith(
          backgroundImage: QrBackgroundAsset(
            bytes: bytes,
            width: decoded.width,
            height: decoded.height,
            mimeType: 'image/png',
            id: preset?.id ?? assetPath,
            label: preset?.label ?? 'Backdrop',
            assetPath: assetPath,
          ),
        );
      });
    } catch (_) {}
  }

  Future<void> _pickCustomBg() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.image);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final decoded = await QrEngine.decodeLogo(bytes);
      if (decoded == null || !mounted) return;
      final ext = (file.extension ?? 'png').toLowerCase();
      final mime = ext == 'jpg' || ext == 'jpeg'
          ? 'image/jpeg'
          : (ext == 'webp' ? 'image/webp' : 'image/png');
      _pushUndo(throttle: false);
      _bgImage?.dispose();
      setState(() {
        _bgImage = decoded;
        _config = _config.copyWith(
          bgMode: QrBgMode.image,
          transparent: false,
          backgroundImage: QrBackgroundAsset(
            bytes: bytes,
            width: decoded.width,
            height: decoded.height,
            mimeType: mime,
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            label: file.name,
          ),
          bgImageOpacity: 0.92,
          bgImageScrim: 0.25,
          bgImageCard: true,
        );
      });
      _showToast(file.name);
    } catch (_) {}
  }

  Future<void> _exportCurrent() async {
    final matrix = _matrix;
    if (matrix == null || _exporting) return;
    setState(() => _exporting = true);
    try {
      final ok = await QrExporter.exportQr(
        matrix: matrix,
        config: _config,
        infoTexts: _config.infoTexts,
        logoImage: _logoImage,
        bgImage: _bgImage,
      );
      _showToast(ok ? '${_config.exportFormat.label} exported' : 'Export failed', bg: ok ? NeoColors.lime : NeoColors.danger);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _copyCurrent() async {
    final matrix = _matrix;
    if (matrix == null) return;
    final kind = await QrExporter.copyQr(
      matrix: matrix,
      config: _config,
      infoTexts: _config.infoTexts,
      logoImage: _logoImage,
      bgImage: _bgImage,
    );
    _showToast(kind != null ? 'Copied (${kind.toUpperCase()})' : 'Unavailable', bg: kind != null ? NeoColors.cyan : NeoColors.peach);
  }

  Future<void> _saveToHistory() async {
    final payload = _activePayload.trim();
    if (payload.isEmpty) return;
    final label = payload.length > 30 ? '${payload.substring(0, 30)}…' : payload;
    final item = SavedQrItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      label: label,
      savedAt: DateTime.now(),
      config: _config,
    );
    final next = [item, ..._history].take(40).toList();
    setState(() => _history = next);
    await QrStorage.saveHistory(next);
    _showToast(s.save, bg: NeoColors.accent);
  }

  Future<void> _pickBatchListFile() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.custom, allowedExtensions: ['txt', 'csv']);
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final lines = utf8.decode(bytes, allowMalformed: true).split(RegExp(r'\r?\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
      if (lines.isEmpty) return;
      setState(() {
        for (final line in lines) {
          _batchItems.add(BatchItem(id: '${DateTime.now().microsecondsSinceEpoch}_${_batchItems.length}', content: line));
        }
      });
      _showToast('+${lines.length}');
    } catch (_) {}
  }

  Future<void> _openPasteBatchDialog() async {
    final ctrl = TextEditingController();
    final added = await showDialog<List<String>>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: NeoCard(
            color: NeoColors.canvas,
            shadow: NeoMetrics.shadowLg,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.pasteList, style: NeoText.heading(17)),
                const SizedBox(height: 10),
                NeoTextField(controller: ctrl, hint: 'https://a.com\nhttps://b.com', maxLines: 6, minLines: 4, mono: true),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: NeoButton(label: s.cancel, onPressed: () => Navigator.pop(context))),
                    const SizedBox(width: 8),
                    Expanded(
                      child: NeoButton.primary(
                        label: s.addItem,
                        onPressed: () {
                          Navigator.pop(context, ctrl.text.split(RegExp(r'\r?\n')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList());
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
    ctrl.dispose();
    if (added != null && added.isNotEmpty) {
      setState(() {
        for (final l in added) {
          _batchItems.add(BatchItem(id: '${DateTime.now().microsecondsSinceEpoch}_${_batchItems.length}', content: l));
        }
      });
      _showToast('+${added.length}');
    }
  }

  Future<void> _generateBatchZip() async {
    if (_batchBusy || _batchItems.isEmpty) return;
    setState(() => _batchBusy = true);
    try {
      final ok = await QrExporter.exportBatchZip(
        items: _batchItems,
        config: _config,
        logoImage: _logoImage,
        bgImage: _bgImage,
        onProgress: () {
          if (mounted) setState(() {});
        },
      );
      _showToast(ok ? 'ZIP exported' : 'No valid items', bg: ok ? NeoColors.lime : NeoColors.peach);
    } finally {
      if (mounted) setState(() => _batchBusy = false);
    }
  }

  Future<void> _pickEventDate({required bool isStart}) async {
    final init = (isStart ? _config.event.start : _config.event.end) ?? DateTime.now();
    final date = await showDatePicker(context: context, initialDate: init, firstDate: DateTime(2000), lastDate: DateTime(2100));
    if (date == null || !mounted) return;
    var res = DateTime(date.year, date.month, date.day);
    if (!_config.event.allDay) {
      final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(init));
      res = DateTime(date.year, date.month, date.day, t?.hour ?? 9, t?.minute ?? 0);
    }
    _update(_config.copyWith(event: isStart ? _config.event.copyWith(start: res) : _config.event.copyWith(end: res)), throttleUndo: false);
  }

  void _openFullscreenQr() {
    final matrix = _matrix;
    if (matrix == null) return;
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: s.close,
      barrierColor: Colors.black.withValues(alpha: 0.78),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, _, _) {
        final maxSide = (MediaQuery.sizeOf(ctx).shortestSide * 0.78).clamp(220.0, 520.0);
        return Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(18),
              decoration: NeoDecoration.card(
                color: NeoColors.canvas,
                borderWidth: 3,
                radius: NeoMetrics.radiusLg,
                shadow: NeoMetrics.shadowLg,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _buildCompactContrastPill(),
                      const SizedBox(width: 14),
                      NeoButton(
                        icon: Icons.close,
                        padding: const EdgeInsets.all(7),
                        tooltip: s.close,
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxSide, maxHeight: maxSide * 1.35),
                    child: QrLiveCanvas(
                      matrix: matrix,
                      config: _config,
                      infoTexts: _config.infoTexts,
                      emptyMessage: '—',
                      logoImage: _logoImage,
                      bgImage: _bgImage,
                      maxDimension: maxSide,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NeoButton.primary(
                        icon: Icons.download,
                        label: '${s.export} ${_config.exportFormat.label}',
                        onPressed: () {
                          Navigator.pop(ctx);
                          _exportCurrent();
                        },
                      ),
                      const SizedBox(width: 10),
                      NeoButton(
                        icon: Icons.copy,
                        label: s.copy,
                        onPressed: () {
                          Navigator.pop(ctx);
                          _copyCurrent();
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  void _openSettingsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(18),
        decoration: NeoDecoration.card(
          color: NeoColors.canvas,
          borderWidth: NeoMetrics.borderThick,
          radius: NeoMetrics.radiusLg,
          shadow: NeoMetrics.shadowLg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.tune, size: 22),
                const SizedBox(width: 8),
                Expanded(child: Text(s.settings, style: NeoText.heading(19))),
                NeoButton(icon: Icons.close, padding: const EdgeInsets.all(7), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: 16),
            NeoSubLabel(s.language),
            const SizedBox(height: 6),
            NeoSegmented(
              items: AppLanguage.values.map((l) => l.nativeName).toList(),
              selected: AppLanguage.values.indexOf(widget.language),
              activeColor: NeoColors.accent,
              onChanged: (i) {
                widget.onLanguageChanged(AppLanguage.values[i]);
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 14),
            NeoSubLabel(s.theme),
            const SizedBox(height: 6),
            NeoSegmented(
              items: [s.light, s.dark],
              selected: widget.isDark ? 1 : 0,
              activeColor: NeoColors.cyan,
              onChanged: (i) {
                widget.onDarkChanged(i == 1);
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 16),
            NeoButton.primary(
              icon: Icons.bookmark_outlined,
              label: '${s.savedQr} (${_history.length})',
              expand: true,
              onPressed: () {
                Navigator.pop(ctx);
                _openHistorySheet();
              },
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'by lns.dev',
                style: NeoText.mono(11, color: NeoColors.textMuted.withValues(alpha: 0.72)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openHistorySheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.72),
          margin: const EdgeInsets.all(14),
          padding: const EdgeInsets.all(16),
          decoration: NeoDecoration.card(
            color: NeoColors.canvas,
            borderWidth: NeoMetrics.borderThick,
            radius: NeoMetrics.radiusLg,
            shadow: NeoMetrics.shadowLg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.history, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(s.history, style: NeoText.heading(19))),
                  NeoButton(icon: Icons.close, padding: const EdgeInsets.all(7), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: 12),
              if (_history.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: Text(s.emptyHistory, style: NeoText.body(14, color: NeoColors.textMuted))),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _history.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final item = _history[i];
                      final payload = item.config.resolvePayload();
                      final m = QrEngine.buildMatrix(payload, item.config.errorLevel);
                      final d = item.savedAt;
                      String pad2(int n) => n.toString().padLeft(2, '0');
                      final stamp = '${d.year}-${pad2(d.month)}-${pad2(d.day)}  ${pad2(d.hour)}:${pad2(d.minute)}';
                      final bgAsset = item.config.bgAssetPathMemo;
                      return NeoCard(
                        padding: const EdgeInsets.all(10),
                        shadow: const Offset(2.5, 2.5),
                        child: Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: item.config.transparent ? NeoColors.checkerA : item.config.background,
                                borderRadius: BorderRadius.circular(7),
                                border: Border.all(color: NeoColors.border, width: 2),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (item.config.bgMode == QrBgMode.image && bgAsset != null)
                                    Opacity(
                                      opacity: item.config.bgImageOpacity.clamp(0.2, 1.0),
                                      child: Image.asset(bgAsset, fit: BoxFit.cover),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: m == null
                                        ? const Icon(Icons.qr_code_2)
                                        : CustomPaint(painter: _MiniQrPainter(matrix: m, config: item.config)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NeoText.body(13.5, weight: FontWeight.w700)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${item.config.dotType.label} · ${item.config.frameStyle.label} · ${item.config.errorLevel.code}',
                                    style: NeoText.mono(10.5, color: NeoColors.textMuted),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(stamp, style: NeoText.mono(10, color: NeoColors.textMuted.withValues(alpha: 0.78))),
                                ],
                              ),
                            ),
                            NeoButton(
                              label: s.load,
                              background: NeoColors.accent,
                              fontSize: 12,
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                              onPressed: () {
                                _pushUndo(throttle: false);
                                setState(() {
                                  _config = item.config;
                                  _syncControllers(item.config);
                                });
                                _restoreSavedBgAsset(item.config.bgAssetPathMemo);
                                Navigator.pop(ctx);
                                _showToast(s.load);
                              },
                            ),
                            IconButton(
                              icon: Icon(Icons.delete_outline, size: 19, color: NeoColors.ink),
                              onPressed: () async {
                                final next = [..._history]..removeAt(i);
                                setState(() => _history = next);
                                setModalState(() {});
                                await QrStorage.saveHistory(next);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final matrix = _matrix;
    final isWide = MediaQuery.sizeOf(context).width >= 940;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true): _undo,
        const SingleActivator(LogicalKeyboardKey.keyZ, control: true, shift: true): _redo,
        const SingleActivator(LogicalKeyboardKey.keyY, control: true): _redo,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: NeoColors.canvas,
          body: Stack(
            children: [
              SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(isWide),
                    Expanded(
                      child: isWide ? _buildDesktopSplit(matrix) : _buildMobileLayout(matrix),
                    ),
                  ],
                ),
              ),
              if (_toastText != null)
                Positioned(
                  bottom: 18,
                  left: 16,
                  right: 16,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
                      decoration: NeoDecoration.card(color: _toastColor, borderWidth: 2.5, radius: 99, shadow: const Offset(3, 3)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_toastText!, style: NeoText.body(13, weight: FontWeight.w700, color: ColorUtils.foregroundOn(_toastColor))),
                          if (_toastUndo != null) ...[
                            const SizedBox(width: 10),
                            GestureDetector(
                              onTap: () {
                                _toastUndo?.call();
                                setState(() => _toastText = null);
                              },
                              child: Text(s.undo, style: NeoText.body(12, weight: FontWeight.w700, color: NeoColors.onAccent)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openTouchCanvas() async {
    final matrix = _matrix;
    if (matrix == null) return;
    final res = await Navigator.of(context).push<CanvasEditorResult>(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, _, _) => CanvasEditorScreen(
          initialConfig: _config,
          matrix: matrix,
          initialLogo: _logoImage,
          initialBg: _bgImage,
        ),
        transitionsBuilder: (_, anim, _, child) {
          final c = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: c,
            child: ScaleTransition(scale: Tween<double>(begin: 0.94, end: 1.0).animate(c), child: child),
          );
        },
      ),
    );
    if (res == null || !mounted) return;
    _pushUndo(throttle: false);
    setState(() {
      _config = res.config;
      _logoImage = res.logoImage;
      _bgImage = res.bgImage;
      _syncControllers(res.config);
    });
    _showToast('Canvas updated', bg: NeoColors.lime);
  }

  Widget _buildExportDimensionPill() {
    final geo = QrEngine.computeExportGeometry(
      config: _config,
      baseSize: (_config.size * _config.exportScale).toDouble(),
      infoTexts: _config.infoTexts,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: NeoColors.surfaceMuted,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: NeoColors.border, width: 1.6),
      ),
      child: Text(
        '${geo.width.round()} × ${geo.height.round()} px',
        style: NeoText.mono(10, weight: FontWeight.w700, color: NeoColors.textMuted),
      ),
    );
  }

  Widget _buildTopBar(bool isWide) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: isWide ? 22 : 12, vertical: 9),
      decoration: BoxDecoration(
        color: NeoColors.canvas,
        border: Border(bottom: BorderSide(color: NeoColors.border, width: NeoMetrics.borderThick)),
      ),
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 34,
                height: 34,
                child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.contain),
              ),
              const SizedBox(width: 8),
              Text('QR Studio', style: NeoText.display(isWide ? 20 : 17).copyWith(height: 1.0)),
            ],
          ),
          const Spacer(),
          // Direct-Manipulation Touch Canvas Studio button
          NeoButton(
            icon: Icons.pan_tool_alt_outlined,
            label: isWide ? 'Canvas' : null,
            background: NeoColors.lime,
            padding: EdgeInsets.symmetric(horizontal: isWide ? 10 : 7, vertical: 7),
            tooltip: 'Interactive Canvas Editor',
            onPressed: _matrix != null ? _openTouchCanvas : null,
          ),
          const SizedBox(width: 5),
          NeoButton(icon: Icons.undo, padding: const EdgeInsets.all(7), tooltip: s.undo, onPressed: _undoStack.isNotEmpty ? _undo : null),
          const SizedBox(width: 5),
          NeoButton(icon: Icons.redo, padding: const EdgeInsets.all(7), tooltip: s.redo, onPressed: _redoStack.isNotEmpty ? _redo : null),
          const SizedBox(width: 5),
          NeoButton(
            icon: Icons.tune,
            padding: const EdgeInsets.all(7),
            tooltip: s.settings,
            onPressed: _openSettingsSheet,
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopSplit(QrMatrixData? matrix) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 420,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 20, 14, 40),
            child: _buildPreviewStage(matrix, maxDim: 330),
          ),
        ),
        Container(width: NeoMetrics.borderThick, color: NeoColors.border),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 20, 22, 60),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 740),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _buildStudioAccordions(),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout(QrMatrixData? matrix) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: NeoColors.surfaceMuted,
            border: Border(bottom: BorderSide(color: NeoColors.border, width: 2.5)),
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 126,
                    child: QrLiveCanvas(
                      matrix: matrix,
                      config: _config,
                      infoTexts: _config.infoTexts,
                      emptyMessage: '—',
                      logoImage: _logoImage,
                      bgImage: _bgImage,
                      maxDimension: 124,
                      onTap: _openFullscreenQr,
                    ),
                  ),
                  if (matrix != null) ...[
                    const SizedBox(height: 5),
                    _buildExportDimensionPill(),
                  ],
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildCompactContrastPill(),
                    const SizedBox(height: 8),
                    NeoButton.primary(
                      label: _exporting ? '…' : '${s.export} ${_config.exportFormat.label}',
                      icon: Icons.download,
                      expand: true,
                      fontSize: 13,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                      onPressed: matrix != null && !_exporting ? _exportCurrent : null,
                    ),
                    const SizedBox(height: 7),
                    // Collapsible action drawer button
                    NeoButton(
                      icon: _actionsOpen ? Icons.keyboard_arrow_up : Icons.more_horiz,
                      label: s.actions,
                      fontSize: 12,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                      onPressed: () => setState(() => _actionsOpen = !_actionsOpen),
                    ),
                    AnimatedSize(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      child: _actionsOpen
                          ? Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Row(
                                children: [
                                  Expanded(child: NeoButton(icon: Icons.copy, padding: const EdgeInsets.all(7), tooltip: s.copy, onPressed: matrix != null ? _copyCurrent : null)),
                                  const SizedBox(width: 5),
                                  Expanded(child: NeoButton(icon: Icons.bookmark_add_outlined, padding: const EdgeInsets.all(7), tooltip: s.save, onPressed: matrix != null ? _saveToHistory : null)),
                                  const SizedBox(width: 5),
                                  Expanded(child: NeoButton(icon: Icons.history, padding: const EdgeInsets.all(7), tooltip: s.history, onPressed: _openHistorySheet)),
                                ],
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: NeoSegmented(
            items: [s.tabContent, s.tabStyle, s.tabStudio, s.tabExport],
            selected: _mobileTab,
            compact: true,
            onChanged: (i) => setState(() => _mobileTab = i),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 54),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOut,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(anim),
                  child: child,
                ),
              ),
              child: Column(
                key: ValueKey('tab_$_mobileTab'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: switch (_mobileTab) {
                  0 => [_buildContentAccordion()],
                  1 => [
                      _buildPresetsAccordion(),
                      const SizedBox(height: 10),
                      _buildShapesAccordion(),
                    ],
                  2 => [
                      _buildBackgroundAccordion(),
                      const SizedBox(height: 10),
                      _buildLogoAccordion(),
                      const SizedBox(height: 10),
                      _buildTextStudioAccordion(),
                    ],
                  _ => [
                      _buildQuickFormatBar(),
                      const SizedBox(height: 10),
                      _buildDiagnosticsGrid(matrix),
                      const SizedBox(height: 10),
                      _buildColorsFrameAccordion(),
                      const SizedBox(height: 10),
                      _buildOutputAccordion(),
                    ],
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildStudioAccordions() => [
        _buildContentAccordion(),
        const SizedBox(height: 12),
        _buildPresetsAccordion(),
        const SizedBox(height: 12),
        _buildShapesAccordion(),
        const SizedBox(height: 12),
        _buildBackgroundAccordion(),
        const SizedBox(height: 12),
        _buildLogoAccordion(),
        const SizedBox(height: 12),
        _buildTextStudioAccordion(),
        const SizedBox(height: 12),
        _buildColorsFrameAccordion(),
        const SizedBox(height: 12),
        _buildOutputAccordion(),
      ];

  Widget _buildPreviewStage(QrMatrixData? matrix, {double maxDim = 330}) {
    final isBatch = _config.mode == QrInputMode.batch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: QrLiveCanvas(
            matrix: matrix,
            config: _config,
            infoTexts: _config.infoTexts,
            emptyMessage: '—',
            logoImage: _logoImage,
            bgImage: _bgImage,
            maxDimension: maxDim,
            onTap: _openFullscreenQr,
          ),
        ),
        if (matrix != null) ...[
          const SizedBox(height: 8),
          Center(child: _buildExportDimensionPill()),
        ],
        if (isBatch && _batchItems.isNotEmpty) ...[
          const SizedBox(height: 12),
          NeoCard(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            color: NeoColors.surfaceMuted,
            child: Row(
              children: [
                NeoButton(icon: Icons.chevron_left, padding: const EdgeInsets.all(6), onPressed: _batchIndex > 0 ? () => setState(() => _batchIndex--) : null),
                Expanded(child: Text('${_batchIndex + 1} / ${_batchItems.length}', textAlign: TextAlign.center, style: NeoText.mono(13, weight: FontWeight.w700))),
                NeoButton(icon: Icons.chevron_right, padding: const EdgeInsets.all(6), onPressed: _batchIndex < _batchItems.length - 1 ? () => setState(() => _batchIndex++) : null),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _buildDiagnosticsGrid(matrix),
        const SizedBox(height: 14),
        if (!isBatch) ...[
          NeoSegmented(
            items: QrExportFormat.values.map((e) => e.label).toList(),
            selected: QrExportFormat.values.indexOf(_config.exportFormat),
            activeColor: NeoColors.cyan,
            onChanged: (i) => _update(_config.copyWith(exportFormat: QrExportFormat.values[i]), recordUndo: false),
          ),
          const SizedBox(height: 10),
          NeoButton.primary(
            label: _exporting ? '…' : '${s.export} ${_config.exportFormat.label}',
            icon: Icons.download,
            expand: true,
            shadow: NeoMetrics.shadowMd,
            onPressed: matrix != null && !_exporting ? _exportCurrent : null,
          ),
          const SizedBox(height: 8),
          // Collapsible quick actions drawer
          NeoButton(
            icon: _actionsOpen ? Icons.keyboard_arrow_up : Icons.apps,
            label: s.actions,
            expand: true,
            background: NeoColors.surfaceMuted,
            onPressed: () => setState(() => _actionsOpen = !_actionsOpen),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _actionsOpen
                ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Expanded(child: NeoButton(icon: Icons.copy, label: s.copy, fontSize: 12, padding: const EdgeInsets.symmetric(vertical: 9), onPressed: matrix != null ? _copyCurrent : null)),
                        const SizedBox(width: 7),
                        Expanded(child: NeoButton(icon: Icons.bookmark_add_outlined, label: s.save, fontSize: 12, padding: const EdgeInsets.symmetric(vertical: 9), onPressed: matrix != null ? _saveToHistory : null)),
                        const SizedBox(width: 7),
                        Expanded(child: NeoButton(icon: Icons.history, label: '${_history.length}', fontSize: 12, padding: const EdgeInsets.symmetric(vertical: 9), onPressed: _openHistorySheet)),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ] else ...[
          NeoButton.primary(
            label: _batchBusy ? '…' : s.downloadZip,
            icon: Icons.folder_zip_outlined,
            expand: true,
            shadow: NeoMetrics.shadowMd,
            onPressed: !_batchBusy && _batchItems.isNotEmpty ? _generateBatchZip : null,
          ),
        ],
      ],
    );
  }

  Widget _buildCompactContrastPill() {
    final isTransp = _config.bgMode == QrBgMode.transparent || _config.transparent;
    if (isTransp) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: NeoColors.cyan, borderRadius: BorderRadius.circular(5), border: Border.all(color: NeoColors.border, width: 1.8)),
        child: Text(s.transparent, style: NeoText.mono(10.5, weight: FontWeight.w700, color: NeoColors.onAccent)),
      );
    }
    final ratio = ColorUtils.contrastRatio(_config.foreground, _config.background);
    final good = ratio >= 4.5;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: good ? NeoColors.lime : NeoColors.peach, borderRadius: BorderRadius.circular(5), border: Border.all(color: NeoColors.border, width: 1.8)),
      child: Text('${ColorUtils.formatContrast(ratio)}:1 ${good ? 'OK' : 'LOW'}', style: NeoText.mono(10.5, weight: FontWeight.w700, color: NeoColors.onAccent)),
    );
  }

  Widget _buildDiagnosticsGrid(QrMatrixData? matrix) {
    final isTransp = _config.bgMode == QrBgMode.transparent || _config.transparent;
    final contrast = isTransp ? null : ColorUtils.contrastRatio(_config.foreground, _config.background);
    final good = contrast != null && contrast >= 4.5;
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        SizedBox(width: 78, child: NeoDiagTile(label: s.version, value: matrix != null ? 'v${matrix.version}' : '—')),
        SizedBox(width: 88, child: NeoDiagTile(label: s.modules, value: matrix != null ? '${matrix.count}×${matrix.count}' : '—')),
        SizedBox(width: 82, child: NeoDiagTile(label: 'ECC', value: '${_config.errorLevel.code} ${_config.errorLevel.share}')),
        SizedBox(width: 78, child: NeoDiagTile(label: s.payload, value: '${utf8.encode(_activePayload).length}B')),
        SizedBox(
          width: 96,
          child: NeoDiagTile(
            label: s.contrast,
            value: contrast != null ? '${ColorUtils.formatContrast(contrast)}:1' : 'Alpha',
            highlight: contrast == null ? NeoColors.cyan : (good ? NeoColors.lime : NeoColors.peach),
          ),
        ),
      ],
    );
  }

  // ── 1. CONTENT ACCORDION ────────────────────────────────────
  Widget _buildContentAccordion({bool forceOpen = false}) {
    final isBatch = _config.mode == QrInputMode.batch;
    const soloModes = [QrInputMode.single, QrInputMode.wifi, QrInputMode.vcard, QrInputMode.event];
    return NeoAccordion(
      title: s.secContent,
      icon: Icons.edit_note,
      badge: isBatch ? '${_batchItems.length}' : _config.mode.label,
      accent: isBatch ? NeoColors.pink : NeoColors.cyan,
      isExpanded: forceOpen || _openSections.contains('content'),
      onToggle: () => _toggleSection('content'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isBatch) ...[
            NeoSegmented(
              items: soloModes.map((m) => m.label).toList(),
              selected: soloModes.indexOf(_config.mode).clamp(0, 3),
              compact: true,
              onChanged: (i) {
                _update(_config.copyWith(mode: soloModes[i]), throttleUndo: false);
              },
            ),
            const SizedBox(height: 12),
          ],
          if (_config.mode == QrInputMode.single) ...[
            NeoTextField(
              controller: _contentCtrl,
              hint: 'https://…',
              maxLines: 3,
              minLines: 2,
              mono: true,
              onChanged: (v) {
                _update(_config.copyWith(content: v));
                _persistContentSoon(v);
                _queueUrlCheck(v);
              },
            ),
            if (_urlMessage.isNotEmpty) ...[
              const SizedBox(height: 7),
              NeoStatusBanner(
                text: _urlMessage,
                color: _urlValid == true ? NeoColors.lime : NeoColors.peach,
                icon: _urlValid == true ? Icons.check_circle_outline : Icons.warning_amber,
              ),
            ],
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: NeoTextField(
                  controller: _topTextCtrl,
                  label: s.topText,
                  hint: 'FOLLOW US',
                  onChanged: (v) => _update(_config.copyWith(textStudio: _config.textStudio.copyWith(top: _config.textStudio.top.copyWith(text: v)))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NeoTextField(
                  controller: _bottomTextCtrl,
                  label: s.bottomText,
                  hint: 'SCAN ME',
                  onChanged: (v) => _update(_config.copyWith(textStudio: _config.textStudio.copyWith(bottom: _config.textStudio.bottom.copyWith(text: v)))),
                ),
              ),
            ]),
          ] else if (_config.mode == QrInputMode.wifi) ...[
            NeoTextField(controller: _ssidCtrl, label: s.wifiSsid, hint: 'MyWiFi', onChanged: (v) => _update(_config.copyWith(wifi: _config.wifi.copyWith(ssid: v)))),
            const SizedBox(height: 10),
            NeoSubLabel(s.security),
            const SizedBox(height: 5),
            NeoSegmented(
              items: WifiSecurityType.values.map((e) => e.label).toList(),
              selected: WifiSecurityType.values.indexOf(_config.wifi.security),
              compact: true,
              onChanged: (i) => _update(_config.copyWith(wifi: _config.wifi.copyWith(security: WifiSecurityType.values[i])), throttleUndo: false),
            ),
            const SizedBox(height: 10),
            NeoTextField(
              controller: _wifiPassCtrl,
              label: s.password,
              enabled: _config.wifi.isSecured,
              obscureText: !_showWifiPassword,
              suffix: _config.wifi.isSecured
                  ? IconButton(icon: Icon(_showWifiPassword ? Icons.visibility_off : Icons.visibility, size: 18, color: NeoColors.ink), onPressed: () => setState(() => _showWifiPassword = !_showWifiPassword))
                  : null,
              onChanged: (v) => _update(_config.copyWith(wifi: _config.wifi.copyWith(password: v))),
            ),
            const SizedBox(height: 8),
            NeoSwitchRow(title: s.hiddenNet, value: _config.wifi.isHidden, onChanged: (v) => _update(_config.copyWith(wifi: _config.wifi.copyWith(isHidden: v)), throttleUndo: false)),
          ] else if (_config.mode == QrInputMode.vcard) ...[
            Row(children: [
              Expanded(child: NeoTextField(controller: _vcFirstCtrl, label: s.firstName, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(firstName: v))))),
              const SizedBox(width: 8),
              Expanded(child: NeoTextField(controller: _vcLastCtrl, label: s.lastName, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(lastName: v))))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: NeoTextField(controller: _vcOrgCtrl, label: s.org, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(organization: v))))),
              const SizedBox(width: 8),
              Expanded(child: NeoTextField(controller: _vcTitleCtrl, label: s.jobTitle, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(title: v))))),
            ]),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(child: NeoTextField(controller: _vcEmailCtrl, label: s.email, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(email: v))))),
              const SizedBox(width: 8),
              Expanded(child: NeoTextField(controller: _vcPhoneCtrl, label: s.phone, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(phone: v))))),
            ]),
            const SizedBox(height: 8),
            NeoTextField(controller: _vcWebCtrl, label: s.website, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(website: v)))),
            const SizedBox(height: 8),
            NeoTextField(controller: _vcAddrCtrl, label: s.address, onChanged: (v) => _update(_config.copyWith(vcard: _config.vcard.copyWith(address: v)))),
          ] else if (_config.mode == QrInputMode.event) ...[
            NeoTextField(controller: _evTitleCtrl, label: s.eventTitle, onChanged: (v) => _update(_config.copyWith(event: _config.event.copyWith(title: v)))),
            const SizedBox(height: 8),
            NeoTextField(controller: _evLocCtrl, label: s.location, onChanged: (v) => _update(_config.copyWith(event: _config.event.copyWith(location: v)))),
            const SizedBox(height: 6),
            NeoSwitchRow(title: s.allDay, value: _config.event.allDay, onChanged: (v) => _update(_config.copyWith(event: _config.event.copyWith(allDay: v)), throttleUndo: false)),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: NeoButton(icon: Icons.event, label: _config.event.start == null ? s.start : _fmtDate(_config.event.start!, _config.event.allDay), fontSize: 12, onPressed: () => _pickEventDate(isStart: true))),
              const SizedBox(width: 8),
              Expanded(child: NeoButton(icon: Icons.event_available, label: _config.event.end == null ? s.end : _fmtDate(_config.event.end!, _config.event.allDay), fontSize: 12, onPressed: () => _pickEventDate(isStart: false))),
            ]),
            const SizedBox(height: 8),
            NeoTextField(controller: _evNotesCtrl, label: s.notes, maxLines: 2, onChanged: (v) => _update(_config.copyWith(event: _config.event.copyWith(notes: v)))),
            if (_config.event.endsBeforeStart) ...[
              const SizedBox(height: 8),
              const NeoStatusBanner(text: 'End < Start', color: NeoColors.danger, icon: Icons.error_outline),
            ],
          ] else ...[
            ...List.generate(_batchItems.length, (i) {
              final item = _batchItems[i];
              return Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: i == _batchIndex ? NeoColors.accent.withValues(alpha: 0.28) : NeoColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
                    border: Border.all(color: NeoColors.border, width: 2),
                  ),
                  child: Row(
                    children: [
                      Text('${i + 1}', style: NeoText.mono(11.5, weight: FontWeight.w700)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          key: ValueKey(item.id),
                          initialValue: item.content,
                          style: NeoText.mono(12),
                          decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                          onTap: () => setState(() => _batchIndex = i),
                          onChanged: (v) {
                            item.content = v;
                            setState(() => _batchIndex = i);
                          },
                        ),
                      ),
                      if (item.pngBytes != null) SizedBox(width: 24, height: 24, child: Image.memory(item.pngBytes!)),
                      IconButton(icon: Icon(Icons.close, size: 17, color: NeoColors.ink), onPressed: () => setState(() => _batchItems.removeAt(i))),
                    ],
                  ),
                ),
              );
            }),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: [
                NeoButton(icon: Icons.add, label: s.addItem, fontSize: 12, onPressed: () => setState(() { _batchItems.add(BatchItem(id: '${DateTime.now().microsecondsSinceEpoch}', content: '')); _batchIndex = _batchItems.length - 1; })),
                NeoButton(icon: Icons.playlist_add, label: s.pasteList, fontSize: 12, onPressed: _openPasteBatchDialog),
                NeoButton(icon: Icons.upload_file, label: s.uploadTxt, fontSize: 12, onPressed: _pickBatchListFile),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _fmtDate(DateTime dt, bool allDay) {
    String p(int n) => n.toString().padLeft(2, '0');
    final d = '${dt.year}-${p(dt.month)}-${p(dt.day)}';
    return allDay ? d : '$d ${p(dt.hour)}:${p(dt.minute)}';
  }

  // ── 2. PRESETS ACCORDION (+ Direct QR Color & Dual-Color Gradient!) ──
  Widget _buildPresetsAccordion({bool forceOpen = false}) {
    final active = _activePresetIndex;
    return NeoAccordion(
      title: s.secPresets,
      icon: Icons.auto_awesome,
      badge: '${kQrPresets.length}',
      accent: NeoColors.violet,
      isExpanded: forceOpen || _openSections.contains('presets'),
      onToggle: () => _toggleSection('presets'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _swatchGrid(
            count: kQrPresets.length,
            builder: (i) {
              final p = kQrPresets[i];
              return QrSwatchTile(label: p.label, selected: active == i, paper: p.background, painter: PresetSwatchPainter(preset: p), onTap: () => _applyPreset(p));
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: NeoColorWell(
                  label: s.foreground,
                  color: _config.foreground,
                  onChanged: (c) => _update(_config.copyWith(foreground: c), throttleUndo: false),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: NeoColorWell(
                  label: s.gradientEnd,
                  color: _config.gradientEnd,
                  onChanged: (c) => _update(
                    _config.copyWith(
                      gradientEnd: c,
                      gradientType: _config.gradientType == QrGradientType.none
                          ? QrGradientType.diagonal
                          : _config.gradientType,
                    ),
                    throttleUndo: false,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          NeoSegmented(
            items: QrGradientType.values.map((g) => g.label).toList(),
            selected: QrGradientType.values.indexOf(_config.gradientType),
            compact: true,
            activeColor: NeoColors.lime,
            onChanged: (i) => _update(_config.copyWith(gradientType: QrGradientType.values[i]), throttleUndo: false),
          ),
        ],
      ),
    );
  }

  // ── 3. SHAPES ACCORDION (14 dots incl. Star & Heart, 8 eyes, 9 pupils!) ──
  Widget _buildShapesAccordion({bool forceOpen = false}) {
    final ink = _config.foreground;
    final paper = _config.bgMode == QrBgMode.transparent ? Colors.white : _config.background;
    return NeoAccordion(
      title: s.secShapes,
      icon: Icons.star_outline,
      badge: _config.dotType.label,
      accent: NeoColors.accent,
      isExpanded: forceOpen || _openSections.contains('shapes'),
      onToggle: () => _toggleSection('shapes'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeoSubLabel(s.dots, badge: '${QrDotType.values.length}'),
          const SizedBox(height: 7),
          _swatchGrid(
            count: QrDotType.values.length,
            builder: (i) {
              final d = QrDotType.values[i];
              return QrSwatchTile(label: d.label, selected: _config.dotType == d, paper: paper, painter: DotSwatchPainter(dotType: d, ink: ink), onTap: () => _update(_config.copyWith(dotType: d), throttleUndo: false));
            },
          ),
          const SizedBox(height: 14),
          NeoSubLabel(s.eyes, badge: '${QrEyeType.values.length}'),
          const SizedBox(height: 7),
          _swatchGrid(
            count: QrEyeType.values.length,
            builder: (i) {
              final e = QrEyeType.values[i];
              return QrSwatchTile(label: e.label, selected: _config.eyeType == e, paper: paper, painter: EyeSwatchPainter(eyeType: e, pupilType: _config.pupilType, ink: ink), onTap: () => _update(_config.copyWith(eyeType: e), throttleUndo: false));
            },
          ),
          const SizedBox(height: 14),
          NeoSubLabel(s.pupils, badge: '${QrPupilType.values.length}'),
          const SizedBox(height: 7),
          _swatchGrid(
            count: QrPupilType.values.length,
            builder: (i) {
              final p = QrPupilType.values[i];
              return QrSwatchTile(label: p.label, selected: _config.pupilType == p, paper: paper, painter: EyeSwatchPainter(eyeType: _config.eyeType, pupilType: p, ink: ink), onTap: () => _update(_config.copyWith(pupilType: p), throttleUndo: false));
            },
          ),
        ],
      ),
    );
  }

  // ── 4. BACKGROUND ACCORDION (Color / 12 Pro Images / Custom Upload / Transparent) ──
  Widget _buildBackgroundAccordion({bool forceOpen = false}) {
    final bg = _config.backgroundImage;
    return NeoAccordion(
      title: s.secBackground,
      icon: Icons.wallpaper,
      badge: _config.bgMode == QrBgMode.image && bg != null ? bg.label : _config.bgMode.label,
      accent: NeoColors.cyan,
      isExpanded: forceOpen || _openSections.contains('bg'),
      onToggle: () => _toggleSection('bg'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeoSegmented(
            items: [s.color, s.image, s.transparent],
            selected: QrBgMode.values.indexOf(_config.bgMode),
            activeColor: NeoColors.cyan,
            onChanged: (i) {
              final mode = QrBgMode.values[i];
              _update(_config.copyWith(bgMode: mode, transparent: mode == QrBgMode.transparent), throttleUndo: false);
            },
          ),
          const SizedBox(height: 12),
          if (_config.bgMode == QrBgMode.color)
            NeoColorWell(
              label: s.backgroundColor,
              color: _config.background,
              onChanged: (c) => _update(_config.copyWith(background: c, bgMode: QrBgMode.color, transparent: false), throttleUndo: false),
            )
          else if (_config.bgMode == QrBgMode.image) ...[
            Row(
              children: [
                Expanded(child: NeoButton(icon: Icons.upload_file, label: s.uploadBg, background: NeoColors.cyan, expand: true, fontSize: 12.5, onPressed: _pickCustomBg)),
                if (bg != null) ...[
                  const SizedBox(width: 7),
                  NeoButton(
                    icon: Icons.close,
                    background: NeoColors.danger,
                    padding: const EdgeInsets.all(9),
                    onPressed: () {
                      _bgImage?.dispose();
                      _update(_config.copyWith(clearBackgroundImage: true, bgMode: QrBgMode.color), throttleUndo: false);
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            LayoutBuilder(builder: (context, c) {
              final cols = c.maxWidth >= 500 ? 6 : (c.maxWidth >= 320 ? 4 : 3);
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 7, crossAxisSpacing: 7, childAspectRatio: 0.78),
                itemCount: kBuiltInBackgrounds.length,
                itemBuilder: (_, i) {
                  final item = kBuiltInBackgrounds[i];
                  final sel = bg?.assetPath == item.assetPath;
                  return GestureDetector(
                    onTap: () => _selectBuiltInBg(item),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: sel ? NeoColors.accent : NeoColors.surface,
                        borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
                        border: Border.all(color: NeoColors.border, width: sel ? 3 : 1.8),
                        boxShadow: sel ? [BoxShadow(color: NeoColors.shadow, offset: const Offset(2.5, 2.5))] : null,
                      ),
                      child: Column(
                        children: [
                          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: SizedBox(width: double.infinity, child: Image.asset(item.assetPath, fit: BoxFit.cover)))),
                          const SizedBox(height: 3),
                          Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NeoText.body(9.5, weight: sel ? FontWeight.w700 : FontWeight.w600, color: sel ? NeoColors.onAccent : NeoColors.ink)),
                        ],
                      ),
                    ),
                  );
                },
              );
            }),
            if (bg != null) ...[
              const SizedBox(height: 10),
              NeoSlider(label: s.opacity, value: _config.bgImageOpacity, min: 0.15, max: 1.0, divisions: 17, readout: '${(_config.bgImageOpacity * 100).round()}%', onChanged: (v) => _update(_config.copyWith(bgImageOpacity: v))),
              NeoSlider(label: s.overlay, value: _config.bgImageScrim, min: 0.0, max: 0.85, divisions: 17, readout: '${(_config.bgImageScrim * 100).round()}%', onChanged: (v) => _update(_config.copyWith(bgImageScrim: v))),
              const SizedBox(height: 4),
              NeoSegmented(
                items: [s.lightVeil, s.darkVeil],
                selected: _config.bgImageDarkScrim ? 1 : 0,
                compact: true,
                onChanged: (i) => _update(_config.copyWith(bgImageDarkScrim: i == 1), throttleUndo: false),
              ),
              const SizedBox(height: 8),
              NeoSwitchRow(title: s.safeCard, value: _config.bgImageCard, onChanged: (v) => _update(_config.copyWith(bgImageCard: v), throttleUndo: false)),
            ],
          ],
        ],
      ),
    );
  }

  // ── 5. LOGO & BORDER STUDIO ACCORDION ───────────────────────
  Widget _buildLogoAccordion({bool forceOpen = false}) {
    final logo = _config.logo;
    return NeoAccordion(
      title: s.secLogo,
      icon: Icons.verified_outlined,
      badge: logo != null ? _config.logoBorderStyle.label : null,
      accent: NeoColors.pink,
      isExpanded: forceOpen || _openSections.contains('logo'),
      onToggle: () => _toggleSection('logo'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (logo != null) ...[
                Container(
                  width: 44,
                  height: 44,
                  padding: const EdgeInsets.all(3),
                  decoration: NeoDecoration.card(color: _config.logoBgColor, radius: NeoMetrics.radiusSm, shadow: const Offset(2, 2)),
                  child: Image.memory(logo.bytes, fit: BoxFit.contain),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(child: NeoButton(icon: Icons.add_photo_alternate_outlined, label: logo == null ? s.uploadLogo : s.change, background: NeoColors.pink, expand: true, fontSize: 12.5, onPressed: _pickLogo)),
              if (logo != null) ...[
                const SizedBox(width: 7),
                NeoButton(
                  icon: Icons.close,
                  background: NeoColors.danger,
                  padding: const EdgeInsets.all(9),
                  onPressed: () {
                    _logoImage?.dispose();
                    _update(_config.copyWith(clearLogo: true), throttleUndo: false);
                  },
                ),
              ],
            ],
          ),
          if (logo != null) ...[
            const SizedBox(height: 12),
            NeoSlider(label: s.logoSize, value: _config.logoSize, min: 0.10, max: 0.50, divisions: 8, readout: '${(_config.logoSize * 100).round()}%', onChanged: (v) => _update(_config.copyWith(logoSize: v))),
            NeoNumberStepper(label: s.logoMargin, value: _config.logoMargin, min: 0, max: 20, unit: 'px', onChanged: (v) => _update(_config.copyWith(logoMargin: v), throttleUndo: false)),
            const SizedBox(height: 12),
            NeoSubLabel(s.logoBorder),
            const SizedBox(height: 6),
            NeoSegmented(
              items: QrLogoBorderStyle.values.map((e) => e.label).toList(),
              selected: QrLogoBorderStyle.values.indexOf(_config.logoBorderStyle),
              columns: 3,
              compact: true,
              activeColor: NeoColors.pink,
              onChanged: (i) => _update(_config.copyWith(logoBorderStyle: QrLogoBorderStyle.values[i]), throttleUndo: false),
            ),
            if (_config.logoBorderStyle != QrLogoBorderStyle.none) ...[
              const SizedBox(height: 10),
              NeoSlider(label: s.borderWidth, value: _config.logoBorderWidth, min: 1, max: 10, divisions: 9, readout: '${_config.logoBorderWidth.round()}px', onChanged: (v) => _update(_config.copyWith(logoBorderWidth: v))),
              if (_config.logoBorderStyle != QrLogoBorderStyle.circle && _config.logoBorderStyle != QrLogoBorderStyle.rounded)
                NeoSlider(label: s.borderRadius, value: _config.logoBorderRadius, min: 0, max: 0.5, divisions: 10, readout: '${(_config.logoBorderRadius * 100).round()}%', onChanged: (v) => _update(_config.copyWith(logoBorderRadius: v))),
              const SizedBox(height: 6),
              Row(children: [
                Expanded(child: NeoColorWell(label: s.borderColor, color: _config.logoBorderColor, onChanged: (c) => _update(_config.copyWith(logoBorderColor: c), throttleUndo: false))),
                const SizedBox(width: 8),
                Expanded(child: NeoColorWell(label: s.logoBg, color: _config.logoBgColor, onChanged: (c) => _update(_config.copyWith(logoBgColor: c), throttleUndo: false))),
              ]),
            ],
          ],
        ],
      ),
    );
  }

  // ── 6. TEXT STUDIO ACCORDION (Independent TOP / BOTTOM styles + 15 Fonts!) ──
  Widget _buildTextStudioAccordion({bool forceOpen = false}) {
    final ts = _config.textStudio;
    final isTop = _editingTextSlot == 0;
    final line = isTop ? ts.top : ts.bottom;
    final activeCtrl = isTop ? _topTextCtrl : _bottomTextCtrl;

    void setLine(QrTextLineStyle next, {bool throttle = true}) {
      _update(
        _config.copyWith(textStudio: isTop ? ts.copyWith(top: next) : ts.copyWith(bottom: next)),
        throttleUndo: throttle,
      );
    }

    return NeoAccordion(
      title: s.secTextStudio,
      icon: Icons.text_fields,
      badge: line.hasText ? line.font.label : null,
      accent: NeoColors.lime,
      isExpanded: forceOpen || _openSections.contains('text'),
      onToggle: () => _toggleSection('text'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeoSegmented(
            items: [s.topText, s.bottomText],
            selected: _editingTextSlot,
            activeColor: NeoColors.lime,
            onChanged: (i) => setState(() => _editingTextSlot = i),
          ),
          const SizedBox(height: 10),
          NeoTextField(
            controller: activeCtrl,
            label: isTop ? s.topText : s.bottomText,
            hint: isTop ? 'FOLLOW US' : 'SCAN ME',
            suffix: line.hasText
                ? IconButton(
                    icon: Icon(Icons.close, size: 16, color: NeoColors.ink),
                    onPressed: () {
                      activeCtrl.clear();
                      setLine(line.copyWith(text: ''), throttle: false);
                    },
                  )
                : null,
            onChanged: (v) => setLine(line.copyWith(text: v)),
          ),
          const SizedBox(height: 12),
          NeoSubLabel(s.font, badge: '${QrTextFont.values.length}'),
          const SizedBox(height: 6),
          NeoSegmented(
            items: QrTextFont.values.map((f) => f.label).toList(),
            selected: QrTextFont.values.indexOf(line.font),
            columns: 3,
            compact: true,
            activeColor: NeoColors.lime,
            onChanged: (i) => setLine(line.copyWith(font: QrTextFont.values[i]), throttle: false),
          ),
          const SizedBox(height: 10),
          NeoSubLabel(s.align),
          const SizedBox(height: 5),
          NeoSegmented(
            items: const ['Left', 'Center', 'Right'],
            selected: line.align == TextAlign.left ? 0 : (line.align == TextAlign.right ? 2 : 1),
            compact: true,
            activeColor: NeoColors.cyan,
            onChanged: (i) => setLine(
              line.copyWith(align: [TextAlign.left, TextAlign.center, TextAlign.right][i]),
              throttle: false,
            ),
          ),
          const SizedBox(height: 10),
          NeoSlider(label: s.fontSize, value: line.fontSize, min: 12, max: 44, divisions: 32, readout: '${line.fontSize.round()}px', onChanged: (v) => setLine(line.copyWith(fontSize: v))),
          NeoSlider(label: s.letterSpacing, value: line.letterSpacing, min: 0, max: 8, divisions: 16, readout: line.letterSpacing.toStringAsFixed(1), onChanged: (v) => setLine(line.copyWith(letterSpacing: v))),
          NeoSlider(label: s.textOffset, value: line.offset, min: 2, max: 36, divisions: 17, readout: '${line.offset.round()}px', onChanged: (v) => setLine(line.copyWith(offset: v))),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: NeoButton(
                label: s.bold,
                icon: Icons.format_bold,
                background: line.isBold ? NeoColors.accent : NeoColors.surfaceMuted,
                fontSize: 12,
                padding: const EdgeInsets.symmetric(vertical: 8),
                onPressed: () => setLine(line.copyWith(isBold: !line.isBold), throttle: false),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: NeoButton(
                label: s.italic,
                icon: Icons.format_italic,
                background: line.isItalic ? NeoColors.accent : NeoColors.surfaceMuted,
                fontSize: 12,
                padding: const EdgeInsets.symmetric(vertical: 8),
                onPressed: () => setLine(line.copyWith(isItalic: !line.isItalic), throttle: false),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          NeoSubLabel(s.pillStyle),
          const SizedBox(height: 5),
          NeoSegmented(
            items: QrTextPillStyle.values.map((p) => p.label).toList(),
            selected: QrTextPillStyle.values.indexOf(line.pillStyle),
            columns: 3,
            compact: true,
            activeColor: NeoColors.accent,
            onChanged: (i) => setLine(line.copyWith(pillStyle: QrTextPillStyle.values[i]), throttle: false),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: NeoColorWell(label: s.textColor, color: line.color, onChanged: (c) => setLine(line.copyWith(color: c), throttle: false))),
            const SizedBox(width: 8),
            Expanded(child: NeoColorWell(label: s.pillStyle, color: line.pillColor, enabled: line.pillStyle != QrTextPillStyle.none, onChanged: (c) => setLine(line.copyWith(pillColor: c), throttle: false))),
          ]),
        ],
      ),
    );
  }

  // ── 7. COLORS & FRAME ACCORDION ─────────────────────────────
  Widget _buildColorsFrameAccordion({bool forceOpen = false}) {
    return NeoAccordion(
      title: s.secColors,
      icon: Icons.palette_outlined,
      accent: NeoColors.peach,
      isExpanded: forceOpen || _openSections.contains('colors'),
      onToggle: () => _toggleSection('colors'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: NeoColorWell(label: s.foreground, color: _config.foreground, onChanged: (c) => _update(_config.copyWith(foreground: c), throttleUndo: false))),
            const SizedBox(width: 8),
            Expanded(child: NeoColorWell(label: s.gradientEnd, color: _config.gradientEnd, enabled: _config.gradientType != QrGradientType.none, onChanged: (c) => _update(_config.copyWith(gradientEnd: c), throttleUndo: false))),
          ]),
          const SizedBox(height: 10),
          NeoSubLabel(s.gradient),
          const SizedBox(height: 5),
          NeoSegmented(
            items: QrGradientType.values.map((g) => g.label).toList(),
            selected: QrGradientType.values.indexOf(_config.gradientType),
            compact: true,
            activeColor: NeoColors.lime,
            onChanged: (i) => _update(_config.copyWith(gradientType: QrGradientType.values[i]), throttleUndo: false),
          ),
          const SizedBox(height: 10),
          NeoSubLabel(s.frame, badge: '${QrFrameStyle.values.length}'),
          const SizedBox(height: 5),
          NeoSegmented(
            items: QrFrameStyle.values.map((f) => f.label).toList(),
            selected: QrFrameStyle.values.indexOf(_config.frameStyle),
            columns: 4,
            compact: true,
            activeColor: NeoColors.accent,
            onChanged: (i) => _update(_config.copyWith(frameStyle: QrFrameStyle.values[i]), throttleUndo: false),
          ),
          if (_config.frameStyle != QrFrameStyle.none) ...[
            const SizedBox(height: 8),
            NeoTextField(controller: _frameLabelCtrl, label: s.frameLabel, hint: 'SCAN ME', onChanged: (v) => _update(_config.copyWith(frameLabel: v))),
          ],
          const SizedBox(height: 8),
          NeoSwitchRow(title: s.infoFooter, value: _config.showInfo, onChanged: (v) => _update(_config.copyWith(showInfo: v), throttleUndo: false)),
        ],
      ),
    );
  }

  Widget _buildQuickFormatBar() {
    return NeoCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeoSubLabel(s.format),
          const SizedBox(height: 6),
          NeoSegmented(
            items: QrExportFormat.values.map((e) => e.label).toList(),
            selected: QrExportFormat.values.indexOf(_config.exportFormat),
            compact: true,
            activeColor: NeoColors.cyan,
            onChanged: (i) => _update(_config.copyWith(exportFormat: QrExportFormat.values[i]), recordUndo: false),
          ),
          const SizedBox(height: 8),
          NeoSubLabel(s.resolution),
          const SizedBox(height: 5),
          NeoSegmented(
            items: const ['1×', '2×', '4×'],
            selected: _config.exportScale == 1 ? 0 : (_config.exportScale == 4 ? 2 : 1),
            compact: true,
            activeColor: NeoColors.lime,
            onChanged: (i) => _update(_config.copyWith(exportScale: [1, 2, 4][i]), recordUndo: false),
          ),
        ],
      ),
    );
  }

  // ── 8. OUTPUT ACCORDION ─────────────────────────────────────
  Widget _buildOutputAccordion({bool forceOpen = false}) {
    return NeoAccordion(
      title: s.secOutput,
      icon: Icons.tune,
      badge: '${_config.exportFormat.label} · ${_config.exportScale}×',
      accent: NeoColors.lime,
      isExpanded: forceOpen || _openSections.contains('output'),
      onToggle: () => _toggleSection('output'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeoSubLabel(s.format),
          const SizedBox(height: 5),
          NeoSegmented(
            items: QrExportFormat.values.map((e) => e.label).toList(),
            selected: QrExportFormat.values.indexOf(_config.exportFormat),
            compact: true,
            activeColor: NeoColors.cyan,
            onChanged: (i) => _update(_config.copyWith(exportFormat: QrExportFormat.values[i]), recordUndo: false),
          ),
          const SizedBox(height: 10),
          NeoSubLabel(s.resolution),
          const SizedBox(height: 5),
          NeoSegmented(
            items: const ['1×', '2×', '4×'],
            selected: _config.exportScale == 1 ? 0 : (_config.exportScale == 4 ? 2 : 1),
            compact: true,
            activeColor: NeoColors.lime,
            onChanged: (i) => _update(_config.copyWith(exportScale: [1, 2, 4][i]), recordUndo: false),
          ),
          const SizedBox(height: 10),
          NeoSubLabel(s.errorCorrection),
          const SizedBox(height: 5),
          NeoSegmented(
            items: QrErrorLevel.values.map((e) => e.title).toList(),
            selected: QrErrorLevel.values.indexOf(_config.errorLevel),
            columns: 2,
            compact: true,
            onChanged: (i) => _update(_config.copyWith(errorLevel: QrErrorLevel.values[i]), throttleUndo: false),
          ),
          const SizedBox(height: 10),
          NeoNumberStepper(label: s.baseSize, value: _config.size, min: 100, max: 1024, step: 20, unit: 'px', onChanged: (v) => _update(_config.copyWith(size: v), throttleUndo: false)),
          const SizedBox(height: 8),
          NeoNumberStepper(label: s.padding, value: _config.padding, min: 0, max: 10, onChanged: (v) => _update(_config.copyWith(padding: v), throttleUndo: false)),
        ],
      ),
    );
  }

  Widget _swatchGrid({required int count, required Widget Function(int index) builder}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 560 ? 6 : (constraints.maxWidth >= 380 ? 5 : 4);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: cols, mainAxisSpacing: 7, crossAxisSpacing: 7, childAspectRatio: 0.78),
          itemCount: count,
          itemBuilder: (_, i) => builder(i),
        );
      },
    );
  }
}

class _MiniQrPainter extends CustomPainter {
  const _MiniQrPainter({required this.matrix, required this.config});
  final QrMatrixData matrix;
  final QrConfig config;

  @override
  void paint(Canvas canvas, Size size) {
    QrEngine.paintQr(
      canvas: canvas,
      data: matrix,
      config: config.copyWith(showInfo: false, frameStyle: QrFrameStyle.none, padding: 1),
      targetSize: size.shortestSide,
      infoTexts: const [],
      drawBackground: false,
    );
  }

  @override
  bool shouldRepaint(covariant _MiniQrPainter old) => old.matrix != matrix;
}
