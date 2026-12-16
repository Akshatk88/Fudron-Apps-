import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/config/api_config.dart';
import '../core/services/activity_tracker.dart';
import 'network_providers.dart';

/// App-wide screen-view / app-event batcher (see [ActivityTracker]).
final activityTrackerProvider = Provider<ActivityTracker>((ref) {
  final client = ref.watch(apiClientProvider);
  final tracker = ActivityTracker(
    send: (events) =>
        client.post<dynamic>(ApiPaths.activityEvents, body: {'events': events}),
    platform: activityPlatformName(),
  );
  ref.onDispose(tracker.dispose);
  return tracker;
});
