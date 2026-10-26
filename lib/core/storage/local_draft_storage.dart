import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class LocalDraftStorage {
  Future<Map<String, dynamic>?> getOnboardingDraft();
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft);
  Future<void> clearOnboardingDraft();

  Future<String?> getPreferredLanguage();
  Future<void> setPreferredLanguage(String lang);
}

class SharedPreferencesDraftStorage implements LocalDraftStorage {
  static const String _keyDraft = 'sevanest_onboarding_draft';
  static const String _keyLang = 'sevanest_preferred_language';

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyDraft);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyDraft, jsonEncode(draft));
  }

  @override
  Future<void> clearOnboardingDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyDraft);
  }

  @override
  Future<String?> getPreferredLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyLang);
  }

  @override
  Future<void> setPreferredLanguage(String lang) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLang, lang);
  }
}
