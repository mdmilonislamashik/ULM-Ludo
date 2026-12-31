import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class GuestDataService {
  static const _gameKey = 'ulm_ludo_saved_game_v1';
  static const _languageKey = 'ulm_ludo_language_v1';
  static const _notificationsKey = 'ulm_ludo_notifications_v1';
  static const _soundKey = 'ulm_ludo_sound_enabled_v1';
  static const _customizationKey = 'ulm_ludo_customization_v1';

  static Future<Map<String, dynamic>> loadCustomization() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customizationKey);
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try { final value = jsonDecode(raw); return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{}; } catch (_) { return <String, dynamic>{}; }
  }
  static Future<void> saveCustomization(Map<String, dynamic> settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_customizationKey, jsonEncode(settings));
  }

  static Future<void> saveGame(Map<String, dynamic> snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_gameKey, jsonEncode(snapshot));
  }

  static Future<Map<String, dynamic>?> loadGame() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_gameKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      await prefs.remove(_gameKey);
      return null;
    }
  }

  static Future<void> clearGame() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_gameKey);
  }

  static Future<String> loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_languageKey) == 'en' ? 'en' : 'bn';
  }

  static Future<void> saveLanguage(String language) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, language == 'en' ? 'en' : 'bn');
  }

  static Future<bool> loadSoundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_soundKey) ?? true;
  }

  static Future<void> saveSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundKey, enabled);
  }

  static Future<void> addNotification(String message, {Map<String, dynamic>? actionData}) async {
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList(_notificationsKey) ?? <String>[];
    // Socket room snapshots can repeat; suppress identical notices within 30 seconds.
    if (items.isNotEmpty) {
      try {
        final latest = jsonDecode(items.first);
        final latestTime = DateTime.tryParse(latest['time']?.toString() ?? '');
        if (latest['message'] == message &&
            latestTime != null &&
            DateTime.now().difference(latestTime).inSeconds.abs() < 30) {
          return;
        }
      } catch (_) {
        // Ignore a malformed previous item and continue storing the new notice.
      }
    }
    items.insert(0, jsonEncode({
      'message': message,
      'time': DateTime.now().toIso8601String(),
      if (actionData != null) 'actionData': actionData,
    }));
    if (items.length > 60) items.removeRange(60, items.length);
    await prefs.setStringList(_notificationsKey, items);
  }

  static Future<List<Map<String, dynamic>>> loadNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final items = prefs.getStringList(_notificationsKey) ?? <String>[];
    return items.map((raw) {
      try {
        final value = jsonDecode(raw);
        return value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
      } catch (_) {
        return <String, dynamic>{};
      }
    }).where((item) => item.isNotEmpty).toList();
  }

  static Future<void> clearNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_notificationsKey);
  }
}
