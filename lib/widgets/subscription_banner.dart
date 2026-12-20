import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../models/subscription_notice.dart';
import '../state/subscription_service.dart';
import '../theme/brand.dart';

/// A warning above the sale screen while the subscription needs attention.
class SubscriptionBanner extends StatelessWidget {
  final VoidCallback onCheckAgain;
  const SubscriptionBanner({required this.onCheckAgain, super.key});

  static String? text(AppLocalizations l10n, SubscriptionNotice n) {
    // Dates read left to right on an Arabic till too.
    String date(String? d) => d == null ? '' : '\u2066$d\u2069';
    return switch (n.warning) {
      'SOON' || 'URGENT' => n.state == 'TRIAL'
          ? l10n.subTrialEnds(date(n.endsOn))
          : l10n.subEnds(date(n.endsOn)),
      'GRACE' => l10n.subGrace(date(n.endsOn), date(n.graceEndsOn)),
      'RESTRICTED' => l10n.subRestricted,
      'SUSPENDED' => l10n.subSuspended,
      _ => null,
    };
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: subscriptionService,
        builder: (context, _) {
          final l10n = AppLocalizations.of(context)!;
          final n = subscriptionService.notice;
          final message = n == null ? null : text(l10n, n);
          if (message == null) return const SizedBox.shrink();
          final c = PosColors.of(context);
          final mild = n!.warning == 'SOON';
          final tone = mild ? c.ink : c.bad;
          return Material(
            color: mild
                ? Theme.of(context).colorScheme.secondaryContainer
                : c.badBg,
            child: ListTile(
              dense: true,
              leading: Icon(
                  n.suspended ? Icons.block : Icons.warning_amber_rounded,
                  color: tone),
              title: Text(message, style: TextStyle(color: tone)),
              trailing: n.suspended
                  ? TextButton(
                      onPressed: onCheckAgain, child: Text(l10n.subCheckAgain))
                  : null,
            ),
          );
        },
      );
}
