import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:una/una.dart';

import 'app/app.dart';
import 'app/config/supabase_config.dart';
import 'app/l10n/locale_controller.dart';
import 'app/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Future.wait([
    LiquidGlass.initialize(),
    initializeDateFormatting('de'),
    initializeDateFormatting('en'),
    Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    ),
  ]);

  final themeController = ThemeController();
  final localeController = LocaleController();
  await Future.wait([
    themeController.load(),
    localeController.load(),
  ]);

  // Warm up Geist font weights to avoid layout shift on first frame.
  GoogleFonts.geist(fontWeight: FontWeight.w400);
  GoogleFonts.geist(fontWeight: FontWeight.w500);
  GoogleFonts.geist(fontWeight: FontWeight.w600);
  GoogleFonts.geist(fontWeight: FontWeight.w700);
  try {
    await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 2));
  } on TimeoutException {
    // Proceed with platform fallback if offline.
  }

  runApp(
    CookbookApp(
      themeController: themeController,
      localeController: localeController,
    ),
  );
}
