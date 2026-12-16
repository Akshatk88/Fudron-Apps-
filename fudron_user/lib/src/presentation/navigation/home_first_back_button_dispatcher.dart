import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_router.dart';
import 'route_names.dart';

/// Sends the system/gesture back button Home before it ever gets a chance to
/// close the app.
class HomeFirstBackButtonDispatcher extends RootBackButtonDispatcher {
  @override
  Future<bool> didPopRoute() async {
    if (await super.didPopRoute()) return true;

    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return false;
    GoRouter.of(context).go(RouteNames.home);
    return true;
  }
}
