import 'package:flutter/material.dart';
import '../theme/neo_theme.dart';

class NeoCard extends StatelessWidget {
  const NeoCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(14),
    this.shadow = NeoMetrics.shadowSm,
    this.radius = NeoMetrics.radiusMd,
    this.borderWidth = NeoMetrics.border,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final Offset shadow;
  final double radius;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: NeoDecoration.card(
        color: color ?? NeoColors.surface,
        shadow: shadow,
        radius: radius,
        borderWidth: borderWidth,
      ),
      child: child,
    );
  }
}

/// Collapsible pro studio section — keeps the workspace calm until tapped.
class NeoAccordion extends StatelessWidget {
  const NeoAccordion({
    super.key,
    required this.title,
    required this.icon,
    required this.isExpanded,
    required this.onToggle,
    required this.child,
    this.badge,
    this.accent = NeoColors.accent,
  });

  final String title;
  final IconData icon;
  final bool isExpanded;
  final VoidCallback onToggle;
  final Widget child;
  final String? badge;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: NeoDecoration.card(
        color: NeoColors.surface,
        shadow: isExpanded ? NeoMetrics.shadowMd : NeoMetrics.shadowSm,
        radius: NeoMetrics.radiusMd,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: onToggle,
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 140),
                color: isExpanded ? NeoColors.surfaceMuted : NeoColors.surface,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: isExpanded ? accent : NeoColors.surfaceMuted,
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(color: NeoColors.border, width: 2),
                      ),
                      child: Icon(
                        icon,
                        size: 16,
                        color: isExpanded ? NeoColors.onAccent : NeoColors.ink,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        title,
                        style: NeoText.heading(15),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (badge != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: isExpanded ? NeoColors.surface : accent,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(color: NeoColors.border, width: 1.8),
                        ),
                        child: Text(
                          badge!,
                          style: NeoText.mono(
                            10.5,
                            weight: FontWeight.w700,
                            color: isExpanded ? NeoColors.ink : NeoColors.onAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      child: Icon(Icons.keyboard_arrow_down, size: 22, color: NeoColors.ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: isExpanded
                ? Container(
                    decoration: BoxDecoration(
                      border: Border(top: BorderSide(color: NeoColors.border, width: 2)),
                    ),
                    padding: const EdgeInsets.all(14),
                    child: child,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}

class NeoButton extends StatefulWidget {
  const NeoButton({
    super.key,
    required this.onPressed,
    this.label,
    this.icon,
    this.background,
    this.foreground,
    this.shadow = NeoMetrics.shadowSm,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.radius = NeoMetrics.radiusSm,
    this.expand = false,
    this.fontSize = 13.5,
    this.tooltip,
  });

  const NeoButton.primary({
    super.key,
    required this.onPressed,
    this.label,
    this.icon,
    this.shadow = NeoMetrics.shadowSm,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
    this.radius = NeoMetrics.radiusSm,
    this.expand = false,
    this.fontSize = 13.5,
    this.tooltip,
  })  : background = NeoColors.accent,
        foreground = NeoColors.onAccent;

  final VoidCallback? onPressed;
  final String? label;
  final IconData? icon;
  final Color? background;
  final Color? foreground;
  final Offset shadow;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool expand;
  final double fontSize;
  final String? tooltip;

  @override
  State<NeoButton> createState() => _NeoButtonState();
}

class _NeoButtonState extends State<NeoButton> {
  bool _pressed = false;
  bool _hovered = false;

  bool get _enabled => widget.onPressed != null;

  @override
  Widget build(BuildContext context) {
    final bg = widget.background ?? NeoColors.surface;
    final fg = widget.foreground ??
        (widget.background != null ? ColorUtils.foregroundOn(bg) : NeoColors.ink);
    final shift = _pressed && _enabled
        ? Offset(widget.shadow.dx * 0.72, widget.shadow.dy * 0.72)
        : Offset.zero;
    final activeShadow = !_enabled
        ? Offset.zero
        : _pressed
            ? Offset(widget.shadow.dx * 0.25, widget.shadow.dy * 0.25)
            : _hovered
                ? Offset(widget.shadow.dx + 1, widget.shadow.dy + 1)
                : widget.shadow;

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      transform: Matrix4.translationValues(shift.dx, shift.dy, 0),
      padding: widget.padding,
      decoration: NeoDecoration.card(
        color: _enabled ? bg : NeoColors.surfaceMuted,
        radius: widget.radius,
        shadow: activeShadow,
        hasShadow: _enabled,
        borderWidth: NeoMetrics.border,
      ),
      child: Row(
        mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (widget.icon != null)
            Icon(
              widget.icon,
              size: widget.fontSize + 4,
              color: _enabled ? fg : NeoColors.textMuted,
            ),
          if (widget.icon != null && widget.label != null) const SizedBox(width: 6),
          if (widget.label != null)
            Flexible(
              child: Text(
                widget.label!,
                overflow: TextOverflow.ellipsis,
                style: NeoText.body(
                  widget.fontSize,
                  weight: FontWeight.w700,
                  color: _enabled ? fg : NeoColors.textMuted,
                  height: 1.15,
                ),
              ),
            ),
        ],
      ),
    );

    final interactive = MouseRegion(
      cursor: _enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        onTapDown: _enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: _enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onPressed,
        child: content,
      ),
    );

    final wrapped = widget.tooltip != null
        ? Tooltip(message: widget.tooltip!, child: interactive)
        : interactive;

    return widget.expand ? SizedBox(width: double.infinity, child: wrapped) : wrapped;
  }
}

class NeoSegmented extends StatelessWidget {
  const NeoSegmented({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.activeColor = NeoColors.accent,
    this.columns,
    this.compact = false,
  });

  final List<String> items;
  final int selected;
  final ValueChanged<int> onChanged;
  final Color activeColor;
  final int? columns;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final cols = columns ?? items.length;
    final rows = (items.length / cols).ceil();

    return Container(
      decoration: NeoDecoration.card(
        color: NeoColors.surface,
        radius: NeoMetrics.radiusSm,
        shadow: const Offset(2.5, 2.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(rows, (row) {
          final start = row * cols;
          return IntrinsicHeight(
            child: Row(
              children: List.generate(cols, (col) {
                final idx = start + col;
                final isLastCol = col == cols - 1;
                final isLastRow = row == rows - 1;
                if (idx >= items.length) return const Expanded(child: SizedBox.shrink());
                final isActive = idx == selected;
                return Expanded(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => onChanged(idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 120),
                        curve: Curves.easeOut,
                        padding: EdgeInsets.symmetric(
                          horizontal: compact ? 5 : 9,
                          vertical: compact ? 7 : 9,
                        ),
                        decoration: BoxDecoration(
                          color: isActive ? activeColor : NeoColors.surface,
                          border: Border(
                            right: isLastCol
                                ? BorderSide.none
                                : BorderSide(color: NeoColors.border, width: 2),
                            bottom: isLastRow
                                ? BorderSide.none
                                : BorderSide(color: NeoColors.border, width: 2),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          items[idx],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: NeoText.body(
                            compact ? 11.5 : 12.5,
                            weight: isActive ? FontWeight.w700 : FontWeight.w500,
                            color: isActive ? ColorUtils.foregroundOn(activeColor) : NeoColors.ink,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          );
        }),
      ),
    );
  }
}

class NeoSwitch extends StatelessWidget {
  const NeoSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor = NeoColors.lime,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => onChanged(!value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          width: 48,
          height: 28,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: value ? activeColor : NeoColors.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: NeoColors.border, width: NeoMetrics.border),
          ),
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 17,
            height: 17,
            decoration: BoxDecoration(
              color: value ? NeoColors.onAccent : NeoColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: NeoColors.onAccent, width: 1.8),
            ),
          ),
        ),
      ),
    );
  }
}

class NeoSwitchRow extends StatelessWidget {
  const NeoSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.activeColor = NeoColors.lime,
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(title, style: NeoText.body(13.5, weight: FontWeight.w700))),
            const SizedBox(width: 12),
            NeoSwitch(value: value, onChanged: onChanged, activeColor: activeColor),
          ],
        ),
      ),
    );
  }
}

