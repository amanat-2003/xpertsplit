import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_links.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/utils/open_link.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_validators.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_mode_toggle.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/password_field.dart';
import 'widgets/submit_button.dart';

/// Sign in and sign up share one form. The controllers live here, so
/// switching mode never clears what the user already typed.
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isSignUp = false;
  late final _privacyTap = TapGestureRecognizer()
    ..onTap = () => openLink(AppLinks.privacyPolicy);

  @override
  void dispose() {
    _privacyTap.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();

    final auth = context.read<AuthProvider>();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final step = _isSignUp
        ? await auth.signUp(
            name: _nameController.text.trim(),
            email: email,
            password: password,
          )
        : await auth.signIn(email: email, password: password);
    if (!mounted) return;
    // AuthStep.done: the router moves to Home by itself.
    if (step == AuthStep.needsVerification) {
      appLogger.logOrange('AuthScreen: -> verify email ($email)');
      context.push(AppRoutes.verifyEmail, extra: email);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AuthHeader(
              title: _isSignUp ? 'Create account' : 'Welcome back',
              subtitle: _isSignUp
                  ? 'Sign up to start splitting expenses'
                  : 'Sign in to continue',
            ),
            SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AuthModeToggle(
                            isSignUp: _isSignUp,
                            onChanged: (value) =>
                                setState(() => _isSignUp = value),
                          ),
                          const SizedBox(height: 24),
                          // Name field slides in and out instead of popping.
                          AnimatedSize(
                            duration: const Duration(milliseconds: 220),
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child: _isSignUp
                                ? Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: AuthTextField(
                                      controller: _nameController,
                                      label: 'Name',
                                      validator: AuthValidators.name,
                                      keyboardType: TextInputType.name,
                                    ),
                                  )
                                : const SizedBox(width: double.infinity),
                          ),
                          AuthTextField(
                            controller: _emailController,
                            label: 'Email',
                            validator: AuthValidators.email,
                            keyboardType: TextInputType.emailAddress,
                          ),
                          const SizedBox(height: 16),
                          PasswordField(
                            controller: _passwordController,
                            onSubmitted: _submit,
                          ),
                          if (!_isSignUp)
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => context.push(
                                  AppRoutes.resetPassword,
                                  extra: _emailController.text.trim(),
                                ),
                                child: const Text('Forgot password?'),
                              ),
                            )
                          else
                            const SizedBox(height: 16),
                          const SizedBox(height: 8),
                          SubmitButton(
                            label: _isSignUp ? 'Create account' : 'Sign in',
                            onPressed: _submit,
                          ),
                          if (_isSignUp)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text.rich(
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall,
                                TextSpan(
                                  text: 'By signing up you agree to the ',
                                  children: [
                                    TextSpan(
                                      text: 'Privacy Policy',
                                      style: TextStyle(
                                        decoration: TextDecoration.underline,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.primary,
                                      ),
                                      recognizer: _privacyTap,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
