import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wizard_pos/l10n/generated/app_localizations.dart';
import 'package:wizard_pos/models/subscription_notice.dart';
import 'package:wizard_pos/services/local_prefs.dart';
import 'package:wizard_pos/state/subscription_service.dart';
import 'package:wizard_pos/widgets/subscription_banner.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalPrefs.init();
    subscriptionService.apply(null);
  });

  testWidgets('the banner shows the warning in both languages', (tester) async {
    for (final lang in ['en', 'ar']) {
      await tester.pumpWidget(MaterialApp(
        locale: Locale(lang),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: Scaffold(body: SubscriptionBanner(onCheckAgain: () {})),
      ));
      for (final warning in ['SOON', 'URGENT', 'GRACE', 'RESTRICTED', 'SUSPENDED']) {
        subscriptionService.apply(SubscriptionNotice(
            state: warning, warning: warning, endsOn: '2026-12-25'));
        await tester.pump();
        expect(find.byType(ListTile), findsOneWidget, reason: '$lang $warning');
        expect(tester.takeException(), isNull);
      }
      subscriptionService.apply(null);
      await tester.pump();
      expect(find.byType(ListTile), findsNothing);
    }
  });
}
