import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/widgets/person_avatar.dart';
import '../../providers/expense_form_provider.dart';

/// "With you and: [chip] [chip] type a name..." as ONE row. The label stays
/// fixed and the chips scroll sideways, so many friends never push the form
/// down. "Me" is fixed in the label; the text field filters the friend list
/// (see ParticipantSuggestions).
class ParticipantsField extends StatefulWidget {
  const ParticipantsField({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onSubmitted,
    required this.onDone,
    this.autofocus = false,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  /// Leaves the friend list (unfocus + clear the text).
  final VoidCallback onDone;
  final bool autofocus;

  @override
  State<ParticipantsField> createState() => _ParticipantsFieldState();
}

class _ParticipantsFieldState extends State<ParticipantsField> {
  final ScrollController _scroll = ScrollController();
  int _lastChipCount = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Keep the newest chip and the text field in view after adding a friend.
  void _scrollToEndIfChipsChanged(int count) {
    if (count == _lastChipCount) return;
    final grew = count > _lastChipCount;
    _lastChipCount = count;
    if (!grew) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 8, 6),
        child: Row(
          children: [
            Expanded(
              child: Consumer<ExpenseFormProvider>(
                builder: (context, form, _) {
                  final friends = form.participants
                      .where((p) => !p.isSelf)
                      .toList();
                  _scrollToEndIfChipsChanged(friends.length);
                  return SingleChildScrollView(
                    controller: _scroll,
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        Text.rich(
                          TextSpan(
                            style: theme.textTheme.bodyLarge,
                            children: const [
                              TextSpan(text: 'With '),
                              TextSpan(
                                text: 'you',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              TextSpan(text: ' and:'),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const SizedBox(width: 8),
                        for (final p in friends)
                          Padding(
                            key: ValueKey(p.id),
                            padding: const EdgeInsets.only(right: 8),
                            child: InputChip(
                              avatar: PersonAvatar(
                                name: p.name,
                                colorKey: p.id,
                                radius: 12,
                              ),
                              // Long names ellipsize instead of widening forever.
                              label: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 160,
                                ),
                                child: Text(
                                  p.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              onDeleted: () => form.removeParticipant(p),
                              deleteButtonTooltipMessage: 'Remove ${p.name}',
                            ),
                          ),
                        SizedBox(
                          width: 150,
                          child: TextField(
                            controller: widget.controller,
                            focusNode: widget.focusNode,
                            autofocus: widget.autofocus,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.done,
                            onChanged: widget.onChanged,
                            onSubmitted: widget.onSubmitted,
                            decoration: InputDecoration(
                              hintText: friends.isEmpty
                                  ? 'Enter a name'
                                  : 'Add more',
                              isDense: true,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            // The only way out of the friend list without picking someone.
            ListenableBuilder(
              listenable: widget.focusNode,
              builder: (context, _) => widget.focusNode.hasFocus
                  ? TextButton(
                      onPressed: widget.onDone,
                      child: const Text('Done'),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}
