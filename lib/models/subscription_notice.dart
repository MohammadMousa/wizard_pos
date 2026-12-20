/// The `subscription` block in sign-in, `me` and till settings answers. The
/// server leaves it out when subscriptions do not apply to the company.
class SubscriptionNotice {
  final String state; // TRIAL, ACTIVE, GRACE, RESTRICTED, SUSPENDED
  final String warning; // NONE, SOON, URGENT, GRACE, RESTRICTED, SUSPENDED
  final String? endsOn;
  final String? graceEndsOn;
  final int? daysLeft;
  final Set<String>? features; // null: everything is allowed

  const SubscriptionNotice({
    required this.state,
    required this.warning,
    this.endsOn,
    this.graceEndsOn,
    this.daysLeft,
    this.features,
  });

  static SubscriptionNotice? fromJson(Object? json) {
    if (json is! Map) return null;
    final features = json['features'];
    return SubscriptionNotice(
      state: (json['state'] ?? '').toString(),
      warning: (json['warning'] ?? 'NONE').toString(),
      endsOn: json['endsOn']?.toString(),
      graceEndsOn: json['graceEndsOn']?.toString(),
      daysLeft: (json['daysLeft'] as num?)?.toInt(),
      features: features is List
          ? features.map((e) => e.toString()).toSet()
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'state': state,
        'warning': warning,
        if (endsOn != null) 'endsOn': endsOn,
        if (graceEndsOn != null) 'graceEndsOn': graceEndsOn,
        if (daysLeft != null) 'daysLeft': daysLeft,
        if (features != null) 'features': features!.toList(),
      };

  bool get suspended => state == 'SUSPENDED' || warning == 'SUSPENDED';

  SubscriptionNotice asSuspended() => SubscriptionNotice(
      state: 'SUSPENDED',
      warning: 'SUSPENDED',
      endsOn: endsOn,
      graceEndsOn: graceEndsOn,
      daysLeft: daysLeft,
      features: features);
}
