import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_logger.dart';
import '../providers/auth_provider.dart';
import '../utils/auth_validators.dart';
import 'widgets/auth_header.dart';
import 'widgets/auth_text_field.dart';
import 'widgets/submit_button.dart';

/// Step after sign-up (or after signing in with an unverified account): enter
/// the emailed code. A code was just sent, so the resend cooldown starts now.
class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key, required this.email});

  final String email;

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  static const int _resendWaitSeconds = 60;

  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  Timer? _resendTimer;
  int _secondsLeft = 0;

  @override
  void initState() {
    super.initState();
    appLogger.logBlue('VerifyEmailScreen: opened for ${widget.email}');
    _startResendTimer();
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    _secondsLeft = _resendWaitSeconds;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _secondsLeft--);
      if (_secondsLeft <= 0) timer.cancel();
    });
  }

  Future<void> _verify() async {
    if (!_formKey.currentState!.validate()) {
      appLogger.logYellow('VerifyEmailScreen: code failed validation');
      return;
    }
    HapticFeedback.lightImpact();
    FocusScope.of(context).unfocus();
    appLogger.logBlue('VerifyEmailScreen: verify tapped');
    await context.read<AuthProvider>().verifySignUp(
      email: widget.email,
      code: _codeController.text.trim(),
    );
    // On success the router moves to Home by itself.
  }

  Future<void> _resend() async {
    HapticFeedback.lightImpact();
    appLogger.logBlue('VerifyEmailScreen: resend tapped');
    final ok = await context.read<AuthProvider>().resendSignUpCode(
      widget.email,
    );
    if (!ok || !mounted) return;
    _startResendTimer();
    setState(() {});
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
              title: 'Verify your email',
              subtitle: 'We emailed an 8-digit code to ${widget.email}',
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
                            controller: _codeController,
                            label: '8-digit code',
                            validator: AuthValidators.code,
                            keyboardType: TextInputType.number,
                            maxLength: AuthValidators.codeLength,
                          ),
                          const SizedBox(height: 24),
                          SubmitButton(label: 'Verify', onPressed: _verify),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _secondsLeft > 0 ? null : _resend,
                            child: Text(
                              _secondsLeft > 0
                                  ? 'Resend code in ${_secondsLeft}s'
                                  : 'Resend code',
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
