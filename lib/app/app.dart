import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:una/una.dart';

import '../data/repositories/cookbook_repository.dart';
import '../data/state/cookbook_store.dart';
import '../features/auth/auth_screen.dart';
import '../features/shell/app_shell.dart';
import 'theme/theme_controller.dart';

class CookbookApp extends StatefulWidget {
  const CookbookApp({
    required this.themeController,
    super.key,
  });

  final ThemeController themeController;

  @override
  State<CookbookApp> createState() => _CookbookAppState();
}

class _CookbookAppState extends State<CookbookApp> {
  late final CookbookStore _store;
  late final StreamSubscription<AuthState> _authSub;
  Session? _session;

  @override
  void initState() {
    super.initState();
    final client = Supabase.instance.client;
    _store = CookbookStore(CookbookRepository(client));
    _session = client.auth.currentSession;

    _authSub = client.auth.onAuthStateChange.listen((data) {
      final nextSession = data.session;
      final changedUser = _session?.user.id != nextSession?.user.id;
      setState(() => _session = nextSession);
      if (nextSession == null) {
        _store.clear();
      } else if (changedUser) {
        _store.clear();
        _store.loadAll();
      }
    });
  }

  @override
  void dispose() {
    _authSub.cancel();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (context, _) {
        return UnaApp(
          title: 'Atelier Cookbook',
          theme: widget.themeController.lightTheme,
          darkTheme: widget.themeController.darkTheme,
          themeMode: widget.themeController.themeMode,
          home: _session == null
              ? const AuthScreen()
              : AppShell(
                  store: _store,
                  themeController: widget.themeController,
                ),
        );
      },
    );
  }
}
