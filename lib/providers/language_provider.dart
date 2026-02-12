import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  bool _isSinhala = true;
  static const String _langKey = 'is_sinhala';

  bool get isSinhala => _isSinhala;

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    _isSinhala = prefs.getBool(_langKey) ?? true;
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    _isSinhala = !_isSinhala;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_langKey, _isSinhala);
    notifyListeners();
  }

  /// Get text based on current language
  String getText(String sinhala, String english) {
    return _isSinhala ? sinhala : english;
  }
}
