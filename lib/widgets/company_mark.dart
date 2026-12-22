import 'package:flutter/material.dart';

import '../l10n/generated/app_localizations.dart';
import '../state/brand_service.dart';
import '../theme/brand.dart';

/// The company's logo in a rounded tile; its first letter when it has no logo
/// (or the picture cannot load), and Wizard's spark when no company is known.
class CompanyLogo extends StatelessWidget {
  final double size;
  const CompanyLogo({super.key, this.size = 36});

  @override
  Widget build(BuildContext context) {
    final c = PosColors.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final name = brandService.nameIn(lang);
    final radius = BorderRadius.circular(size * 0.24);
    Widget letter() => Center(
          child: name.isEmpty
              ? Icon(Icons.auto_awesome, color: c.saffron, size: size * 0.6)
              : Text(String.fromCharCode(name.runes.first).toUpperCase(),
                  style: Brand.display(context,
                      size: size * 0.5, color: c.onSaffron)),
        );
    final url = brandService.logoUrl;
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        // A logo sits on white so any artwork stays readable on a dark bar.
        color: url != null ? Colors.white : c.saffron.withValues(
            alpha: name.isEmpty ? 0.0 : 1.0),
        borderRadius: radius,
      ),
      child: url == null
          ? letter()
          : Padding(
              padding: EdgeInsets.all(size * 0.08),
              child: Image.network(url,
                  fit: BoxFit.contain, errorBuilder: (_, __, ___) => letter()),
            ),
    );
  }
}

/// "Powered by Wizard": Wizard's own mark, small, for corners and footers.
class WizardMark extends StatelessWidget {
  final Color? color;
  final bool withWords;
  const WizardMark({super.key, this.color, this.withWords = true});

  @override
  Widget build(BuildContext context) {
    final c = PosColors.of(context);
    final tone = color ?? c.ink3;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.auto_awesome, size: 13, color: c.saffron),
        const SizedBox(width: 5),
        Text(
          withWords
              ? AppLocalizations.of(context)!.poweredByWizard
              : 'Wizard',
          style: TextStyle(fontSize: 11, color: tone, letterSpacing: 0.2),
        ),
      ],
    );
  }
}
