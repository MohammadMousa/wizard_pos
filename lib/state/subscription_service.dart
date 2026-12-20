import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../models/subscription_notice.dart';
import '../services/local_prefs.dart';

/// What the till knows about the company's subscription. The last answer is
/// saved, so a suspended company stays suspended after a restart offline.
class SubscriptionService extends ChangeNotifier {
  SubscriptionNotice? notice;

  bool get suspended => notice?.suspended ?? false;

  bool allows(String feature) => notice?.features?.contains(feature) ?? true;

  void load() {
    final saved = LocalPrefs.subscriptionNotice;
    if (saved == null) return;
    try {
      notice = SubscriptionNotice.fromJson(jsonDecode(saved));
    } catch (_) {}
  }

  /// Takes the latest server answer; null means no subscription applies.
  void apply(SubscriptionNotice? next) {
    notice = next;
    LocalPrefs.setSubscriptionNotice(
        next == null ? null : jsonEncode(next.toJson()));
    notifyListeners();
  }

  /// The server refused a sale because the company is suspended.
  void markSuspended() => apply((notice ??
          const SubscriptionNotice(state: 'SUSPENDED', warning: 'SUSPENDED'))
      .asSuspended());
}

final subscriptionService = SubscriptionService();
