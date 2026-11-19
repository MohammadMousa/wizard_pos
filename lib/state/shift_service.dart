import 'package:flutter/foundation.dart';

import '../models/shift.dart';
import '../services/api_client.dart';
import '../services/api_exceptions.dart';
import 'auth_service.dart';
import 'permission_service.dart';

/// The state of this terminal's drawer: is a shift open, and whose. Only
/// cashiers with the CASH_DRAWER permission can read or change it (the
/// backend enforces that; this just avoids pointless calls).
class ShiftService extends ChangeNotifier {
  ShiftStatus? _status;

  /// null until the first successful check.
  ShiftStatus? get status => _status;
  bool get loaded => _status != null;
  bool get isOpen => _status?.open ?? false;
  bool get isMine => _status?.mine ?? false;
  Shift? get shift => _status?.shift;

  /// Whether the signed-in cashier may work the drawer at all.
  bool get allowed => permissionService.can('CASH_DRAWER');

  /// Re-reads the drawer from the server. Quietly keeps the old answer if the
  /// server cannot be reached.
  Future<void> refresh(ApiClient api) async {
    final token = authService.token;
    if (token == null || !allowed) return;
    try {
      _status = await api.shiftCurrent(token);
      notifyListeners();
    } on UnauthorizedException {
      rethrow;
    } catch (_) {
      // Offline or busy — leave what we knew.
    }
  }

  Future<Shift> open(ApiClient api,
      {required double openingFloat, required String clientRef}) async {
    final s = await api.shiftOpen(authService.token!,
        openingFloat: openingFloat, clientRef: clientRef);
    _status = ShiftStatus(open: true, shift: s, mine: true);
    notifyListeners();
    return s;
  }

  Future<Shift> movement(ApiClient api,
      {required String type, required double amount, required String reason}) async {
    final s = await api.shiftMovement(authService.token!,
        type: type, amount: amount, reason: reason);
    _status = ShiftStatus(open: true, shift: s, mine: true);
    notifyListeners();
    return s;
  }

  /// Closes the shift and returns it with the expected cash and difference.
  Future<Shift> close(ApiClient api,
      {required double countedCash, String? note}) async {
    final s = await api.shiftClose(authService.token!,
        countedCash: countedCash, note: note);
    _status = const ShiftStatus(open: false);
    notifyListeners();
    return s;
  }

  @visibleForTesting
  void setStatusForTest(ShiftStatus? status) {
    _status = status;
    notifyListeners();
  }

  /// On sign-out: the next cashier starts from a fresh read.
  void clear() {
    _status = null;
    notifyListeners();
  }
}

final shiftService = ShiftService();
