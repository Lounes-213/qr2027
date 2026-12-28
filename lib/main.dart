import 'package:flutter/material.dart';
import 'core/i18n.dart';
import 'core/storage.dart';
import 'screens/home_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/neo_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QrStudioApp());
}

class QrStudioApp extends StatefulWidget {
  const QrStudioApp({super.key});

  @override
  State<QrStudioApp> createState() => _QrStudioAppState();
}

class _QrStudioAppState extends State<QrStudioApp> {
  bool _showSplash = true;
  bool _isDark = false;
  AppLanguage _language = AppLanguage.en; // English default

  @override
  void initState() {
    super.initState();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final dark = await QrStorage.loadDarkMode();
    final lang = await QrStorage.loadLanguage();
    if (!mounted) return;
    setState(() {
      _isDark = dark;
      NeoColors.isDark = dark;
      _language = lang;
    });
  }

  void _setDark(bool dark) {
    setState(() {
      _isDark = dark;
      NeoColors.isDark = dark;
    });
    QrStorage.saveDarkMode(dark);
  }

  void _setLanguage(AppLanguage lang) {
    setState(() => _language = lang);
    QrStorage.saveLanguage(lang);
  }

  void _replaySplash() {
    setState(() => _showSplash = true);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings(_language);
    return MaterialApp(
      title: 'QR Studio — by lns.dev',
      debugShowCheckedModeBanner: false,
      theme: buildNeoTheme(isDark: _isDark),
      builder: (context, child) => Directionality(
        textDirection: _language.direction,
        child: child ?? const SizedBox.shrink(),
      ),
      home: AnimatedSwitcher(
        duration: const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOut,
        switchOutCurve: Curves.easeOut,
        child: _showSplash
            ? SplashScreen(
                key: ValueKey('splash_${_isDark}_${_language.code}'),
                strings: strings,
                onFinished: () {
                  if (mounted) setState(() => _showSplash = false);
                },
              )
            : HomeScreen(
                key: const ValueKey('home'),
                isDark: _isDark,
                language: _language,
                onDarkChanged: _setDark,
                onLanguageChanged: _setLanguage,
                onReplaySplash: _replaySplash,
              ),
      ),
    );
  }
}
