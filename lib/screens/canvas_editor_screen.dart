import 'dart:ui' as ui;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/qr_engine.dart';
import '../models/qr_models.dart';
import '../theme/neo_theme.dart';
import '../widgets/color_picker_dialog.dart';
import '../widgets/neo_widgets.dart';
import '../widgets/qr_canvas.dart';

enum _CanvasSelection { qr, topText, bottomText, logo, background }

class CanvasEditorResult {
  const CanvasEditorResult({
    required this.config,
    required this.logoImage,
    required this.bgImage,
  });

  final QrConfig config;
  final ui.Image? logoImage;
  final ui.Image? bgImage;
}

class CanvasEditorScreen extends StatefulWidget {
  const CanvasEditorScreen({
    super.key,
    required this.initialConfig,
    required this.matrix,
    this.initialLogo,
    this.initialBg,
  });

  final QrConfig initialConfig;
  final QrMatrixData matrix;
  final ui.Image? initialLogo;
  final ui.Image? initialBg;

  @override
  State<CanvasEditorScreen> createState() => _CanvasEditorScreenState();
}

class _CanvasEditorScreenState extends State<CanvasEditorScreen> {
  late QrConfig _config;
  ui.Image? _logoImage;
  ui.Image? _bgImage;
  _CanvasSelection _selected = _CanvasSelection.qr;
  final List<QrConfig> _undo = [];
  final List<QrConfig> _redo = [];
  bool _showGuidesX = false;
  bool _showGuidesY = false;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
    _logoImage = widget.initialLogo;
    _bgImage = widget.initialBg;
  }

  void _commit(QrConfig next, {bool saveUndo = true}) {
    if (saveUndo) {
      _undo.add(_config);
      if (_undo.length > 50) _undo.removeAt(0);
      _redo.clear();
    }
    setState(() => _config = next);
  }

  void _doUndo() {
    if (_undo.isEmpty) return;
    _redo.add(_config);
    setState(() => _config = _undo.removeLast());
  }

  void _doRedo() {
    if (_redo.isEmpty) return;
    _undo.add(_config);
    setState(() => _config = _redo.removeLast());
  }

  void _snapAllCenter() {
    _commit(
      _config.copyWith(
        logoOffsetX: 0,
        logoOffsetY: 0,
        textStudio: _config.textStudio.copyWith(
          top: _config.textStudio.top.copyWith(dx: 0, dy: 0),
          bottom: _config.textStudio.bottom.copyWith(dx: 0, dy: 0),
        ),
      ),
    );
  }

  Future<void> _pickColor({
    required String title,
    required Color current,
    required ValueChanged<Color> onPicked,
  }) async {
    final c = await showDialog<Color>(
      context: context,
      builder: (_) => _QuickColorSheet(title: title, initial: current),
    );
    if (c != null) onPicked(c);
  }

  Future<void> _editTextPrompt(bool isTop) async {
    final line = isTop ? _config.textStudio.top : _config.textStudio.bottom;
    final ctrl = TextEditingController(text: line.text);
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: NeoCard(
          color: NeoColors.canvas,
          shadow: NeoMetrics.shadowLg,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(isTop ? 'Top text' : 'Bottom text', style: NeoText.heading(17)),
              const SizedBox(height: 10),
              NeoTextField(controller: ctrl, hint: isTop ? 'FOLLOW US' : 'SCAN ME'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(child: NeoButton(label: 'Cancel', onPressed: () => Navigator.pop(ctx))),
                  const SizedBox(width: 8),
                  Expanded(child: NeoButton.primary(label: 'Apply', onPressed: () => Navigator.pop(ctx, ctrl.text))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
    if (res != null) {
      final ts = _config.textStudio;
      _commit(_config.copyWith(
        textStudio: isTop ? ts.copyWith(top: ts.top.copyWith(text: res)) : ts.copyWith(bottom: ts.bottom.copyWith(text: res)),
      ));
    }
  }

  Future<void> _pickLogo() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final decoded = await QrEngine.decodeLogo(bytes);
    if (decoded == null || !mounted) return;
    _commit(_config.copyWith(
      logo: QrLogoAsset(
        bytes: bytes,
        width: decoded.width,
        height: decoded.height,
        mimeType: 'image/png',
        id: DateTime.now().microsecondsSinceEpoch.toString(),
      ),
      errorLevel: _config.errorLevel == QrErrorLevel.low ? QrErrorLevel.high : _config.errorLevel,
    ));
    setState(() {
      _logoImage = decoded;
      _selected = _CanvasSelection.logo;
    });
  }

  Future<void> _selectBuiltInBg(BuiltInBackground preset) async {
    final data = await rootBundle.load(preset.assetPath);
    final bytes = data.buffer.asUint8List();
    final decoded = await QrEngine.decodeLogo(bytes);
    if (decoded == null || !mounted) return;
    _commit(_config.copyWith(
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
    ));
    setState(() {
      _bgImage = decoded;
      _selected = _CanvasSelection.background;
    });
  }

  Future<void> _pickCustomBg() async {
    final file = await FilePicker.pickFile(type: FileType.image);
    if (file == null) return;
    final bytes = await file.readAsBytes();
    final decoded = await QrEngine.decodeLogo(bytes);
    if (decoded == null || !mounted) return;
    _commit(_config.copyWith(
      bgMode: QrBgMode.image,
      transparent: false,
      backgroundImage: QrBackgroundAsset(
        bytes: bytes,
        width: decoded.width,
        height: decoded.height,
        mimeType: 'image/png',
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        label: file.name,
      ),
      bgImageOpacity: 0.92,
      bgImageScrim: 0.25,
      bgImageCard: true,
    ));
    setState(() {
      _bgImage = decoded;
      _selected = _CanvasSelection.background;
    });
  }

  void _openAddMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.all(14),
        decoration: NeoDecoration.card(color: NeoColors.canvas, shadow: NeoMetrics.shadowLg),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            NeoButton(
              icon: Icons.vertical_align_top,
              label: 'Top text',
              background: NeoColors.lime,
              onPressed: () {
                Navigator.pop(ctx);
                if (!_config.textStudio.hasTop) {
                  _commit(_config.copyWith(
                    textStudio: _config.textStudio.copyWith(
                      top: _config.textStudio.top.copyWith(text: 'FOLLOW US', dx: 0, dy: 0),
                    ),
                  ));
                }
                setState(() => _selected = _CanvasSelection.topText);
                _editTextPrompt(true);
              },
            ),
            NeoButton(
              icon: Icons.vertical_align_bottom,
              label: 'Bottom text',
              background: NeoColors.accent,
              onPressed: () {
                Navigator.pop(ctx);
                if (!_config.textStudio.hasBottom) {
                  _commit(_config.copyWith(
                    textStudio: _config.textStudio.copyWith(
                      bottom: _config.textStudio.bottom.copyWith(text: 'SCAN ME', dx: 0, dy: 0),
                    ),
                  ));
                }
                setState(() => _selected = _CanvasSelection.bottomText);
                _editTextPrompt(false);
              },
            ),
            NeoButton(
              icon: Icons.add_photo_alternate_outlined,
              label: 'Logo',
              background: NeoColors.pink,
              onPressed: () {
                Navigator.pop(ctx);
                _pickLogo();
              },
            ),
            NeoButton(
              icon: Icons.wallpaper,
              label: 'Background',
              background: NeoColors.cyan,
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _selected = _CanvasSelection.background);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final realGeo = QrEngine.computeExportGeometry(
      config: _config,
      baseSize: (_config.size * _config.exportScale).toDouble(),
      infoTexts: _config.infoTexts,
    );

    return Scaffold(
      backgroundColor: NeoColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            // Top floating toolbar
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
              child: Row(
                children: [
                  NeoButton(icon: Icons.close, padding: const EdgeInsets.all(7), tooltip: 'Close', onPressed: () => Navigator.pop(context)),
                  const SizedBox(width: 5),
                  NeoButton(icon: Icons.add, label: 'Add', background: NeoColors.cyan, padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7), fontSize: 12, onPressed: _openAddMenu),
                  const SizedBox(width: 5),
                  NeoButton(icon: Icons.center_focus_strong, padding: const EdgeInsets.all(7), tooltip: 'Snap center', onPressed: _snapAllCenter),
                  const Spacer(),
                  NeoButton(icon: Icons.undo, padding: const EdgeInsets.all(7), onPressed: _undo.isNotEmpty ? _doUndo : null),
                  const SizedBox(width: 4),
                  NeoButton(icon: Icons.redo, padding: const EdgeInsets.all(7), onPressed: _redo.isNotEmpty ? _doRedo : null),
                  const SizedBox(width: 6),
                  NeoButton.primary(
                    icon: Icons.check,
                    label: 'Done',
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    fontSize: 12.5,
                    onPressed: () => Navigator.pop(
                      context,
                      CanvasEditorResult(config: _config, logoImage: _logoImage, bgImage: _bgImage),
                    ),
                  ),
                ],
              ),
            ),

            // Live true-export dimensions pill
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: NeoColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: NeoColors.border, width: 1.6),
                ),
                child: Text(
                  '${realGeo.width.round()} × ${realGeo.height.round()} px',
                  style: NeoText.mono(10.5, weight: FontWeight.w700, color: NeoColors.textMuted),
                ),
              ),
            ),

            // Interactive Direct-Manipulation Stage
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxW = (constraints.maxWidth - 32).clamp(160.0, 420.0);
                  final maxH = (constraints.maxHeight - 20).clamp(160.0, 460.0);
                  final refGeo = QrEngine.computeExportGeometry(
                    config: _config,
                    baseSize: _config.size.toDouble(),
                    infoTexts: _config.infoTexts,
                  );
                  final aspect = refGeo.width / refGeo.height;
                  var stageW = maxW;
                  var stageH = stageW / aspect;
                  if (stageH > maxH) {
                    stageH = maxH;
                    stageW = stageH * aspect;
                  }
                  final scaleToStage = stageW / refGeo.width;
                  final drawBase = _config.size.toDouble() * scaleToStage;
                  final geo = QrEngine.computeExportGeometry(
                    config: _config,
                    baseSize: drawBase,
                    infoTexts: _config.infoTexts,
                  );

                  return GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTap: () => setState(() => _selected = _CanvasSelection.background),
                    child: Center(
                      child: SizedBox(
                        width: geo.width,
                        height: geo.height,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Positioned.fill(
                              child: QrLiveCanvas(
                                matrix: widget.matrix,
                                config: _config,
                                infoTexts: _config.infoTexts,
                                emptyMessage: '—',
                                logoImage: _logoImage,
                                bgImage: _bgImage,
                                maxDimension: geo.width,
                              ),
                            ),
                            if (_showGuidesX)
                              Positioned(left: geo.cardWidth / 2 - 0.75, top: 0, bottom: 0, child: Container(width: 1.5, color: NeoColors.pink)),
                            if (_showGuidesY)
                              Positioned(top: geo.cardHeight / 2 - 0.75, left: 0, right: 0, child: Container(height: 1.5, color: NeoColors.pink)),

                            // QR body hit zone
                            Positioned(
                              left: geo.qrOriginX,
                              top: geo.qrOriginY,
                              width: drawBase,
                              height: drawBase,
                              child: GestureDetector(
                                behavior: HitTestBehavior.translucent,
                                onTap: () => setState(() => _selected = _CanvasSelection.qr),
                                child: _selected == _CanvasSelection.qr
                                    ? Container(
                                        decoration: BoxDecoration(
                                          border: Border.all(color: NeoColors.cyan, width: 2.2),
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ),

                            // Draggable TOP TEXT
                            if (_config.textStudio.hasTop)
                              _dragHandle(
                                left: geo.qrOriginX + _config.textStudio.top.dx * drawBase,
                                top: geo.qrOriginY - geo.topBlockH + _config.textStudio.top.dy * drawBase,
                                width: drawBase,
                                height: geo.topBlockH,
                                selected: _selected == _CanvasSelection.topText,
                                label: 'Top',
                                onTap: () => setState(() => _selected = _CanvasSelection.topText),
                                onDoubleTap: () => _editTextPrompt(true),
                                onDrag: (delta) {
                                  final t = _config.textStudio.top;
                                  var ndx = (t.dx + delta.dx / drawBase).clamp(-0.45, 0.45);
                                  var ndy = (t.dy + delta.dy / drawBase).clamp(-0.25, 1.3);
                                  final snapX = ndx.abs() < 0.025;
                                  if (snapX) ndx = 0;
                                  setState(() {
                                    _showGuidesX = snapX;
                                    _showGuidesY = false;
                                    _config = _config.copyWith(textStudio: _config.textStudio.copyWith(top: t.copyWith(dx: ndx, dy: ndy)));
                                  });
                                },
                                onDragEnd: () => setState(() => _showGuidesX = _showGuidesY = false),
                              ),

                            // Draggable BOTTOM TEXT
                            if (_config.textStudio.hasBottom)
                              _dragHandle(
                                left: geo.qrOriginX + _config.textStudio.bottom.dx * drawBase,
                                top: geo.qrOriginY + drawBase + _config.textStudio.bottom.dy * drawBase,
                                width: drawBase,
                                height: geo.bottomBlockH,
                                selected: _selected == _CanvasSelection.bottomText,
                                label: 'Bottom',
                                onTap: () => setState(() => _selected = _CanvasSelection.bottomText),
                                onDoubleTap: () => _editTextPrompt(false),
                                onDrag: (delta) {
                                  final b = _config.textStudio.bottom;
                                  var ndx = (b.dx + delta.dx / drawBase).clamp(-0.45, 0.45);
                                  var ndy = (b.dy + delta.dy / drawBase).clamp(-1.3, 0.25);
                                  final snapX = ndx.abs() < 0.025;
                                  if (snapX) ndx = 0;
                                  setState(() {
                                    _showGuidesX = snapX;
                                    _showGuidesY = false;
                                    _config = _config.copyWith(textStudio: _config.textStudio.copyWith(bottom: b.copyWith(dx: ndx, dy: ndy)));
                                  });
                                },
                                onDragEnd: () => setState(() => _showGuidesX = _showGuidesY = false),
                              ),

                            // Draggable LOGO
                            if (_logoImage != null && _config.logo != null)
                              _dragHandle(
                                left: geo.qrOriginX + drawBase / 2 - drawBase * _config.logoSize * 0.42 + _config.logoOffsetX * drawBase,
                                top: geo.qrOriginY + drawBase / 2 - drawBase * _config.logoSize * 0.42 + _config.logoOffsetY * drawBase,
                                width: drawBase * _config.logoSize * 0.84,
                                height: drawBase * _config.logoSize * 0.84,
                                selected: _selected == _CanvasSelection.logo,
                                label: 'Logo',
                                onTap: () => setState(() => _selected = _CanvasSelection.logo),
                                onDrag: (delta) {
                                  var nx = (_config.logoOffsetX + delta.dx / drawBase).clamp(-0.35, 0.35);
                                  var ny = (_config.logoOffsetY + delta.dy / drawBase).clamp(-0.35, 0.35);
                                  final sx = nx.abs() < 0.02;
                                  final sy = ny.abs() < 0.02;
                                  if (sx) nx = 0;
                                  if (sy) ny = 0;
                                  setState(() {
                                    _showGuidesX = sx;
                                    _showGuidesY = sy;
                                    _config = _config.copyWith(logoOffsetX: nx, logoOffsetY: ny);
                                  });
                                },
                                onDragEnd: () => setState(() => _showGuidesX = _showGuidesY = false),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Selection pills
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _chip('QR', Icons.qr_code_2, _CanvasSelection.qr),
                    const SizedBox(width: 5),
                    _chip('Top', Icons.vertical_align_top, _CanvasSelection.topText),
                    const SizedBox(width: 5),
                    _chip('Bottom', Icons.vertical_align_bottom, _CanvasSelection.bottomText),
                    const SizedBox(width: 5),
                    _chip('Logo', Icons.verified_outlined, _CanvasSelection.logo),
                    const SizedBox(width: 5),
                    _chip('BG', Icons.wallpaper, _CanvasSelection.background),
                  ],
                ),
              ),
            ),

            // FULL STUDIO Context Inspector Dock (scrollable height capped cleanly)
            Container(
              width: double.infinity,
              constraints: const BoxConstraints(maxHeight: 235),
              margin: const EdgeInsets.fromLTRB(10, 4, 10, 10),
              padding: const EdgeInsets.all(11),
              decoration: NeoDecoration.card(color: NeoColors.surface, shadow: NeoMetrics.shadowMd, radius: NeoMetrics.radiusMd),
              child: SingleChildScrollView(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 170),
                  child: KeyedSubtree(key: ValueKey(_selected), child: _buildDockContent()),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, IconData icon, _CanvasSelection sel) {
    final active = _selected == sel;
    return NeoButton(
      icon: icon,
      label: label,
      background: active ? NeoColors.accent : NeoColors.surface,
      fontSize: 11.5,
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      shadow: active ? const Offset(2.5, 2.5) : const Offset(1.5, 1.5),
      onPressed: () => setState(() => _selected = sel),
    );
  }

  Widget _dragHandle({
    required double left,
    required double top,
    required double width,
    required double height,
    required bool selected,
    required String label,
    required VoidCallback onTap,
    VoidCallback? onDoubleTap,
    required ValueChanged<Offset> onDrag,
    required VoidCallback onDragEnd,
  }) {
    return Positioned(
      left: left,
      top: top,
      width: width.clamp(22.0, 999.0),
      height: height.clamp(22.0, 999.0),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        onDoubleTap: onDoubleTap,
        onPanStart: (_) {
          _undo.add(_config);
          _redo.clear();
          onTap();
        },
        onPanUpdate: (d) => onDrag(d.delta),
        onPanEnd: (_) => onDragEnd(),
        child: Container(
          decoration: selected
              ? BoxDecoration(border: Border.all(color: NeoColors.pink, width: 2.2), borderRadius: BorderRadius.circular(5))
              : null,
          alignment: Alignment.topLeft,
          child: selected
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  color: NeoColors.pink,
                  child: Text(label, style: NeoText.mono(8.5, weight: FontWeight.w700, color: NeoColors.onAccent)),
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildDockContent() {
    switch (_selected) {
      case _CanvasSelection.topText:
        return _buildTextDock(isTop: true);
      case _CanvasSelection.bottomText:
        return _buildTextDock(isTop: false);
      case _CanvasSelection.logo:
        return _buildLogoDock();
      case _CanvasSelection.background:
        return _buildBgDock();
      case _CanvasSelection.qr:
        return _buildQrDock();
    }
  }

  Widget _pillStrip<T>(List<T> items, T selected, String Function(T) label, Color activeCol, ValueChanged<T> onPick) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items.map((e) {
          final active = e == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 5),
            child: NeoButton(
              label: label(e),
              background: active ? activeCol : NeoColors.surfaceMuted,
              fontSize: 11,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              shadow: const Offset(1.5, 1.5),
              onPressed: () => onPick(e),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildQrDock() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const NeoSubLabel('Dots'),
        const SizedBox(height: 4),
        _pillStrip<QrDotType>(QrDotType.values, _config.dotType, (d) => d.label, NeoColors.accent, (d) => _commit(_config.copyWith(dotType: d))),
        const SizedBox(height: 8),
        const NeoSubLabel('Eyes'),
        const SizedBox(height: 4),
        _pillStrip<QrEyeType>(QrEyeType.values, _config.eyeType, (e) => e.label, NeoColors.lime, (e) => _commit(_config.copyWith(eyeType: e))),
        const SizedBox(height: 8),
        const NeoSubLabel('Pupils'),
        const SizedBox(height: 4),
        _pillStrip<QrPupilType>(QrPupilType.values, _config.pupilType, (p) => p.label, NeoColors.cyan, (p) => _commit(_config.copyWith(pupilType: p))),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(child: NeoColorWell(label: 'Color 1', color: _config.foreground, onChanged: (c) => _commit(_config.copyWith(foreground: c)))),
            const SizedBox(width: 7),
            Expanded(
              child: NeoColorWell(
                label: 'Color 2',
                color: _config.gradientEnd,
                onChanged: (c) => _commit(_config.copyWith(
                  gradientEnd: c,
                  gradientType: _config.gradientType == QrGradientType.none ? QrGradientType.diagonal : _config.gradientType,
                )),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        NeoSegmented(
          items: QrGradientType.values.map((g) => g.label).toList(),
          selected: QrGradientType.values.indexOf(_config.gradientType),
          compact: true,
          activeColor: NeoColors.lime,
          onChanged: (i) => _commit(_config.copyWith(gradientType: QrGradientType.values[i])),
        ),
        const SizedBox(height: 8),
        const NeoSubLabel('Frame'),
        const SizedBox(height: 4),
        _pillStrip<QrFrameStyle>(QrFrameStyle.values, _config.frameStyle, (f) => f.label, NeoColors.accent, (f) => _commit(_config.copyWith(frameStyle: f))),
        const SizedBox(height: 8),
        NeoNumberStepper(label: 'Padding', value: _config.padding, min: 0, max: 10, onChanged: (v) => _commit(_config.copyWith(padding: v))),
        const SizedBox(height: 6),
        NeoSegmented(
          items: QrErrorLevel.values.map((e) => '${e.code} ${e.share}').toList(),
          selected: QrErrorLevel.values.indexOf(_config.errorLevel),
          compact: true,
          onChanged: (i) => _commit(_config.copyWith(errorLevel: QrErrorLevel.values[i])),
        ),
      ],
    );
  }

  Widget _buildTextDock({required bool isTop}) {
    final ts = _config.textStudio;
    final line = isTop ? ts.top : ts.bottom;
    void setLine(QrTextLineStyle next) => _commit(
          _config.copyWith(textStudio: isTop ? ts.copyWith(top: next) : ts.copyWith(bottom: next)),
        );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: NeoButton(
                icon: Icons.edit,
                label: line.hasText ? line.text : (isTop ? 'Add top text' : 'Add bottom text'),
                fontSize: 12,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                onPressed: () => _editTextPrompt(isTop),
              ),
            ),
            const SizedBox(width: 5),
            NeoButton(
              icon: Icons.format_bold,
              background: line.isBold ? NeoColors.accent : NeoColors.surfaceMuted,
              padding: const EdgeInsets.all(7),
              onPressed: () => setLine(line.copyWith(isBold: !line.isBold)),
            ),
            const SizedBox(width: 4),
            NeoButton(
              icon: Icons.format_italic,
              background: line.isItalic ? NeoColors.accent : NeoColors.surfaceMuted,
              padding: const EdgeInsets.all(7),
              onPressed: () => setLine(line.copyWith(isItalic: !line.isItalic)),
            ),
            const SizedBox(width: 5),
            NeoButton(
              icon: Icons.delete_outline,
              background: NeoColors.danger,
              padding: const EdgeInsets.all(7),
              onPressed: () => setLine(line.copyWith(text: '', dx: 0, dy: 0)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const NeoSubLabel('Font'),
        const SizedBox(height: 4),
        _pillStrip<QrTextFont>(QrTextFont.values, line.font, (f) => f.label, NeoColors.lime, (f) => setLine(line.copyWith(font: f))),
        const SizedBox(height: 6),
        NeoSlider(label: 'Size', value: line.fontSize, min: 12, max: 44, divisions: 32, readout: '${line.fontSize.round()}px', onChanged: (v) => setLine(line.copyWith(fontSize: v))),
        NeoSlider(label: 'Spacing', value: line.letterSpacing, min: 0, max: 8, divisions: 16, readout: line.letterSpacing.toStringAsFixed(1), onChanged: (v) => setLine(line.copyWith(letterSpacing: v))),
        const SizedBox(height: 4),
        NeoSegmented(
          items: const ['Left', 'Center', 'Right'],
          selected: line.align == TextAlign.left ? 0 : (line.align == TextAlign.right ? 2 : 1),
          compact: true,
          activeColor: NeoColors.cyan,
          onChanged: (i) => setLine(line.copyWith(align: [TextAlign.left, TextAlign.center, TextAlign.right][i])),
        ),
        const SizedBox(height: 7),
        _pillStrip<QrTextPillStyle>(QrTextPillStyle.values, line.pillStyle, (p) => p.label, NeoColors.accent, (p) => setLine(line.copyWith(pillStyle: p))),
        const SizedBox(height: 7),
        Row(
          children: [
            Expanded(
              child: NeoButton(
                icon: Icons.palette,
                label: 'Text color',
                background: line.color,
                fontSize: 11.5,
                padding: const EdgeInsets.symmetric(vertical: 7),
                onPressed: () => _pickColor(title: 'Text color', current: line.color, onPicked: (c) => setLine(line.copyWith(color: c))),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: NeoButton(
                icon: Icons.format_color_fill,
                label: 'Box color',
                background: line.pillColor,
                fontSize: 11.5,
                padding: const EdgeInsets.symmetric(vertical: 7),
                onPressed: () => _pickColor(title: 'Box color', current: line.pillColor, onPicked: (c) => setLine(line.copyWith(pillColor: c))),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLogoDock() {
    if (_logoImage == null || _config.logo == null) {
      return NeoButton.primary(icon: Icons.add_photo_alternate_outlined, label: 'Upload logo', expand: true, onPressed: _pickLogo);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: NeoButton(icon: Icons.swap_horiz, label: 'Change logo', fontSize: 12, padding: const EdgeInsets.symmetric(vertical: 7), onPressed: _pickLogo)),
            const SizedBox(width: 6),
            NeoButton(
              icon: Icons.delete_outline,
              background: NeoColors.danger,
              padding: const EdgeInsets.all(7),
              onPressed: () {
                _commit(_config.copyWith(clearLogo: true, logoOffsetX: 0, logoOffsetY: 0));
                setState(() => _logoImage = null);
              },
            ),
          ],
        ),
        const SizedBox(height: 6),
        NeoSlider(label: 'Size', value: _config.logoSize, min: 0.10, max: 0.50, divisions: 8, readout: '${(_config.logoSize * 100).round()}%', onChanged: (v) => _commit(_config.copyWith(logoSize: v))),
        NeoNumberStepper(label: 'Margin', value: _config.logoMargin, min: 0, max: 20, unit: 'px', onChanged: (v) => _commit(_config.copyWith(logoMargin: v))),
        const SizedBox(height: 6),
        _pillStrip<QrLogoBorderStyle>(QrLogoBorderStyle.values, _config.logoBorderStyle, (b) => b.label, NeoColors.pink, (b) => _commit(_config.copyWith(logoBorderStyle: b))),
        const SizedBox(height: 6),
        NeoSlider(label: 'Border width', value: _config.logoBorderWidth, min: 1, max: 10, divisions: 9, readout: '${_config.logoBorderWidth.round()}px', onChanged: (v) => _commit(_config.copyWith(logoBorderWidth: v))),
        NeoSlider(label: 'Corner radius', value: _config.logoBorderRadius, min: 0, max: 0.5, divisions: 10, readout: '${(_config.logoBorderRadius * 100).round()}%', onChanged: (v) => _commit(_config.copyWith(logoBorderRadius: v))),
        Row(
          children: [
            Expanded(child: NeoColorWell(label: 'Border', color: _config.logoBorderColor, onChanged: (c) => _commit(_config.copyWith(logoBorderColor: c)))),
            const SizedBox(width: 7),
            Expanded(child: NeoColorWell(label: 'Fill', color: _config.logoBgColor, onChanged: (c) => _commit(_config.copyWith(logoBgColor: c)))),
          ],
        ),
      ],
    );
  }

  Widget _buildBgDock() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NeoSegmented(
          items: const ['Color', 'Image', 'Transp.'],
          selected: QrBgMode.values.indexOf(_config.bgMode),
          compact: true,
          activeColor: NeoColors.cyan,
          onChanged: (i) => _commit(_config.copyWith(bgMode: QrBgMode.values[i], transparent: QrBgMode.values[i] == QrBgMode.transparent)),
        ),
        const SizedBox(height: 8),
        if (_config.bgMode == QrBgMode.color)
          NeoColorWell(label: 'Background color', color: _config.background, onChanged: (c) => _commit(_config.copyWith(background: c)))
        else if (_config.bgMode == QrBgMode.image) ...[
          Row(
            children: [
              NeoButton(icon: Icons.upload_file, background: NeoColors.cyan, padding: const EdgeInsets.all(8), tooltip: 'Upload', onPressed: _pickCustomBg),
              const SizedBox(width: 7),
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: kBuiltInBackgrounds.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final item = kBuiltInBackgrounds[i];
                      final sel = _config.backgroundImage?.assetPath == item.assetPath;
                      return GestureDetector(
                        onTap: () => _selectBuiltInBg(item),
                        child: Container(
                          width: 42,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: sel ? NeoColors.accent : NeoColors.border, width: sel ? 3 : 2),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Image.asset(item.assetPath, fit: BoxFit.cover),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          NeoSlider(label: 'Opacity', value: _config.bgImageOpacity, min: 0.15, max: 1.0, divisions: 17, readout: '${(_config.bgImageOpacity * 100).round()}%', onChanged: (v) => _commit(_config.copyWith(bgImageOpacity: v))),
          NeoSlider(label: 'Veil', value: _config.bgImageScrim, min: 0.0, max: 0.85, divisions: 17, readout: '${(_config.bgImageScrim * 100).round()}%', onChanged: (v) => _commit(_config.copyWith(bgImageScrim: v))),
          NeoSegmented(
            items: const ['Light veil', 'Dark veil'],
            selected: _config.bgImageDarkScrim ? 1 : 0,
            compact: true,
            onChanged: (i) => _commit(_config.copyWith(bgImageDarkScrim: i == 1)),
          ),
          const SizedBox(height: 4),
          NeoSwitchRow(title: 'Backing card', value: _config.bgImageCard, onChanged: (v) => _commit(_config.copyWith(bgImageCard: v))),
        ],
      ],
    );
  }
}

class _QuickColorSheet extends StatelessWidget {
  const _QuickColorSheet({required this.title, required this.initial});
  final String title;
  final Color initial;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: NeoCard(
        color: NeoColors.canvas,
        shadow: NeoMetrics.shadowLg,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: NeoText.heading(16)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kNeoPaletteSwatches.map((sw) {
                return GestureDetector(
                  onTap: () => Navigator.pop(context, sw),
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: sw,
                      borderRadius: BorderRadius.circular(7),
                      border: Border.all(color: NeoColors.border, width: 2.2),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
