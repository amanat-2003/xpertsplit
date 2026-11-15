import 'package:flutter/material.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../people/models/person.dart';

/// One row per person with an amount field (₹ or %), used for unequal splits,
/// percentages and multiple payers. Emits hundredths (paise / basis points);
/// empty or invalid text counts as 0.
class AmountPersonList extends StatefulWidget {
  const AmountPersonList({
    super.key,
    required this.people,
    required this.values,
    required this.onChanged,
    this.suffix = '%',
    this.isPercent = false,
    this.subtitleFor,
  });

  final List<Person> people;

  /// Starting values (hundredths) per person id.
  final Map<String, int> values;
  final void Function(String personId, int hundredths) onChanged;
  final bool isPercent;
  final String suffix;

  /// Optional small line under the name (e.g. the computed rupee amount).
  final String? Function(String personId)? subtitleFor;

  @override
  State<AmountPersonList> createState() => _AmountPersonListState();
}

class _AmountPersonListState extends State<AmountPersonList> {
  late final Map<String, TextEditingController> _controllers = {
    for (final p in widget.people)
      p.id: TextEditingController(
        text: (widget.values[p.id] ?? 0) > 0
            ? Money.plain(widget.values[p.id]!)
            : '',
      ),
  };

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _onText(String id, String text) {
    final parsed = Money.parseHundredths(
      text,
      maxHundredths: widget.isPercent ? 10000 : Money.maxPaise,
    );
    widget.onChanged(id, parsed ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: widget.people.length,
      itemBuilder: (context, i) {
        final person = widget.people[i];
        final subtitle = widget.subtitleFor?.call(person.id);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              PersonAvatar(name: person.name, colorKey: person.id),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      person.isSelf ? '${person.name} (you)' : person.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 116,
                child: TextField(
                  controller: _controllers[person.id],
                  textAlign: TextAlign.end,
                  // Next moves down the list; the last field says Done.
                  textInputAction: i == widget.people.length - 1
                      ? TextInputAction.done
                      : TextInputAction.next,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    AmountInputFormatter(
                      maxIntegerDigits: widget.isPercent ? 3 : 7,
                    ),
                  ],
                  decoration: InputDecoration(
                    hintText: '0.00',
                    prefixText: widget.isPercent ? null : '₹ ',
                    suffixText: widget.isPercent ? widget.suffix : null,
                    isDense: true,
                  ),
                  onChanged: (text) => _onText(person.id, text),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
