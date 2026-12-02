import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sevanest_worker_app/core/security/token_storage.dart';

abstract interface class LocalDraftStorage {
  Future<Map<String, dynamic>?> getOnboardingDraft();
  Future<void> saveOnboardingDraft(Map<String, dynamic> draft);
  Future<void> clearOnboardingDraft();

  Future<String?> getPreferredLanguage();
  Future<void> setPreferredLanguage(String lang);

  Future<bool> isFirstLaunchCompleted();
  Future<void> setFirstLaunchCompleted();
}

class SharedPreferencesDraftStorage implements LocalDraftStorage {
  SharedPreferencesDraftStorage({this.tokenStorage});

  final TokenStorage? tokenStorage;
  static const String _keyDraft = 'sevanest_onboarding_draft';
  static const String _keyLang = 'sevanest_preferred_language';
  static const String _keyFirstLaunch = 'sevanest_first_launch_completed';

  Future<String> _getDraftKey() async {
    final workerId = await tokenStorage?.getWorkerId();
    if (workerId != null && workerId.trim().isNotEmpty) {
      return '${_keyDraft}_${workerId.trim()}';
    }
    return _keyDraft;
  }

  @override
  Future<Map<String, dynamic>?> getOnboardingDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final scopedKey = await _getDraftKey();
    var raw = prefs.getString(scopedKey);
    if (raw == null && scopedKey != _keyDraft) {
      raw = prefs.getString(_keyDraft);
    }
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
    final scopedKey = await _getDraftKey();
    await prefs.setString(scopedKey, jsonEncode(draft));
    if (scopedKey != _keyDraft) {
      await prefs.remove(_keyDraft);
    }
  }

  @override
  Future<void> clearOnboardingDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final scopedKey = await _getDraftKey();
    if (scopedKey != _keyDraft) {
      await prefs.remove(scopedKey);
    }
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

  @override
  Future<bool> isFirstLaunchCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyFirstLaunch) ?? false;
  }

  @override
  Future<void> setFirstLaunchCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyFirstLaunch, true);
  }
}
