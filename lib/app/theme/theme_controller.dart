import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:una/una.dart';

enum CookbookStylePreset {
  fluid('Fluid', 'Soft glass & lively springs'),
  crisp('Crisp', 'Clean borders & refined spacing'),
  pebble('Pebble', 'Soft rounded pills & warm feel'),
  sharp('Sharp', 'Tight corners & compact layout');

  const CookbookStylePreset(this.label, this.description);
  final String label;
  final String description;

  StyleTokens get tokens => switch (this) {
        CookbookStylePreset.fluid => StyleTokens.fluid,
        CookbookStylePreset.crisp => StyleTokens.crisp,
        CookbookStylePreset.pebble => StyleTokens.pebble,
        CookbookStylePreset.sharp => StyleTokens.sharp,
      };

  static CookbookStylePreset fromName(String? name) {
    return CookbookStylePreset.values.firstWhere(
      (preset) => preset.name == name,
      orElse: () => CookbookStylePreset.fluid,
    );
  }
}

class ThemeController extends ChangeNotifier {
  ThemeController({
    UnaThemeMode initialThemeMode = UnaThemeMode.system,
    ColorSchemes initialColorScheme = ColorSchemes.ember,
    CookbookStylePreset initialStylePreset = CookbookStylePreset.fluid,
  })  : _themeMode = initialThemeMode,
        _colorScheme = initialColorScheme,
        _stylePreset = initialStylePreset {
    _rebuildThemes();
  }

  static const _keyThemeMode = 'cookbook_theme_mode';
  static const _keyColorScheme = 'cookbook_color_scheme';
  static const _keyStylePreset = 'cookbook_style_preset';

  static final UnaTextTheme _textTheme = UnaTextTheme.fromGoogleFont(
    GoogleFonts.geist,
  );

  UnaThemeMode _themeMode;
  ColorSchemes _colorScheme;
  CookbookStylePreset _stylePreset;

  late UnaThemeData _lightTheme;
  late UnaThemeData _darkTheme;

  UnaThemeMode get themeMode => _themeMode;
  ColorSchemes get colorScheme => _colorScheme;
  CookbookStylePreset get stylePreset => _stylePreset;

  UnaThemeData get lightTheme => _lightTheme;
  UnaThemeData get darkTheme => _darkTheme;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final modeName = prefs.getString(_keyThemeMode);
    final schemeName = prefs.getString(_keyColorScheme);
    final styleName = prefs.getString(_keyStylePreset);

    _themeMode = UnaThemeMode.values.firstWhere(
      (m) => m.name == modeName,
      orElse: () => UnaThemeMode.system,
    );
    _colorScheme = ColorSchemes.values.firstWhere(
      (s) => s.name == schemeName,
      orElse: () => ColorSchemes.ember,
    );
    _stylePreset = CookbookStylePreset.fromName(styleName);
    _rebuildThemes();
    notifyListeners();
  }

  Future<void> setThemeMode(UnaThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyThemeMode, mode.name);
  }

  Future<void> setColorScheme(ColorSchemes scheme) async {
    if (_colorScheme == scheme) return;
    _colorScheme = scheme;
    _rebuildThemes();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyColorScheme, scheme.name);
  }

  Future<void> setStylePreset(CookbookStylePreset preset) async {
    if (_stylePreset == preset) return;
    _stylePreset = preset;
    _rebuildThemes();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyStylePreset, preset.name);
  }

  void _rebuildThemes() {
    _lightTheme = UnaThemeData(
      brightness: Brightness.light,
      style: _stylePreset.tokens,
      colorScheme: _colorScheme.of(Brightness.light),
      chartPalette: UnaChartPalette.multicolor,
      textTheme: _textTheme,
    );
    _darkTheme = UnaThemeData(
      brightness: Brightness.dark,
      style: _stylePreset.tokens,
      colorScheme: _colorScheme.of(Brightness.dark),
      chartPalette: UnaChartPalette.multicolor,
      textTheme: _textTheme,
    );
  }
}
