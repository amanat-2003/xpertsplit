import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/utils/app_logger.dart';
import '../../../../core/utils/app_messenger.dart';
import '../../../../core/widgets/tap_scale.dart';

/// "Meet the developer": who built the app, where to find them, and a
/// feedback email. Links open outside the app.
class DeveloperCard extends StatelessWidget {
  const DeveloperCard({super.key});

  static final _links = <_DevLink>[
    _DevLink(
      'GitHub',
      LucideIcons.github,
      Uri.parse('https://github.com/amanat-2003'),
    ),
    _DevLink(
      'LinkedIn',
      LucideIcons.linkedin,
      Uri.parse('https://www.linkedin.com/in/amanat-singh-nain/'),
    ),
    _DevLink(
      'Instagram',
      LucideIcons.instagram,
      Uri.parse('https://www.instagram.com/amanatsinghnain/'),
    ),
    _DevLink(
      'Portfolio',
      LucideIcons.globe,
      Uri.parse('https://amanatsingh.vercel.app/'),
    ),
    _DevLink(
      'Feedback',
      LucideIcons.mail,
      Uri(
        scheme: 'mailto',
        path: 'amanat.appdev@gmail.com',
        query: 'subject=xpertsplit%20feedback',
      ),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final onCard = scheme.onPrimaryContainer;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primaryContainer,
            Color.alphaBlend(
              scheme.tertiary.withValues(alpha: 0.25),
              scheme.primaryContainer,
            ),
          ],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: scheme.primary,
                  foregroundColor: scheme.onPrimary,
                  child: Text(
                    'AS',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Amanat Singh',
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: onCard,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: onCard.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          child: Text(
                            'Developer',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: onCard,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              "CSE @ UIET, Panjab University '25 · Building AI, backend & mobile",
              style: theme.textTheme.bodyMedium?.copyWith(color: onCard),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(LucideIcons.mapPin, size: 16, color: onCard),
                const SizedBox(width: 6),
                Text(
                  'Chandigarh, India',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: onCard,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Court side 🏸🏀 · On the road ✈️',
              style: theme.textTheme.bodySmall?.copyWith(
                color: onCard.withValues(alpha: 0.75),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [for (final link in _links) _LinkChip(link: link)],
            ),
            const SizedBox(height: 18),
            Center(
              child: FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snapshot) {
                  final version = snapshot.data?.version;
                  return Text(
                    version == null
                        ? 'Built with Flutter ♥'
                        : 'Built with Flutter ♥ · v$version',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: onCard.withValues(alpha: 0.7),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DevLink {
  const _DevLink(this.label, this.icon, this.uri);

  final String label;
  final IconData icon;
  final Uri uri;
}

class _LinkChip extends StatelessWidget {
  const _LinkChip({required this.link});

  final _DevLink link;

  Future<void> _open() async {
    HapticFeedback.selectionClick();
    // Log the destination only, never the mailto address or query.
    final target = link.uri.scheme == 'mailto' ? 'mailto' : link.uri.host;
    appLogger.logBlue('Settings: open ${link.label} ($target)');
    try {
      final ok = await launchUrl(
        link.uri,
        mode: LaunchMode.externalApplication,
      );
      if (!ok) {
        appLogger.logRed('Settings: could not open ${link.label}');
        AppMessenger.showError('Could not open ${link.label}.');
      }
    } catch (e) {
      appLogger.logRed('Settings: open ${link.label} failed: $e');
      AppMessenger.showError('Could not open ${link.label}.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: link.label,
      child: ExcludeSemantics(
        child: TapScale(
          child: Material(
            color: scheme.surface.withValues(alpha: 0.7),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: _open,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(link.icon, size: 18, color: scheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      link.label,
                      style: Theme.of(
                        context,
                      ).textTheme.labelLarge?.copyWith(color: scheme.onSurface),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
