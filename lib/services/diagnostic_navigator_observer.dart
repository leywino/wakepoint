import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/utils/logger.dart';

/// Records route transitions as breadcrumbs without touching navigation
/// behavior. Route arguments are intentionally not logged.
class DiagnosticNavigatorObserver extends NavigatorObserver {
  String _name(Route<dynamic>? route) {
    if (route == null) return 'none';
    return route.settings.name ?? route.runtimeType.toString();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    log('Opened ${_name(route)}', tag: 'Navigation');
    super.didPush(route, previousRoute);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    log('Closed ${_name(route)}', tag: 'Navigation');
    super.didPop(route, previousRoute);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    log(
      'Replaced ${_name(oldRoute)} with ${_name(newRoute)}',
      tag: 'Navigation',
    );
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
  }
}
