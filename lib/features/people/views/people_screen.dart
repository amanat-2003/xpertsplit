import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/router/app_router.dart';
import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/tap_scale.dart';
import '../../person_detail/models/person_ref.dart';
import '../providers/people_provider.dart';
import '../../../core/widgets/list_shimmer.dart';
import 'widgets/person_sheet.dart';
import 'widgets/person_tile.dart';

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // HomeShell extends its body under the frosted nav bar, but this inner
    // Scaffold only avoids the system inset, so lift the button by the bar's
    // height ourselves.
    final media = MediaQuery.of(context);
    final navBarHeight = (media.padding.bottom - media.viewPadding.bottom)
        .clamp(0.0, double.infinity);

    return Scaffold(
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: navBarHeight),
        child: TapScale(
          child: FloatingActionButton.extended(
            onPressed: () {
              HapticFeedback.lightImpact();
              showPersonSheet(context);
            },
            icon: const Icon(LucideIcons.userPlus),
            label: const Text('Add'),
          ),
        ),
      ),
      body: Consumer<PeopleProvider>(
        builder: (context, people, _) {
          // Same compact title in every state.
          final slivers = <Widget>[
            SliverAppBar(
              floating: true,
              toolbarHeight: 72,
              titleSpacing: 20,
              title: Text(
                'People',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            switch (people.status) {
              PeopleStatus.idle || PeopleStatus.loading =>
                const SliverToBoxAdapter(child: ListShimmer()),
              PeopleStatus.error => SliverFillRemaining(
                hasScrollBody: false,
                child: _LoadError(onRetry: people.load),
              ),
              PeopleStatus.loaded => SliverPadding(
                // Bottom space so the FAB and nav bar never cover the last row.
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    children: [
                      // Card height animates when people are added or removed.
                      AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: Card(
                          child: Column(
                            children: [
                              for (
                                var i = 0;
                                i < people.people.length;
                                i++
                              ) ...[
                                if (i > 0) const Divider(indent: 76),
                                PersonTile(
                                  key: ValueKey(people.people[i].id),
                                  person: people.people[i],
                                  onTap: () {
                                    final person = people.people[i];
                                    appLogger.logBlue(
                                      'People: tapped ${person.name}',
                                    );
                                    context.push(
                                      AppRoutes.person,
                                      extra: PersonRef(
                                        id: person.id,
                                        name: person.name,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      if (people.people.length <= 1) const _EmptyPrompt(),
                    ],
                  ),
                ),
              ),
            },
          ];

          return RefreshIndicator(
            onRefresh: people.load,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: slivers,
            ),
          );
        },
      ),
    );
  }
}

class _EmptyPrompt extends StatelessWidget {
  const _EmptyPrompt();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
      child: Column(
        children: [
          CircleAvatar(
            radius: 36,
            backgroundColor: scheme.secondaryContainer,
            foregroundColor: scheme.onSecondaryContainer,
            child: const Icon(LucideIcons.userPlus, size: 30),
          ),
          const SizedBox(height: 20),
          Text('Add your first friend', style: theme.textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(
            'Tap Add to start splitting expenses with someone.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.cloudOff, size: 44, color: scheme.outline),
          const SizedBox(height: 16),
          Text("Couldn't load people", style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          SizedBox(
            width: 160,
            child: FilledButton(onPressed: onRetry, child: const Text('Retry')),
          ),
        ],
      ),
    );
  }
}
