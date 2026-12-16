import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'route_names.dart';

extension SafeBackNavigation on BuildContext {
  /// A back action that always does something.
  void backOr([String fallbackRoute = RouteNames.home]) {
    if (canPop()) {
      pop();
    } else {
      go(fallbackRoute);
    }
  }
}
