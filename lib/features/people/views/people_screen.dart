import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/people_provider.dart';
import 'widgets/people_list_shimmer.dart';
import 'widgets/person_sheet.dart';
import 'widgets/person_tile.dart';

class PeopleScreen extends StatelessWidget {
  const PeopleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'People',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          showPersonSheet(context);
        },
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add'),
      ),
      body: Consumer<PeopleProvider>(
        builder: (context, people, _) {
          switch (people.status) {
            case PeopleStatus.idle:
            case PeopleStatus.loading:
              return const PeopleListShimmer();
            case PeopleStatus.error:
              return _LoadError(onRetry: people.load);
            case PeopleStatus.loaded:
              return RefreshIndicator(
                onRefresh: people.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Space so the FAB never covers the last row.
                  padding: const EdgeInsets.only(bottom: 96),
                  children: [
                    for (final person in people.people)
                      PersonTile(
                        key: ValueKey(person.id),
                        person: person,
                        onTap: () => showPersonSheet(context, person: person),
                      ),
                    if (people.people.length <= 1) const _EmptyPrompt(),
                  ],
                ),
              );
          }
        },
      ),
    );
  }
}

class _EmptyPrompt extends StatelessWidget {
  const _EmptyPrompt();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(32),
      child: Text(
        'Add your first friend',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 18),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("Couldn't load people"),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
