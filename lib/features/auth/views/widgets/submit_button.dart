import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/loading_button.dart';
import '../../providers/auth_provider.dart';

/// Main-action button that follows the auth loading state.
/// Only this widget rebuilds when the loading state changes.
class SubmitButton extends StatelessWidget {
  const SubmitButton({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Selector<AuthProvider, bool>(
      selector: (_, auth) => auth.isLoading,
      builder: (context, isLoading, _) => LoadingButton(
        label: label,
        onPressed: onPressed,
        isLoading: isLoading,
      ),
    );
  }
}
