import 'package:flutter/material.dart';

/// Bottom sheet with one text field for the optional link (plain text:
/// a URL, an order number, anything). Returns the new text, '' to clear, or
/// null when dismissed.
Future<String?> showLinkSheet(BuildContext context, {String? current}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _LinkSheet(current: current),
  );
}

class _LinkSheet extends StatefulWidget {
  const _LinkSheet({this.current});

  final String? current;

  @override
  State<_LinkSheet> createState() => _LinkSheetState();
}

class _LinkSheetState extends State<_LinkSheet> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.current,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      // Lifts the sheet above the keyboard.
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add a link', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'A receipt, order page, map link or any note.',
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            maxLength: 500,
            minLines: 1,
            maxLines: 3,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(labelText: 'Link'),
            onSubmitted: (text) => Navigator.pop(context, text.trim()),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (widget.current != null)
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, ''),
                    child: const Text('Clear'),
                  ),
                ),
              if (widget.current != null) const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, _controller.text.trim()),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
