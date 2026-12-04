import 'package:flutter/material.dart';

import '../screens/activate_screen.dart';
import '../screens/cart_screen.dart';
import '../screens/invoice_screen.dart';
import '../screens/login_screen.dart';
import '../screens/offline_sales_screen.dart';
import '../screens/returns_screen.dart';
import '../screens/search_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/shift_screen.dart';
import '../screens/success_screen.dart';
import '../screens/today_orders_screen.dart';
import '../state/auth_service.dart';
import '../state/permission_service.dart';
import '../widgets/hardware_scan_listener.dart';

/// Lets code outside the routed page tree push/pop navigation and know
/// which route is on top, without needing a per-route BuildContext of its
/// own. Passing this key's own currentContext to Navigator.of()/
/// showDialog()/showModalBottomSheet() works because Navigator.of()
/// special-cases a context that IS a NavigatorState's own element.
final navigatorKey = GlobalKey<NavigatorState>();

/// Tracks the currently-top route's name. Register once via MaterialApp's
/// navigatorObservers — see main.dart.
class AppRouteObserver extends NavigatorObserver {
  static final ValueNotifier<String?> currentRouteName = ValueNotifier(null);

  void _update(Route<dynamic>? route) {
    final name = route?.settings.name;
    // A small notice dialog on top of a page does not change which page the
    // cashier is on.
    if (name != null && Routes.transientOverlays.contains(name)) return;
    currentRouteName.value = name;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(route);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(previousRoute);
  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => _update(previousRoute);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) => _update(newRoute);
}

/// Returns to the home (sale) screen, which is the root route.
void goHome(NavigatorState nav) {
  String? rootName;
  nav.popUntil((route) {
    if (route.isFirst) rootName = route.settings.name;
    return route.isFirst;
  });
  if (rootName != Routes.home) {
    nav.pushNamedAndRemoveUntil(Routes.home, (route) => false);
  }
}

class Routes {
  /// Name given to the one-at-a-time scan error / blocked-scan dialog (see
  /// utils/scan_actions.dart). It is listed in [transientOverlays].
  static const scanError = '/scan-error';

  /// Routes that are only notices on top of a page: AppRouteObserver
  /// ignores them, so the page underneath stays "the current route".
  static const transientOverlays = <String>{scanError};

  /// The sale screen (cart) — or the sign-in screen while signed out.
  static const home = '/';
  static const login = '/login';
  static const activate = '/activate';
  static const invoice = '/invoice';
  static const success = '/success';
  static const settings = '/settings';
  static const shift = '/shift';
  static const returns = '/returns';
  static const search = '/search';
  static const offlineSales = '/offline-sales';
  static const todayOrders = '/today-orders';

  /// Routes where a hardware barcode scan is accepted into the cart.
  static const scanEnabledRoutes = {home, search};
}

Route<dynamic> onGenerateRoute(RouteSettings settings) {
  final name = settings.name ?? Routes.home;

  // Every screen except sign-in needs a signed-in session.
  // Settings is also open before sign-in: that is where the terminal and
  // server are set up.
  final needsLogin = !authService.isLoggedIn &&
      name != Routes.login &&
      name != Routes.activate &&
      name != Routes.settings;
  // Once signed in, Settings is for users who hold an edit permission.
  final settingsDenied = name == Routes.settings &&
      authService.isLoggedIn &&
      !permissionService.canOpenDevTools;

  Widget page;
  if (needsLogin) {
    page = const LoginScreen();
  } else if (settingsDenied) {
    page = const CartScreen();
  } else {
    switch (name) {
      case Routes.login:
        page = const LoginScreen();
        break;
      case Routes.activate:
        page = ActivateScreen(reason: settings.arguments as String?);
        break;
      case Routes.invoice:
        final orderId = settings.arguments as String?;
        page = orderId != null
            ? InvoiceScreen(orderId: orderId)
            : const CartScreen();
        break;
      case Routes.success:
        page = const SuccessScreen();
        break;
      case Routes.settings:
        page = const SettingsScreen();
        break;
      case Routes.shift:
        page = const ShiftScreen();
        break;
      case Routes.returns:
        // Optional: the order to open straight away (from Today's orders).
        page = ReturnsScreen(orderId: settings.arguments as String?);
        break;
      case Routes.search:
        page = const SearchScreen();
        break;
      case Routes.todayOrders:
        page = const TodayOrdersScreen();
        break;
      case Routes.offlineSales:
        page = const OfflineSalesScreen();
        break;
      case Routes.home:
      default:
        page = const CartScreen();
    }
  }

  return MaterialPageRoute(
    settings: settings,
    builder: (_) => Stack(
      children: [
        page,
        // Ambient hardware-scanner capture (a USB/BT keyboard-wedge
        // scanner) on the screens where a scan should add to the cart.
        if (!needsLogin && Routes.scanEnabledRoutes.contains(name))
          const HardwareScanListener(),
      ],
    ),
  );
}
