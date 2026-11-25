import 'package:flutter/foundation.dart';

import '../services/local_prefs.dart';

/// Whether the developer info strip is shown at the bottom of the app.
class DevInfoService extends ChangeNotifier {
  bool _show = LocalPrefs.showInfoFooter;
  bool get showFooter => _show;

  void setShowFooter(bool v) {
    if (_show == v) return;
    _show = v;
    LocalPrefs.setShowInfoFooter(v);
    notifyListeners();
  }
}

final devInfoService = DevInfoService();
