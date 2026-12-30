import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../commerce/presentation/commerce_ui.dart';
import '../application/auth_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    final s = AppLocalizations.of(context);
    final name = TextEditingController();
    final email = TextEditingController(text: _email.text);
    final password = TextEditingController();
    final confirmation = TextEditingController();
    try {
      final repository = ref.read(authRepositoryProvider);
      final result = await showSaveDialog(
        context,
        SaveDialog(
          title: s.text('createAccount'),
          fields: [
            TextFormField(
              controller: name,
              decoration: InputDecoration(labelText: s.text('name')),
              validator: (v) => requiredText(v, s),
            ),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: s.text('email')),
              validator: (v) =>
                  v == null || !v.contains('@') ? s.text('invalidEmail') : null,
            ),
            TextFormField(
              controller: password,
              obscureText: true,
              decoration: InputDecoration(labelText: s.text('password')),
              validator: (v) =>
                  v == null || v.length < 12 ? s.text('invalidPassword') : null,
            ),
            TextFormField(
              controller: confirmation,
              obscureText: true,
              decoration: InputDecoration(labelText: s.text('confirmPassword')),
              validator: (v) =>
                  v != password.text ? s.text('passwordMismatch') : null,
            ),
          ],
          save: () async {
            await repository.register(
              name: name.text.trim(),
              email: email.text.trim(),
              password: password.text,
              passwordConfirmation: confirmation.text,
            );
          },
        ),
      );
      if (mounted && result == true) {
        ref.invalidate(authControllerProvider);
        context.go('/');
      }
    } finally {
      name.dispose();
      email.dispose();
      password.dispose();
      confirmation.dispose();
    }
  }

  Future<void> _reset({required bool finish}) async {
    final s = AppLocalizations.of(context);
    final email = TextEditingController(text: _email.text);
    final token = TextEditingController();
    final password = TextEditingController();
    final confirmation = TextEditingController();
    final repository = ref.read(authRepositoryProvider);
    try {
      final result = await showSaveDialog(
        context,
        SaveDialog(
          title: s.text(finish ? 'resetPassword' : 'forgotPassword'),
          fields: [
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: s.text('email')),
              validator: (v) =>
                  v == null || !v.contains('@') ? s.text('invalidEmail') : null,
            ),
            if (finish) ...[
              TextFormField(
                controller: token,
                decoration: InputDecoration(labelText: s.text('resetToken')),
                validator: (v) => requiredText(v, s),
              ),
              TextFormField(
                controller: password,
                obscureText: true,
                decoration: InputDecoration(labelText: s.text('password')),
                validator: (v) => v == null || v.length < 12
                    ? s.text('invalidPassword')
                    : null,
              ),
              TextFormField(
                controller: confirmation,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: s.text('confirmPassword'),
                ),
                validator: (v) =>
                    v != password.text ? s.text('passwordMismatch') : null,
              ),
            ],
          ],
          save: () async {
            if (finish) {
              await repository.resetPassword(
                token: token.text.trim(),
                email: email.text.trim(),
                password: password.text,
                confirmation: confirmation.text,
              );
            } else {
              await repository.requestPasswordReset(email.text);
            }
          },
        ),
      );
      if (mounted && result == true && !finish) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(s.text('resetSent'))));
      }
    } finally {
      email.dispose();
      token.dispose();
      password.dispose();
      confirmation.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final auth = ref.watch(authControllerProvider);
    ref.listen(authControllerProvider, (_, next) {
      if (next.hasValue && next.value != null) context.go('/');
    });

    return Scaffold(
      appBar: AppBar(title: Text(strings.text('appName'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      strings.text('welcome'),
                      style: Theme.of(context).textTheme.displaySmall,
                    ),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: strings.text('email'),
                      ),
                      validator: (value) {
                        if (value == null || !value.contains('@')) {
                          return strings.text('invalidEmail');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _password,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: strings.text('password'),
                      ),
                      validator: (value) => value == null || value.isEmpty
                          ? strings.text('required')
                          : null,
                    ),
                    if (auth.hasError) ...[
                      const SizedBox(height: 12),
                      Text(
                        auth.error.toString(),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: auth.isLoading
                          ? null
                          : () {
                              if (_formKey.currentState!.validate()) {
                                ref
                                    .read(authControllerProvider.notifier)
                                    .signIn(_email.text.trim(), _password.text);
                              }
                            },
                      child: auth.isLoading
                          ? const CircularProgressIndicator.adaptive()
                          : Text(strings.text('signIn')),
                    ),
                    TextButton(
                      onPressed: auth.isLoading ? null : _register,
                      child: Text(strings.text('createAccount')),
                    ),
                    TextButton(
                      onPressed: auth.isLoading
                          ? null
                          : () => _reset(finish: false),
                      child: Text(strings.text('forgotPassword')),
                    ),
                    TextButton(
                      onPressed: auth.isLoading
                          ? null
                          : () => _reset(finish: true),
                      child: Text(strings.text('resetPassword')),
                    ),
                    TextButton(
                      onPressed: () => context.go('/'),
                      child: Text(strings.text('continueAsGuest')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