class NeoTextField extends StatelessWidget {
  const NeoTextField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.maxLines = 1,
    this.minLines,
    this.obscureText = false,
    this.enabled = true,
    this.mono = false,
    this.keyboardType,
    this.suffix,
    this.onChanged,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final int? maxLines;
  final int? minLines;
  final bool obscureText;
  final bool enabled;
  final bool mono;
  final TextInputType? keyboardType;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null) ...[
          Text(label!, style: NeoText.body(11.5, weight: FontWeight.w700, color: NeoColors.textMuted)),
          const SizedBox(height: 4),
        ],
        Container(
          decoration: BoxDecoration(
            color: enabled ? NeoColors.surface : NeoColors.surfaceMuted,
            borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
            border: Border.all(color: NeoColors.border, width: 2),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: enabled,
                  obscureText: obscureText,
                  maxLines: obscureText ? 1 : maxLines,
                  minLines: minLines,
                  keyboardType: keyboardType,
                  onChanged: onChanged,
                  style: mono ? NeoText.mono(13) : NeoText.body(13.5),
                  decoration: InputDecoration(
                    hintText: hint,
                    hintStyle: mono
                        ? NeoText.mono(12.5, color: NeoColors.textMuted.withValues(alpha: 0.7))
                        : NeoText.body(13, color: NeoColors.textMuted.withValues(alpha: 0.75)),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
                  ),
                ),
              ),
              ?suffix,
            ],
          ),
        ),
      ],
    );
  }
}

