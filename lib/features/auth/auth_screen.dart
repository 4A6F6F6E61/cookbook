import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:una/una.dart';

enum _AuthMode { signIn, signUp }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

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
            const UnaToast(
              variant: UnaToastVariant.success,
              title: Text('Account created'),
              description: Text(
                'Check your email to confirm your account, then sign in.',
              ),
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

    return UnaScaffold(
      body: UnaPageContainer(
        scrollable: true,
        maxWidth: 460,
        child: UnaColumn(
          gap: GapSize.xl,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Gap.lg(),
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
                  'Atelier Cookbook',
                  style: theme.textTheme.h1,
                  textAlign: TextAlign.center,
                ),
                Text(
                  'Your recipes, live nutrition, weekly meal plans, and smart grocery lists — synced with Supabase.',
                  style: theme.textTheme.muted,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
            UnaCard(
              title: Text(
                _mode == _AuthMode.signIn ? 'Welcome back' : 'Create account',
              ),
              description: Text(
                _mode == _AuthMode.signIn
                    ? 'Sign in with your Super account to access your cookbook.'
                    : 'Start building your personal cookbook and meal planner.',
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
                      segments: const [
                        UnaSegment(
                          value: _AuthMode.signIn,
                          label: Text('Sign in'),
                        ),
                        UnaSegment(
                          value: _AuthMode.signUp,
                          label: Text('Create account'),
                        ),
                      ],
                    ),
                    if (_errorMessage != null)
                      UnaAlert.destructive(
                        icon: const PhosphorIcon(
                          PhosphorIconsRegular.warningCircle,
                        ),
                        title: const Text('Authentication failed'),
                        description: Text(_errorMessage!),
                      ),
                    UnaTextFormField(
                      id: 'email',
                      label: const Text('Email'),
                      placeholder: const Text('chef@example.com'),
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      validator: (v) {
                        final trimmed = v.trim();
                        if (trimmed.isEmpty || !trimmed.contains('@')) {
                          return 'Enter a valid email address';
                        }
                        return null;
                      },
                    ),
                    UnaTextFormField.password(
                      id: 'password',
                      label: const Text('Password'),
                      placeholder: const Text('••••••••'),
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      validator: (v) {
                        if (v.length < 6) {
                          return 'Password must be at least 6 characters';
                        }
                        return null;
                      },
                    ),
                    UnaButton(
                      expands: true,
                      loading: _submitting,
                      onPressed: _submitting ? null : _submit,
                      child: Text(
                        _mode == _AuthMode.signIn
                            ? 'Sign in'
                            : 'Create account',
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
                  'Private by default · Row-level security enabled',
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
