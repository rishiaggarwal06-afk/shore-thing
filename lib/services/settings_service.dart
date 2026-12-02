import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Light, dark, or follow the iPhone's own setting.
enum Appearance { automatic, light, dark }

/// The user's settings, saved on the phone only (nothing is sent anywhere).
/// Screens listen to [appearance] and the app switches colours when it changes.
class SettingsService {
  SettingsService._();
  static final instance = SettingsService._();

  static const _key = 'appearance';

  /// Light unless the user picks otherwise in Settings.
  final appearance = ValueNotifier<Appearance>(Appearance.light);

  /// Read the saved choice (call once at start-up).
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key);
      appearance.value = Appearance.values.firstWhere((a) => a.name == saved, orElse: () => Appearance.light);
    } catch (_) {
      // No saved settings (or storage unavailable): keep Light.
    }
  }

  Future<void> setAppearance(Appearance a) async {
    appearance.value = a;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, a.name);
    } catch (_) {}
  }
}