class NeoNumberStepper extends StatelessWidget {
  const NeoNumberStepper({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.step = 1,
    this.unit = '',
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final int step;
  final String unit;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget stepBtn(IconData icon, VoidCallback? onTap) {
      return MouseRegion(
        cursor: onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: onTap != null ? NeoColors.surfaceMuted : NeoColors.canvas,
              border: Border.all(color: NeoColors.border, width: 2),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              icon,
              size: 16,
              color: onTap != null ? NeoColors.ink : NeoColors.textMuted.withValues(alpha: 0.45),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        Expanded(child: Text(label, style: NeoText.body(13, weight: FontWeight.w700))),
        stepBtn(Icons.remove, value > min ? () => onChanged((value - step).clamp(min, max)) : null),
        Container(
          constraints: const BoxConstraints(minWidth: 66),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          child: Text(
            unit.isEmpty ? '$value' : '$value $unit',
            style: NeoText.mono(12.5, weight: FontWeight.w700),
          ),
        ),
        stepBtn(Icons.add, value < max ? () => onChanged((value + step).clamp(min, max)) : null),
      ],
    );
  }
}

class NeoSlider extends StatelessWidget {
  const NeoSlider({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.readout,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final String readout;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: NeoText.body(12.5, weight: FontWeight.w700))),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: NeoColors.surfaceMuted,
                border: Border.all(color: NeoColors.border, width: 1.8),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(readout, style: NeoText.mono(11.5, weight: FontWeight.w700)),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: NeoColors.ink,
            inactiveTrackColor: NeoColors.surfaceMuted,
            thumbColor: NeoColors.accent,
            overlayColor: NeoColors.accent.withValues(alpha: 0.2),
            trackHeight: 6,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class NeoSubLabel extends StatelessWidget {
  const NeoSubLabel(this.text, {super.key, this.badge});
  final String text;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(text, style: NeoText.body(12, weight: FontWeight.w700, color: NeoColors.textMuted)),
        if (badge != null) ...[
          const SizedBox(width: 6),
          Text(badge!, style: NeoText.mono(10.5, color: NeoColors.textMuted)),
        ],
      ],
    );
  }
}

class NeoStatusBanner extends StatelessWidget {
  const NeoStatusBanner({
    super.key,
    required this.text,
    this.color = NeoColors.peach,
    this.icon = Icons.info_outline,
  });

  final String text;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
        border: Border.all(color: NeoColors.border, width: 2),
      ),
      child: Row(
        children: [
          Icon(icon, size: 15, color: NeoColors.onAccent),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: NeoText.body(12, weight: FontWeight.w600, color: NeoColors.onAccent, height: 1.25),
            ),
          ),
        ],
      ),
    );
  }
}

class NeoDiagTile extends StatelessWidget {
  const NeoDiagTile({
    super.key,
    required this.label,
    required this.value,
    this.highlight,
  });

  final String label;
  final String value;
  final Color? highlight;

  @override
  Widget build(BuildContext context) {
    final bg = highlight ?? NeoColors.surface;
    final fg = highlight != null ? ColorUtils.foregroundOn(bg) : NeoColors.ink;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(NeoMetrics.radiusSm),
        border: Border.all(color: NeoColors.border, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: NeoText.body(10, weight: FontWeight.w600, color: fg.withValues(alpha: 0.72), height: 1.1),
          ),
          const SizedBox(height: 1),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: NeoText.mono(12, weight: FontWeight.w700, color: fg, height: 1.15),
          ),
        ],
      ),
    );
  }
}
