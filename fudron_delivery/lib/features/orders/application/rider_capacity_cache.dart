import 'package:shared_preferences/shared_preferences.dart';

class RiderCapacityCache {
  RiderCapacityCache._();

  static const _prefKey = 'rider_can_accept_more';

  /// In-memory copy for synchronous reads in the main isolate.
  static bool? current;

  /// True unless the rider is known to be at their order limit.
  static Future<bool> canAcceptMore() async {
    if (current != null) return current!;
    try {
      final prefs = await SharedPreferences.getInstance();
      // Another isolate (the app) may have written it since this one started.
      await prefs.reload();
      return prefs.getBool(_prefKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> write(bool? canAcceptMore) async {
    current = canAcceptMore;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (canAcceptMore == null) {
        await prefs.remove(_prefKey);
      } else {
        await prefs.setBool(_prefKey, canAcceptMore);
      }
    } catch (_) {
      // Best-effort; the in-memory value still applies this session.
    }
  }
}
