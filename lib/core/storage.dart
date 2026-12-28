import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/qr_models.dart';
import 'i18n.dart';

abstract final class QrStorage {
  static const _lastContentKey = 'qr_studio_last_content_v1';
  static const _historyKey = 'qr_studio_history_v1';
  static const _themeKey = 'qr_studio_dark_mode_v1';
  static const _langKey = 'qr_studio_lang_v1';

  static Future<String?> loadLastContent() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_lastContentKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> saveLastContent(String value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastContentKey, value);
    } catch (_) {}
  }

  static Future<bool> loadDarkMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(_themeKey) ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> saveDarkMode(bool isDark) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_themeKey, isDark);
    } catch (_) {}
  }

  static Future<AppLanguage> loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final code = prefs.getString(_langKey);
      return AppLanguage.values.firstWhere(
        (l) => l.code == code,
        orElse: () => AppLanguage.en,
      );
    } catch (_) {
      return AppLanguage.en;
    }
  }

  static Future<void> saveLanguage(AppLanguage lang) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_langKey, lang.code);
    } catch (_) {}
  }

  static Future<List<SavedQrItem>> loadHistory() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_historyKey);
      if (raw == null || raw.isEmpty) return [];
      final list = jsonDecode(raw) as List<dynamic>;
      final items = <SavedQrItem>[];
      for (final entry in list) {
        if (entry is Map<String, dynamic>) {
          final parsed = SavedQrItem.fromJson(entry);
          if (parsed != null) items.add(parsed);
        }
      }
      return items;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveHistory(List<SavedQrItem> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(items.map((e) => e.toJson()).toList());
      await prefs.setString(_historyKey, encoded);
    } catch (_) {}
  }
}
