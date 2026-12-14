import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Beaches the user opened from Search, newest first. Shown on the Search tab when the
/// box is empty, instead of listing every beach. Saved on the phone only.
class RecentSearches {
  RecentSearches._();
  static final instance = RecentSearches._();

  static const _key = 'recentSearches';
  static const max = 8;

  /// Beach slugs, newest first.
  final slugs = ValueNotifier<List<String>>(const []);

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      slugs.value = prefs.getStringList(_key) ?? const [];
    } catch (_) {}
  }

  /// Put [slug] at the top (moving it up if it was already there).
  Future<void> add(String slug) async {
    slugs.value = [slug, ...slugs.value.where((s) => s != slug)].take(max).toList();
    await _save();
  }

  Future<void> remove(String slug) async {
    slugs.value = slugs.value.where((s) => s != slug).toList();
    await _save();
  }

  Future<void> clear() async {
    slugs.value = const [];
    await _save();
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_key, slugs.value);
    } catch (_) {}
  }
}
