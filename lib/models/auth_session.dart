import 'subscription_notice.dart';

/// What the backend returns for a cashier session (POST /api/pos/auth/login
/// and GET /api/pos/auth/me).
class AuthSession {
  final String? token; // present on login, not on /me
  final int? employeeId; // the cashier
  final String? username;
  final String? employeeName;
  final String? employeeNameAr;
  final String? roleName;
  final int? terminalId; // the POS terminal this session is signed in on
  final int? storeId; // the terminal's branch
  final int? organizationId;
  final String? storeName;
  final Map<String, dynamic>? storeDisplayName;
  final String? currency;
  final Map<String, String>? properties; // system properties map
  final Set<String> permissions; // resolved permission names
  final String? terminalToken; // only when this sign-in registered the device
  final int? terminalNo;
  final String? terminalName;
  final String? companyName;
  final String? companyNameAr;
  final Object? vatEnabled; // bool from the server; null on an older one
  final int? maxDiscountPercent; // the company's cashier discount limit

  final SubscriptionNotice? subscription;

  const AuthSession({
    this.token,
    this.employeeId,
    this.username,
    this.employeeName,
    this.employeeNameAr,
    this.roleName,
    this.terminalId,
    this.storeId,
    this.organizationId,
    this.storeName,
    this.storeDisplayName,
    this.currency,
    this.properties,
    this.permissions = const {},
    this.terminalToken,
    this.terminalNo,
    this.terminalName,
    this.companyName,
    this.companyNameAr,
    this.vatEnabled,
    this.maxDiscountPercent,
    this.subscription,
  });

  /// [usernameOverride] fills in `username` when the response has none (the
  /// login response identifies the cashier by id; the caller passes back the
  /// name it just signed in with).
  factory AuthSession.fromJson(Map<String, dynamic> json,
      {String? usernameOverride}) {
    final rawProps = json['properties'];
    Map<String, String>? properties;
    if (rawProps is Map) {
      properties = rawProps.map((k, v) => MapEntry(k.toString(), v.toString()));
    }
    final rawPerms = json['permissions'];
    final Set<String> permissions =
        rawPerms is List ? rawPerms.map((e) => e.toString()).toSet() : const {};
    int? intOf(String k) => (json[k] as num?)?.toInt();
    return AuthSession(
      token: json['token'] as String?,
      employeeId: intOf('employeeId'),
      username: (json['username'] as String?) ?? usernameOverride,
      employeeName: json['employeeName'] as String?,
      employeeNameAr: json['employeeNameAr'] as String?,
      roleName: json['roleName'] as String?,
      terminalId: intOf('terminalId'),
      storeId: intOf('storeId'),
      organizationId: intOf('organizationId'),
      storeName: json['storeName'] as String?,
      storeDisplayName: json['storeDisplayName'] is Map
          ? Map<String, dynamic>.from(json['storeDisplayName'] as Map)
          : null,
      currency: json['currency'] as String?,
      properties: properties,
      permissions: permissions,
      terminalToken: json['terminalToken'] as String?,
      terminalNo: intOf('terminalNo'),
      terminalName: json['terminalName'] as String?,
      companyName: json['companyName'] as String?,
      companyNameAr: json['companyNameAr'] as String?,
      vatEnabled: json['vatEnabled'],
      maxDiscountPercent: intOf('maxManualDiscountPercent'),
      subscription: SubscriptionNotice.fromJson(json['subscription']),
    );
  }
}
