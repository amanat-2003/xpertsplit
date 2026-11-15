import '../../../core/utils/app_logger.dart';
import '../../../core/utils/money.dart';
import '../models/expense.dart';
import '../models/split_config.dart';

/// Result of turning a [SplitConfig] into "who owes how much".
/// Exactly one of [owed] / [error] is set.
class OwedResult {
  const OwedResult.ok(Map<String, int> this.owed) : error = null;
  const OwedResult.error(String this.error) : owed = null;

  final Map<String, int>? owed;
  final String? error;
}

/// Pure split maths (no UI, no database). Everything is integer paise, and the
/// owed amounts always add up to the total exactly. Logs every step so a
/// calculation can be checked from the console.
class SplitCalculator {
  const SplitCalculator._();

  /// Splits [total] in proportion to [weights] with the largest remainder
  /// method: round everyone down, then hand the leftover paise one at a time
  /// to the people who lost the most in rounding. Ties go to the earlier
  /// person in the list. The result always sums to [total].
  static List<int> largestRemainder(int total, List<int> weights) {
    final weightSum = weights.fold<int>(0, (a, b) => a + b);
    if (weights.isEmpty || weightSum <= 0) {
      throw ArgumentError('Weights must add up to more than zero');
    }

    // total * weight / weightSum = floor + remainder / weightSum. The
    // remainders share one denominator, so comparing the integers is enough
    // (no floating point anywhere).
    final floors = <int>[];
    final remainders = <int>[];
    for (final w in weights) {
      floors.add(total * w ~/ weightSum);
      remainders.add(total * w % weightSum);
    }
    var leftover = total - floors.fold<int>(0, (a, b) => a + b);

    final order = List<int>.generate(weights.length, (i) => i)
      ..sort((a, b) {
        final byRemainder = remainders[b].compareTo(remainders[a]);
        return byRemainder != 0 ? byRemainder : a.compareTo(b);
      });
    final result = [...floors];
    final bumped = <int>[];
    for (final index in order) {
      if (leftover == 0) break;
      result[index] += 1;
      bumped.add(index);
      leftover -= 1;
    }

    appLogger.logBlue(
      'SplitCalculator.largestRemainder: total=$total weights=$weights '
      'floors=$floors remainders=$remainders extraPaiseTo(index)=$bumped '
      '-> $result (sum=${result.fold<int>(0, (a, b) => a + b)})',
    );
    return result;
  }

  /// Owed amount per person for [config]. [participantIds] is the chip order
  /// (Me first); it decides who wins ties for the extra paise.
  static OwedResult computeOwed({
    required int total,
    required SplitConfig config,
    required List<String> participantIds,
  }) {
    appLogger.logBlue(
      'SplitCalculator.computeOwed: type=${config.type.name} '
      'total=${Money.format(total)} people=${participantIds.length}',
    );

    switch (config.type) {
      case SplitType.equally:
        final ids = participantIds.where(config.selected.contains).toList();
        if (ids.isEmpty) {
          return _fail('Select at least one person to split with');
        }
        return _proportional(total, ids, List.filled(ids.length, 1));

      case SplitType.unequally:
        final owed = {
          for (final id in participantIds) id: config.exact[id] ?? 0,
        };
        final sum = owed.values.fold<int>(0, (a, b) => a + b);
        appLogger.logBlue(
          'SplitCalculator.unequally: entered=${Money.format(sum)} '
          'of ${Money.format(total)}',
        );
        if (sum != total) {
          return _fail(
            sum < total
                ? "Split doesn't add up to ${Money.format(total)}: "
                      '${Money.format(total - sum)} left'
                : "Split doesn't add up to ${Money.format(total)}: "
                      '${Money.format(sum - total)} over',
          );
        }
        return _ok(owed);

      case SplitType.percentages:
        final weights = [
          for (final id in participantIds) config.percent[id] ?? 0,
        ];
        final sum = weights.fold<int>(0, (a, b) => a + b);
        appLogger.logBlue(
          'SplitCalculator.percentages: basisPoints=$weights sum=$sum (need 10000)',
        );
        if (sum != 10000) {
          return _fail(
            'Percentages add up to ${Money.plain(sum)}%, they must add up to 100%',
          );
        }
        return _proportional(total, participantIds, weights);

      case SplitType.shares:
        final weights = [
          for (final id in participantIds) config.shares[id] ?? 0,
        ];
        if (weights.fold<int>(0, (a, b) => a + b) <= 0) {
          return _fail('Give at least one person a share');
        }
        return _proportional(total, participantIds, weights);
    }
  }

  static OwedResult _proportional(
    int total,
    List<String> ids,
    List<int> weights,
  ) {
    final amounts = largestRemainder(total, weights);
    return _ok({for (var i = 0; i < ids.length; i++) ids[i]: amounts[i]});
  }

  static OwedResult _ok(Map<String, int> owed) {
    appLogger.logGreen('SplitCalculator: owed=$owed');
    return OwedResult.ok(owed);
  }

  static OwedResult _fail(String message) {
    appLogger.logYellow('SplitCalculator: invalid -> $message');
    return OwedResult.error(message);
  }

  /// Null if the amounts people paid add up to [total], otherwise a message.
  static String? validatePaid(int total, Map<String, int> paid) {
    final sum = paid.values.fold<int>(0, (a, b) => a + b);
    appLogger.logBlue(
      'SplitCalculator.validatePaid: paid=$paid sum=${Money.format(sum)} '
      'total=${Money.format(total)}',
    );
    if (sum == total) return null;
    return sum < total
        ? "Paid amounts don't add up to ${Money.format(total)}: "
              '${Money.format(total - sum)} left'
        : "Paid amounts don't add up to ${Money.format(total)}: "
              '${Money.format(sum - total)} over';
  }

  /// Merges paid and owed into one row per involved person, in
  /// [participantIds] order. People with 0 paid and 0 owed get no row.
  static List<ExpenseSplit> buildSplits({
    required List<String> participantIds,
    required Map<String, int> paid,
    required Map<String, int> owed,
  }) {
    final splits = <ExpenseSplit>[
      for (final id in participantIds)
        if ((paid[id] ?? 0) > 0 || (owed[id] ?? 0) > 0)
          ExpenseSplit(personId: id, paid: paid[id] ?? 0, owed: owed[id] ?? 0),
    ];
    appLogger.logBlue(
      'SplitCalculator.buildSplits: ${splits.length} rows '
      '(skipped ${participantIds.length - splits.length} uninvolved)',
    );
    return splits;
  }

  /// Guess the split type of a saved expense so Edit can reopen it: amounts
  /// that differ by at most 1 paisa among the people who owe are "equally".
  static SplitConfig inferConfig(Expense expense, List<String> participantIds) {
    final config = SplitConfig();
    for (final id in participantIds) {
      config.addPerson(id);
    }
    config.selected.clear();

    final owing = [
      for (final s in expense.splits)
        if (s.owed > 0) s,
    ];
    for (final s in expense.splits) {
      config.exact[s.personId] = s.owed;
    }
    final amounts = owing.map((s) => s.owed).toList();
    final isEqual =
        amounts.isNotEmpty &&
        amounts.reduce((a, b) => a > b ? a : b) -
                amounts.reduce((a, b) => a < b ? a : b) <=
            1;
    if (isEqual) {
      config.type = SplitType.equally;
      config.selected.addAll(owing.map((s) => s.personId));
    } else {
      config.type = SplitType.unequally;
      config.selected.addAll(participantIds);
    }
    appLogger.logBlue(
      'SplitCalculator.inferConfig: ${owing.length} owing -> ${config.type.name}',
    );
    return config;
  }
}
