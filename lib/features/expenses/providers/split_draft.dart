import 'package:flutter/foundation.dart';

import '../../../core/utils/app_logger.dart';
import '../../people/models/person.dart';
import '../models/split_config.dart';
import '../utils/split_calculator.dart';

/// Working copy of the split for the Adjust split screen. Nothing reaches the
/// form until the user presses ✓ (back discards it).
class SplitDraft extends ChangeNotifier {
  SplitDraft({
    required SplitConfig initial,
    required this.totalPaise,
    required this.participants,
  }) : config = initial.copy(),
       _initial = initial.copy() {
    _refresh();
  }

  final int totalPaise;
  final List<Person> participants;
  final SplitConfig config;
  final SplitConfig _initial;

  /// Owed amount per person for the active tab, or null while it is invalid.
  Map<String, int>? owedPreview;
  String? error;

  bool get isDirty => !config.sameAs(_initial);
  List<String> get ids => [for (final p in participants) p.id];

  int get exactSum => _sum(config.exact);
  int get percentSum => _sum(config.percent);
  int get sharesSum => _sum(config.shares);
  int get selectedCount => ids.where(config.selected.contains).length;
  bool get allSelected => selectedCount == participants.length;

  int _sum(Map<String, int> values) =>
      ids.fold<int>(0, (sum, id) => sum + (values[id] ?? 0));

  void setType(SplitType type) {
    if (config.type == type) return;
    config.type = type;
    appLogger.logBlue('SplitDraft: tab -> ${type.name}');
    _refresh();
    notifyListeners();
  }

  void toggleSelected(String id, bool value) {
    value ? config.selected.add(id) : config.selected.remove(id);
    appLogger.logBlue('SplitDraft: equally $id selected=$value');
    _refresh();
    notifyListeners();
  }

  void setAllSelected(bool value) {
    value ? config.selected.addAll(ids) : config.selected.clear();
    appLogger.logBlue('SplitDraft: equally select all=$value');
    _refresh();
    notifyListeners();
  }

  void setExact(String id, int paise) => _set(config.exact, id, paise, 'exact');

  void setPercent(String id, int basisPoints) =>
      _set(config.percent, id, basisPoints, 'percent(bp)');

  void setShares(String id, int count) =>
      _set(config.shares, id, count, 'shares');

  void _set(Map<String, int> map, String id, int value, String label) {
    map[id] = value;
    appLogger.logBlue('SplitDraft: $label[$id] = $value');
    _refresh();
    notifyListeners();
  }

  void _refresh() {
    final result = SplitCalculator.computeOwed(
      total: totalPaise,
      config: config,
      participantIds: ids,
    );
    owedPreview = result.owed;
    error = result.error;
  }
}
