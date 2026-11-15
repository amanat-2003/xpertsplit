import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_logger.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_validators.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/password_field.dart';
import 'widgets/submit_button.dart';

/// Two steps on one screen: 1) send the email code, 2) enter code + new password.
class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  static const int _resendWaitSeconds = 60;

  final _formKey = GlobalKey<FormState>();
  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  late final AuthProvider _auth;
  Timer? _resendTimer;
  bool _codeSent = false;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    // Kept so dispose() can use it without a BuildContext.
    _auth = context.read<AuthProvider>();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _emailController.dispose();
    _codeController.dispose();
    _passwordController.dispose();
    _auth.endPasswordReset();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _secondsLeft = _resendWaitSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _sendCode() async {
    final error = AuthValidators.email(_emailController.text);
    if (error != null) {
      _formKey.currentState!.validate();
      return;
    }
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    final ok = await _auth.sendResetCode(_emailController.text.trim());
    if (!ok || !mounted) return;
    appLogger.logBlue('ResetPasswordScreen: code step shown');
    setState(() => _codeSent = true);
    _startResendTimer();
  }

  Future<void> _resetPassword() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    await _auth.resetPassword(
      email: _emailController.text.trim(),
      code: _codeController.text.trim(),
      newPassword: _passwordController.text,
    );
    // On success the router moves to Home by itself.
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
              showBack: true,
              title: 'Reset password',
              subtitle: _codeSent
                  ? 'Enter the code we emailed you and a new password'
                  : 'We will email you an 8-digit code',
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
                          AuthTextField(
                            controller: _emailController,
                            label: 'Email',
                            validator: AuthValidators.email,
                            keyboardType: TextInputType.emailAddress,
                            enabled: !_codeSent,
                          ),
                          const SizedBox(height: 16),
                          if (!_codeSent)
                            SubmitButton(
                              label: 'Send code',
                              onPressed: _sendCode,
                            )
                          else ...[
                            AuthTextField(
                              controller: _codeController,
                              label: '8-digit code',
                              validator: AuthValidators.code,
                              keyboardType: TextInputType.number,
                              maxLength: AuthValidators.codeLength,
                            ),
                            const SizedBox(height: 16),
                            PasswordField(
                              controller: _passwordController,
                              label: 'New password',
                              onSubmitted: _resetPassword,
                            ),
                            const SizedBox(height: 24),
                            SubmitButton(
                              label: 'Reset password',
                              onPressed: _resetPassword,
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: _secondsLeft > 0 ? null : _sendCode,
                              child: Text(
                                _secondsLeft > 0
                                    ? 'Resend code in ${_secondsLeft}s'
                                    : 'Resend code',
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                _resendTimer?.cancel();
                                setState(() {
                                  _codeSent = false;
                                  _secondsLeft = 0;
                                });
                              },
                              child: const Text('Change email'),
                            ),
                          ],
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
