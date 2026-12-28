import 'package:flutter/material.dart';
import '../theme/neo_theme.dart';
import 'neo_widgets.dart';

const List<Color> kNeoPaletteSwatches = [
  Color(0xFF0D0D0D),
  Color(0xFFFFFFFF),
  Color(0xFFFFE135),
  Color(0xFFB8FF57),
  Color(0xFF5CE1E6),
  Color(0xFFFF6B9D),
  Color(0xFF6366F1),
  Color(0xFF7C3AED),
  Color(0xFFE11D48),
  Color(0xFF0D9488),
  Color(0xFFD97706),
  Color(0xFF2563EB),
  Color(0xFF16A34A),
  Color(0xFFDC2626),
  Color(0xFF0F172A),
  Color(0xFFFAF6EC),
];

class NeoColorWell extends StatelessWidget {
  const NeoColorWell({
    super.key,
    required this.label,
    required this.color,
    required this.onChanged,
    this.enabled = true,
  });

  final String label;
  final Color color;
  final ValueChanged<Color> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final hex = ColorUtils.toHex(color);
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: MouseRegion(
        cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: enabled
              ? () async {
                  final picked = await showDialog<Color>(
                    context: context,
                    builder: (_) => _NeoColorPickerDialog(title: label, initial: color),
                  );
                  if (picked != null) onChanged(picked);
                }
              : null,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            decoration: BoxDecoration(
              color: NeoColors.surface,
              borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
              border: Border.all(color: NeoColors.border, width: 2),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: NeoColors.border, width: 1.8),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: NeoText.body(10.5, color: NeoColors.textMuted, height: 1.1)),
                      Text(hex, style: NeoText.mono(12, weight: FontWeight.w700, height: 1.15)),
                    ],
                  ),
                ),
                Icon(Icons.colorize, size: 15, color: NeoColors.ink),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NeoColorPickerDialog extends StatefulWidget {
  const _NeoColorPickerDialog({required this.title, required this.initial});
  final String title;
  final Color initial;

  @override
  State<_NeoColorPickerDialog> createState() => _NeoColorPickerDialogState();
}

class _NeoColorPickerDialogState extends State<_NeoColorPickerDialog> {
  late HSVColor _hsv;
  late TextEditingController _hexCtrl;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initial);
    _hexCtrl = TextEditingController(text: ColorUtils.toHex(widget.initial));
  }

  @override
  void dispose() {
    _hexCtrl.dispose();
    super.dispose();
  }

  void _setColor(Color c, {bool updateText = true}) {
    setState(() {
      _hsv = HSVColor.fromColor(c);
      if (updateText) _hexCtrl.text = ColorUtils.toHex(c);
    });
  }

  void _setHsv(HSVColor next) {
    setState(() {
      _hsv = next;
      _hexCtrl.text = ColorUtils.toHex(next.toColor());
    });
  }

  @override
  Widget build(BuildContext context) {
    final color = _hsv.toColor();
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: NeoCard(
          color: NeoColors.canvas,
          shadow: NeoMetrics.shadowLg,
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(widget.title, style: NeoText.heading(17))),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: NeoDecoration.card(color: color, radius: NeoMetrics.radiusSm, shadow: const Offset(2, 2)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                NeoTextField(
                  controller: _hexCtrl,
                  label: 'HEX',
                  hint: '#0D0D0D',
                  mono: true,
                  onChanged: (v) {
                    final parsed = ColorUtils.parseHex(v);
                    if (parsed != null) _setColor(parsed, updateText: false);
                  },
                ),
                const SizedBox(height: 10),
                NeoSlider(label: 'Hue', value: _hsv.hue, min: 0, max: 360, readout: '${_hsv.hue.round()}°', onChanged: (h) => _setHsv(_hsv.withHue(h))),
                NeoSlider(label: 'Sat', value: _hsv.saturation, min: 0, max: 1, readout: '${(_hsv.saturation * 100).round()}%', onChanged: (s) => _setHsv(_hsv.withSaturation(s))),
                NeoSlider(label: 'Val', value: _hsv.value, min: 0, max: 1, readout: '${(_hsv.value * 100).round()}%', onChanged: (v) => _setHsv(_hsv.withValue(v))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: kNeoPaletteSwatches.map((sw) {
                    final selected = ColorUtils.toHex(sw) == ColorUtils.toHex(color);
                    return GestureDetector(
                      onTap: () => _setColor(sw),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: sw,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: NeoColors.border, width: selected ? 3.5 : 1.8),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: NeoButton(label: 'Cancel', onPressed: () => Navigator.of(context).pop())),
                    const SizedBox(width: 8),
                    Expanded(child: NeoButton.primary(label: 'Apply', onPressed: () => Navigator.of(context).pop(color))),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
