import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../providers/split_draft.dart';
import 'amount_person_list.dart';
import 'split_bottom_bar.dart';

class _TabHeader extends StatelessWidget {
  const _TabHeader(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        children: [
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab 1: tick who owes an equal share.
class EquallyTab extends StatelessWidget {
  const EquallyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<SplitDraft>();
    final count = draft.selectedCount;
    final base = count == 0 ? 0 : draft.totalPaise ~/ count;
    final extra = count == 0 ? 0 : draft.totalPaise % count;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TabHeader(
          'Split equally',
          'Select which people owe an equal share.',
        ),
        Expanded(
          child: ListView(
            children: [
              for (final p in draft.participants)
                CheckboxListTile(
                  value: draft.config.selected.contains(p.id),
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    draft.toggleSelected(p.id, v ?? false);
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  secondary: PersonAvatar(name: p.name, colorKey: p.id),
                  title: Text(p.isSelf ? '${p.name} (you)' : p.name),
                ),
            ],
          ),
        ),
        SplitBottomBar(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count == 0
                          ? 'Nobody selected'
                          : '${Money.format(base)}/person',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      count == 0
                          ? 'Tick at least one person'
                          : '($count ${count == 1 ? 'person' : 'people'})'
                                '${extra > 0 ? ' · +1 paisa for the first $extra' : ''}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text('All', style: Theme.of(context).textTheme.titleMedium),
              Checkbox(
                value: draft.allSelected,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  draft.setAllSelected(v ?? false);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tab 2: exact rupee amount per person.
class UnequallyTab extends StatelessWidget {
  const UnequallyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<SplitDraft>();
    final left = draft.totalPaise - draft.exactSum;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TabHeader(
          'Split by exact amounts',
          'Specify exactly how much each person owes.',
        ),
        Expanded(
          child: AmountPersonList(
            people: draft.participants,
            values: draft.config.exact,
            onChanged: draft.setExact,
          ),
        ),
        SplitBottomBar(
          child: AmountProgress(
            headline:
                '${Money.format(draft.exactSum)} of ${Money.format(draft.totalPaise)}',
            status: left == 0
                ? 'All assigned'
                : (left > 0
                      ? '${Money.format(left)} left'
                      : '${Money.format(-left)} over'),
            isOk: left == 0,
            isOver: left < 0,
          ),
        ),
      ],
    );
  }
}

/// Tab 3: percentage per person (up to 2 decimals), must total 100%.
class PercentagesTab extends StatelessWidget {
  const PercentagesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<SplitDraft>();
    final left = 10000 - draft.percentSum;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TabHeader(
          'Split by percentages',
          'Enter the percentage each person owes.',
        ),
        Expanded(
          child: AmountPersonList(
            people: draft.participants,
            values: draft.config.percent,
            isPercent: true,
            onChanged: draft.setPercent,
            subtitleFor: (id) {
              final owed = draft.owedPreview?[id];
              return owed == null ? null : Money.format(owed);
            },
          ),
        ),
        SplitBottomBar(
          child: AmountProgress(
            headline: '${Money.plain(draft.percentSum)}% of 100%',
            status: left == 0
                ? 'All assigned'
                : (left > 0
                      ? '${Money.plain(left)}% left'
                      : '${Money.plain(-left)}% over'),
            isOk: left == 0,
            isOver: left < 0,
          ),
        ),
      ],
    );
  }
}

/// Tab 4: a share count per person (0 = not involved).
class SharesTab extends StatelessWidget {
  const SharesTab({super.key});

  @override
  Widget build(BuildContext context) {
    final draft = context.watch<SplitDraft>();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _TabHeader(
          'Split by shares',
          'Everyone pays in proportion to their shares.',
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              for (final p in draft.participants)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      PersonAvatar(name: p.name, colorKey: p.id),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              p.isSelf ? '${p.name} (you)' : p.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium,
                            ),
                            if (draft.owedPreview?[p.id] != null)
                              Text(
                                Money.format(draft.owedPreview![p.id]!),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: 'Fewer shares for ${p.name}',
                        onPressed: (draft.config.shares[p.id] ?? 0) > 0
                            ? () {
                                HapticFeedback.selectionClick();
                                draft.setShares(
                                  p.id,
                                  (draft.config.shares[p.id] ?? 0) - 1,
                                );
                              }
                            : null,
                        icon: const Icon(LucideIcons.minus, size: 18),
                      ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${draft.config.shares[p.id] ?? 0}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium,
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: 'More shares for ${p.name}',
                        onPressed: (draft.config.shares[p.id] ?? 0) < 999
                            ? () {
                                HapticFeedback.selectionClick();
                                draft.setShares(
                                  p.id,
                                  (draft.config.shares[p.id] ?? 0) + 1,
                                );
                              }
                            : null,
                        icon: const Icon(LucideIcons.plus, size: 18),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SplitBottomBar(
          child: AmountProgress(
            headline: '${draft.sharesSum} total shares',
            status: draft.sharesSum == 0
                ? 'Give at least one person a share'
                : 'Split of ${Money.format(draft.totalPaise)}',
            isOk: draft.sharesSum > 0,
            isOver: draft.sharesSum == 0,
          ),
        ),
      ],
    );
  }
}
