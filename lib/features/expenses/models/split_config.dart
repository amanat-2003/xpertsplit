enum SplitType {
  equally('Equally', 'equally'),
  unequally('Unequally', 'unequally'),
  percentages('Percent', 'by %'),
  shares('Shares', 'by shares');

  const SplitType(this.tabLabel, this.summaryLabel);

  /// Label on the split screen's segmented control (kept short to fit 4).
  final String tabLabel;

  /// Word shown on the "and split ..." button of the main form.
  final String summaryLabel;
}

/// Everything the split screen can edit. All four tabs keep their own values,
/// so switching tabs never loses typing; only [type] decides which one counts.
///
/// Amounts are paise, percentages are hundredths of a percent (12.5% = 1250)
/// and shares are whole numbers.
class SplitConfig {
  SplitConfig({
    this.type = SplitType.equally,
    Set<String>? selected,
    Map<String, int>? exact,
    Map<String, int>? percent,
    Map<String, int>? shares,
  }) : selected = selected ?? <String>{},
       exact = exact ?? <String, int>{},
       percent = percent ?? <String, int>{},
       shares = shares ?? <String, int>{};

  SplitType type;

  /// Equally tab: who owes an equal share.
  final Set<String> selected;

  /// Unequally tab: paise per person.
  final Map<String, int> exact;

  /// Percentages tab: hundredths of a percent per person.
  final Map<String, int> percent;

  /// Shares tab: share count per person.
  final Map<String, int> shares;

  SplitConfig copy() => SplitConfig(
    type: type,
    selected: {...selected},
    exact: {...exact},
    percent: {...percent},
    shares: {...shares},
  );

  /// New people start checked in Equally, with 0 paise / 0% and 1 share, so
  /// nothing changes in the other tabs until the user types something.
  void addPerson(String id) {
    selected.add(id);
    exact[id] = 0;
    percent[id] = 0;
    shares[id] = 1;
  }

  void removePerson(String id) {
    selected.remove(id);
    exact.remove(id);
    percent.remove(id);
    shares.remove(id);
  }

  /// Value equality used to detect "no changes" on the split screen.
  bool sameAs(SplitConfig other) =>
      type == other.type &&
      _sameSet(selected, other.selected) &&
      _sameMap(exact, other.exact) &&
      _sameMap(percent, other.percent) &&
      _sameMap(shares, other.shares);

  static bool _sameSet(Set<String> a, Set<String> b) =>
      a.length == b.length && a.containsAll(b);

  static bool _sameMap(Map<String, int> a, Map<String, int> b) =>
      a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
}
