import 'package:flutter/material.dart';
import '../core/i18n.dart';
import '../theme/neo_theme.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({
    super.key,
    required this.onFinished,
    required this.strings,
  });

  final VoidCallback onFinished;
  final AppStrings strings;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1450));
    _ctrl.forward();
    Future.delayed(const Duration(milliseconds: 1850), _finish);
  }

  void _finish() {
    if (_navigated || !mounted) return;
    _navigated = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Scaffold(
      backgroundColor: NeoColors.canvas,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Stack(
          children: [
            Positioned.fill(child: CustomPaint(painter: _DotGridPainter())),
            AnimatedBuilder(
              animation: _ctrl,
              builder: (context, _) {
                final t = reduceMotion ? 1.0 : _ctrl.value;
                final cornerSlide = reduceMotion ? 0.0 : (1.0 - Curves.easeOutCubic.transform((t / 0.6).clamp(0.0, 1.0))) * 60;
                final logoT = reduceMotion ? 1.0 : Curves.easeOutBack.transform((t / 0.52).clamp(0.0, 1.0));
                final logoRot = reduceMotion ? 0.0 : (1.0 - Curves.easeOutCubic.transform((t / 0.55).clamp(0.0, 1.0))) * -0.14;
                final titleT = reduceMotion ? 1.0 : Curves.easeOutCubic.transform(((t - 0.25) / 0.38).clamp(0.0, 1.0));
                final barT = reduceMotion ? 1.0 : Curves.easeInOutCubic.transform(((t - 0.15) / 0.80).clamp(0.0, 1.0));
                final footerT = reduceMotion ? 1.0 : Curves.easeOut.transform(((t - 0.45) / 0.40).clamp(0.0, 1.0));

                return Stack(
                  children: [
                    // Animated Neo-Brutalist diagonal accents
                    Positioned(
                      top: -42 - cornerSlide,
                      right: -56 - cornerSlide,
                      child: Transform.rotate(
                        angle: 0.20,
                        child: Container(
                          width: 240,
                          height: 106,
                          decoration: BoxDecoration(
                            color: NeoColors.accent,
                            border: Border.all(color: NeoColors.onAccent, width: 3.5),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: -36 - cornerSlide,
                      left: -50 - cornerSlide,
                      child: Transform.rotate(
                        angle: -0.16,
                        child: Container(
                          width: 220,
                          height: 92,
                          decoration: BoxDecoration(
                            color: NeoColors.lime,
                            border: Border.all(color: NeoColors.onAccent, width: 3.5),
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Transform.rotate(
                            angle: logoRot,
                            child: Transform.scale(
                              scale: (0.62 + 0.38 * logoT).clamp(0.1, 1.12),
                              child: Opacity(
                                opacity: (t / 0.28).clamp(0.0, 1.0),
                                child: SizedBox(
                                  width: 138,
                                  height: 138,
                                  child: Image.asset('assets/icons/app_icon.png', fit: BoxFit.contain),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          Opacity(
                            opacity: titleT,
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - titleT) * 16),
                              child: Text(
                                'QR Studio',
                                style: NeoText.display(44).copyWith(letterSpacing: -1.6, height: 1.0),
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          // Crisp animated loading bar
                          Container(
                            width: 150,
                            height: 10,
                            decoration: BoxDecoration(
                              color: NeoColors.surface,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: NeoColors.onAccent, width: 2),
                            ),
                            clipBehavior: Clip.antiAlias,
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: barT,
                              child: Container(color: NeoColors.accent),
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Pinned ~2cm higher from bottom: by lns.dev
                    Positioned(
                      bottom: 104,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        top: false,
                        child: Opacity(
                          opacity: footerT,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'by lns.dev',
                                style: NeoText.mono(13, weight: FontWeight.w700, color: NeoColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DotGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = NeoColors.ink.withValues(alpha: 0.08);
    const step = 28.0;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.6, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
