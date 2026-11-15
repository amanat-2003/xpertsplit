import 'package:flutter/material.dart';
import 'package:lucide_icons/lucide_icons.dart';

import '../../../../core/widgets/person_avatar.dart';
import '../../models/settle_request.dart';

/// Payer avatar -> receiver avatar, with a sentence saying who pays whom.
/// Display only: the direction is fixed by who owes whom.
class SettleHeader extends StatelessWidget {
  const SettleHeader({super.key, required this.request});

  final SettleRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final youPay = request.net < 0;

    final payer = youPay
        ? (name: 'You', id: request.selfId)
        : (name: request.friendName, id: request.friendId);
    final receiver = youPay
        ? (name: request.friendName, id: request.friendId)
        : (name: 'You', id: request.selfId);
    final sentence = youPay
        ? 'You pay ${request.friendName}'
        : '${request.friendName} pays you';

    return Semantics(
      label: sentence,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              ExcludeSemantics(
                child: PersonAvatar(
                  name: payer.name,
                  colorKey: payer.id,
                  radius: 36,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Icon(
                  LucideIcons.arrowRight,
                  size: 28,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              ExcludeSemantics(
                child: PersonAvatar(
                  name: receiver.name,
                  colorKey: receiver.id,
                  radius: 36,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            sentence,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleLarge,
          ),
        ],
      ),
    );
  }
}
