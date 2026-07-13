import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pds_app/core/ui/ui.dart';

import '../bloc/auth_bloc.dart';
import 'change_password_page.dart';

/// Bloc-driven login. Navigation is entirely the router's job: when the
/// AuthBloc emits AuthAuthenticated the redirect guard leaves this screen
/// (restoring a deep link from ?from= if one was preserved).
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;
    context.read<AuthBloc>().add(AuthLoginRequested(
          username: _usernameController.text.trim(),
          password: _passwordController.text,
        ));
  }

  String? _usernameValidator(String? value) {
    if (value == null || value.trim().isEmpty) return 'Username is required';
    if (value.trim().length < 3) {
      return 'Username must be at least 3 characters';
    }
    return null;
  }

  String? _passwordValidator(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (value.length < 4) return 'Password must be at least 4 characters';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthUnauthenticated && state.message != null) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(state.message!)));
          }
        },
        builder: (context, state) {
          final loading = state is AuthAuthenticating;
          return Center(
            child: SingleChildScrollView(
              padding: PdsSpacing.page,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('Welcome Back', style: PdsType.h1),
                  const SizedBox(height: PdsSpacing.sm),
                  const Text(
                    'Sign in to access your workspace',
                    style: PdsType.muted,
                  ),
                  const SizedBox(height: PdsSpacing.xl),
                  PdsCard(
                    padding: const EdgeInsets.all(PdsSpacing.xl),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PdsInput(
                            label: 'Username',
                            hint: 'you@company.com',
                            controller: _usernameController,
                            validator: _usernameValidator,
                            keyboardType: TextInputType.text,
                            textInputAction: TextInputAction.next,
                            prefixIcon: Icons.person_outline,
                          ),
                          const SizedBox(height: PdsSpacing.lg),
                          PdsInput(
                            label: 'Password',
                            hint: '••••••••',
                            controller: _passwordController,
                            validator: _passwordValidator,
                            obscureText: _obscurePassword,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) {
                              if (!loading) _submit();
                            },
                            prefixIcon: Icons.lock_outline,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                                size: 20,
                                color: PdsColors.mutedForeground,
                              ),
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                            ),
                          ),
                          const SizedBox(height: PdsSpacing.sm),
                          Align(
                            alignment: Alignment.centerRight,
                            child: PdsButton(
                              label: 'Forgot Password?',
                              variant: PdsButtonVariant.link,
                              size: PdsButtonSize.sm,
                              onPressed: loading
                                  ? null
                                  : () => Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              const ChangePasswordPage(),
                                        ),
                                      ),
                            ),
                          ),
                          const SizedBox(height: PdsSpacing.md),
                          PdsButton(
                            label: 'Sign In',
                            size: PdsButtonSize.lg,
                            expand: true,
                            loading: loading,
                            onPressed: loading ? null : _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
