import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/utils/app_messenger.dart';
import '../models/split_config.dart';
import '../providers/split_draft.dart';
import 'widgets/discard_dialog.dart';
import 'widgets/split_tabs.dart';

/// "Adjust split": four tabs editing a working copy. ✓ applies it and pops
/// with the new [SplitConfig]; back discards (after a confirmation if edited).
class SplitScreen extends StatefulWidget {
  const SplitScreen({super.key, required this.draft});

  final SplitDraft draft;

  @override
  State<SplitScreen> createState() => _SplitScreenState();
}

class _SplitScreenState extends State<SplitScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(
    length: SplitType.values.length,
    vsync: this,
    initialIndex: widget.draft.config.type.index,
  );

  @override
  void initState() {
    super.initState();
    // Fires when the swipe/tap settles on a tab.
    _tabs.addListener(() {
      if (!_tabs.indexIsChanging) {
        widget.draft.setType(SplitType.values[_tabs.index]);
      }
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    widget.draft.dispose();
    super.dispose();
  }

  void _apply() {
    HapticFeedback.lightImpact();
    final draft = widget.draft;
    // The tab that is showing decides the type, even if a swipe is mid-way.
    draft.setType(SplitType.values[_tabs.index]);
    appLogger.logBlue('SplitScreen: ✓ pressed on ${draft.config.type.name}');
    if (draft.error != null) {
      AppMessenger.showError(draft.error!);
      return;
    }
    Navigator.pop(context, draft.config);
  }

  @override
  Widget build(BuildContext context) {
    final scrollable = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return ChangeNotifierProvider<SplitDraft>.value(
      value: widget.draft,
      child: Selector<SplitDraft, bool>(
        selector: (_, draft) => draft.isDirty,
        builder: (context, dirty, child) => PopScope(
          canPop: !dirty,
          onPopInvokedWithResult: (didPop, _) async {
            if (didPop) return;
            appLogger.logBlue('SplitScreen: back with changes');
            if (await confirmDiscard(context) && context.mounted) {
              Navigator.pop(context);
            }
          },
          child: child!,
        ),
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Adjust split'),
            actions: [
              IconButton(
                tooltip: 'Done',
                onPressed: _apply,
                icon: const Icon(LucideIcons.check),
              ),
            ],
            // Short labels let all four tabs share the width. Only at very large
            // text sizes does the bar scroll instead.
            bottom: TabBar(
              controller: _tabs,
              isScrollable: scrollable,
              tabAlignment: scrollable ? TabAlignment.start : TabAlignment.fill,
              tabs: [for (final t in SplitType.values) Tab(text: t.tabLabel)],
            ),
          ),
          body: TabBarView(
            controller: _tabs,
            children: const [
              EquallyTab(),
              UnequallyTab(),
              PercentagesTab(),
              SharesTab(),
            ],
          ),
        ),
      ),
    );
  }
}
