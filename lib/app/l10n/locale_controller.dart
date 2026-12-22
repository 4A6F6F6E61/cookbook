import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleController extends ChangeNotifier {
  LocaleController({Locale initialLocale = const Locale('de')})
      : _locale = initialLocale;

  static const _keyLocale = 'cookbook_locale';
  static const List<Locale> supportedLocales = [Locale('de'), Locale('en')];

  Locale _locale;

  Locale get locale => _locale;
  String get languageCode => _locale.languageCode;
  bool get isGerman => _locale.languageCode == 'de';

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_keyLocale);
    if (saved == 'en' || saved == 'de') {
      _locale = Locale(saved!);
      notifyListeners();
    }
  }

  Future<void> setLanguageCode(String code) async {
    final normalized = code == 'en' ? 'en' : 'de';
    if (_locale.languageCode == normalized) return;
    _locale = Locale(normalized);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLocale, normalized);
  }
}
