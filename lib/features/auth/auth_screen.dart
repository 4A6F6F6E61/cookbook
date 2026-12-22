import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:una/una.dart';

import '../../app/l10n/app_strings.dart';
import '../../app/l10n/locale_controller.dart';

enum _AuthMode { signIn, signUp }

class AuthScreen extends StatefulWidget {
  const AuthScreen({this.localeController, super.key});

  final LocaleController? localeController;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<UnaFormState>();
  _AuthMode _mode = _AuthMode.signIn;
  bool _submitting = false;
  String? _errorMessage;

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.saveAndValidate()) return;

    final email = (form.value['email'] as String? ?? '').trim();
    final password = form.value['password'] as String? ?? '';
    final s = AppStrings.of(context);

    setState(() {
      _submitting = true;
      _errorMessage = null;
    });

    try {
      final auth = Supabase.instance.client.auth;
      if (_mode == _AuthMode.signIn) {
        await auth.signInWithPassword(email: email, password: password);
      } else {
        final response = await auth.signUp(email: email, password: password);
        if (mounted && response.session == null) {
          UnaToaster.of(context).show(
            UnaToast(
              variant: UnaToastVariant.success,
              title: Text(s.accountCreated),
              description: Text(s.accountCreatedDesc),
            ),
          );
          setState(() => _mode = _AuthMode.signIn);
        }
      }
    } on AuthException catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = UnaTheme.of(context);
    final scheme = theme.colorScheme;
    final s = AppStrings.of(context);

    return UnaScaffold(
      body: UnaPageContainer(
        scrollable: true,
        maxWidth: 460,
        child: UnaColumn(
          gap: GapSize.xl,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.localeController != null)
              Align(
                alignment: Alignment.centerRight,
                child: UnaSegmentedControl<String>(
                  value: widget.localeController!.languageCode,
                  onChanged: widget.localeController!.setLanguageCode,
                  segments: const [
                    UnaSegment(value: 'de', label: Text('Deutsch')),
                    UnaSegment(value: 'en', label: Text('English')),
                  ],
                ),
              ),
            UnaColumn(
              gap: GapSize.sm,
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                const UnaIconTile(
                  size: 60,
                  iconSize: 30,
                  icon: PhosphorIcon(PhosphorIconsFill.cookingPot),
                ),
                const Gap.xs(),
                Text(
                  s.appTitle,
                  style: theme.textTheme.h1,
                  textAlign: TextAlign.center,
                ),
                Text(
                  s.authSubtitle,
                  style: theme.textTheme.muted,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            UnaCard(
              title: Text(
                _mode == _AuthMode.signIn ? s.welcomeBack : s.createAccount,
              ),
              description: Text(
                _mode == _AuthMode.signIn ? s.signInDesc : s.signUpDesc,
              ),
              child: UnaForm(
                key: _formKey,
                child: UnaColumn(
                  gap: GapSize.lg,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    UnaSegmentedControl<_AuthMode>(
                      value: _mode,
                      onChanged: (value) => setState(() {
                        _mode = value;
                        _errorMessage = null;
                      }),
                      segments: [
                        UnaSegment(
                          value: _AuthMode.signIn,
                          label: Text(s.signIn),
                        ),
                        UnaSegment(
                          value: _AuthMode.signUp,
                          label: Text(s.createAccount),
                        ),
                      ],
                    ),
                    if (_errorMessage != null)
                      UnaAlert.destructive(
                        icon: const PhosphorIcon(
                          PhosphorIconsRegular.warningCircle,
                        ),
                        title: Text(s.authFailed),
                        description: Text(_errorMessage!),
                      ),
                    UnaTextFormField(
                      id: 'email',
                      label: Text(s.email),
                      placeholder: Text(s.emailPlaceholder),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        final trimmed = v.trim();
                        if (trimmed.isEmpty || !trimmed.contains('@')) {
                          return s.emailInvalid;
                        }
                        return null;
                      },
                    ),
                    UnaTextFormField.password(
                      id: 'password',
                      label: Text(s.password),
                      placeholder: const Text('••••••••'),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      validator: (v) {
                        if (v.length < 6) {
                          return s.passwordTooShort;
                        }
                        return null;
                      },
                    ),
                    UnaButton(
                      expands: true,
                      loading: _submitting,
                      onPressed: _submitting ? null : _submit,
                      child: Text(
                        _mode == _AuthMode.signIn ? s.signIn : s.createAccount,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 4,
              children: [
                PhosphorIcon(
                  PhosphorIconsRegular.shieldCheck,
                  size: 16,
                  color: scheme.mutedForeground,
                ),
                Text(
                  s.privacyBadge,
                  style: theme.textTheme.caption,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
