import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../state/brand_service.dart';
import '../theme/brand.dart';
import 'company_mark.dart';

/// One tool of the top bar. On a narrow screen they move into a menu.
class TopTool {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const TopTool(this.icon, this.label, this.onTap);
}

/// A section next to "Sell"; tapping it opens that screen or list.
class TopTab {
  final String label;
  final int badge;
  final VoidCallback onTap;
  const TopTab(this.label, this.onTap, {this.badge = 0});
}

/// The plum bar over the sale: brand, which till this is, the sections, the
/// till's tools and who is selling.
class PosTopBar extends StatelessWidget implements PreferredSizeWidget {
  final String? terminalLabel;
  final bool online;
  final String? cashierName;
  final String? shiftLabel;
  final List<TopTab> tabs;
  final List<TopTool> tools;
  final VoidCallback onSignOut;
  /// Tapping the cashier chip (opens the shift, when the cashier has one).
  final VoidCallback? onCashierTap;

  const PosTopBar({
    super.key,
    required this.terminalLabel,
    required this.online,
    required this.cashierName,
    required this.shiftLabel,
    required this.tabs,
    required this.tools,
    required this.onSignOut,
    this.onCashierTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: brandService, builder: (context, _) => _bar(context));

  Widget _bar(BuildContext context) {
    final c = PosColors.of(context);
    final l10n = AppLocalizations.of(context)!;
    final soft = Colors.white.withValues(alpha: 0.08);
    return Material(
      color: c.topbar,
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 56,
          child: LayoutBuilder(builder: (context, box) {
            final wide = box.maxWidth >= 1180;
            final medium = box.maxWidth >= 760;
            return IconTheme(
              data: IconThemeData(color: c.topbarInk, size: 22),
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  const CompanyLogo(size: 34),
                  if (wide) ...[
                    const SizedBox(width: 10),
                    Flexible(
                      flex: 0,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 220),
                        child: Text(
                            brandService.nameIn(l10n.localeName).isEmpty
                                ? 'Wizard POS'
                                : brandService.nameIn(l10n.localeName),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Brand.display(context,
                                size: 18, color: Colors.white)),
                      ),
                    ),
                    if (terminalLabel != null) ...[
                      const SizedBox(width: 16),
                      Container(
                        constraints: const BoxConstraints(maxWidth: 240),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                            color: soft,
                            borderRadius: BorderRadius.circular(8)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Green while the server answers.
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: online
                                      ? const Color(0xFF4ADE9A)
                                      : const Color(0xFFFF8A84)),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(terminalLabel!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      fontSize: 13, color: c.topbarInk)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(width: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _Tab(label: l10n.topSell, selected: true),
                          for (final t in tabs)
                            _Tab(
                                label: t.label,
                                badge: t.badge,
                                onTap: t.onTap),
                        ],
                      ),
                    ),
                  ),
                  if (medium)
                    for (final t in tools)
                      IconButton(
                        tooltip: t.label,
                        color: c.topbarInk,
                        icon: Icon(t.icon),
                        onPressed: t.onTap,
                      )
                  else
                    PopupMenuButton<TopTool>(
                      icon: Icon(Icons.more_vert, color: c.topbarInk),
                      onSelected: (t) => t.onTap(),
                      itemBuilder: (_) => [
                        for (final t in tools)
                          PopupMenuItem(
                            value: t,
                            child: Row(children: [
                              Icon(t.icon, size: 20, color: c.ink2),
                              const SizedBox(width: 12),
                              Text(t.label),
                            ]),
                          ),
                      ],
                    ),
                  if (wide && cashierName != null) ...[
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: onCashierTap,
                      borderRadius: BorderRadius.circular(99),
                      child: Container(
                      padding: const EdgeInsetsDirectional.fromSTEB(4, 3, 12, 3),
                      decoration: BoxDecoration(
                          color: soft, borderRadius: BorderRadius.circular(99)),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 15,
                            backgroundColor: c.saffron,
                            child: Text(
                              String.fromCharCode(
                                      cashierName!.runes.firstOrNull ?? 63)
                                  .toUpperCase(),
                              style: Brand.display(context,
                                  size: 13, color: c.onSaffron),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Text(
                              [cashierName!, if (shiftLabel != null) shiftLabel!]
                                  .join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13, color: c.topbarInk),
                            ),
                          ),
                        ],
                      ),
                    ),
                    ),
                  ],
                  if (wide && brandService.brand != null) ...[
                    const SizedBox(width: 4),
                    WizardMark(color: c.topbarInk.withValues(alpha: 0.6)),
                  ],
                  IconButton(
                    tooltip: l10n.cashierSignOut,
                    color: c.topbarInk,
                    icon: const Icon(Icons.logout),
                    onPressed: onSignOut,
                  ),
                  const SizedBox(width: 8),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final bool selected;
  final int badge;
  final VoidCallback? onTap;
  const _Tab(
      {required this.label, this.selected = false, this.badge = 0, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = PosColors.of(context);
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  Text(label,
                      style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: selected
                              ? Colors.white
                              : const Color(0xFFB9AAD3))),
                  if (badge > 0) ...[
                    const SizedBox(width: 6),
                    Container(
                      constraints: const BoxConstraints(minWidth: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      decoration: BoxDecoration(
                          color: c.saffron,
                          borderRadius: BorderRadius.circular(99)),
                      child: Text('$badge',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 11,
                              height: 1.8,
                              fontWeight: FontWeight.w700,
                              color: c.onSaffron)),
                    ),
                  ],
                ],
              ),
            ),
            if (selected)
              PositionedDirectional(
                start: 12,
                end: 12,
                bottom: 0,
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                      color: c.saffron,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(3))),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
