import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers when the rider accepted each order, so the "order delivered"
/// message can say how long the delivery took ("Delivered in 15 mins").
class DeliveryTimingStore {
  DeliveryTimingStore._();

  static const prefKey = 'rider_order_accepted_at';
  static const ttl = Duration(hours: 24);

  /// Remembers [acceptedAt] (default now) for every non-empty key, unless a
  /// time is already stored for it (a re-read must not restart the clock).
  static Future<void> recordAccepted(
    Iterable<String?> keys, {
    DateTime? acceptedAt,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _decode(prefs.getString(prefKey));
      final at = (acceptedAt ?? DateTime.now()).millisecondsSinceEpoch;
      var changed = false;
      for (final k in keys) {
        final key = k?.trim() ?? '';
        if (key.isEmpty || map.containsKey(key)) continue;
        map[key] = at;
        changed = true;
      }
      if (changed) await prefs.setString(prefKey, jsonEncode(_prune(map)));
    } catch (e) {
      debugPrint('[DeliveryTiming] record failed: $e');
    }
  }

  /// Whole minutes from acceptance to [deliveredAt] (default now), or null when
  /// no acceptance time is known.
  static Future<int?> minutesFor(
    Iterable<String?> keys, {
    DateTime? serverAcceptedAt,
    DateTime? deliveredAt,
  }) async {
    DateTime? start = serverAcceptedAt;
    if (start == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final map = _decode(prefs.getString(prefKey));
        for (final k in keys) {
          final ms = map[k?.trim() ?? ''];
          if (ms != null) {
            start = DateTime.fromMillisecondsSinceEpoch(ms);
            break;
          }
        }
      } catch (_) {}
    }
    if (start == null) return null;
    final end = deliveredAt ?? DateTime.now();
    final mins = end.difference(start).inSeconds / 60;
    if (mins < 0 || mins > 24 * 60) return null;
    return mins < 1 ? 1 : mins.round();
  }

  /// "Delivered in 15 mins" / "Delivered in 1 hr 5 mins".
  static String label(int minutes) {
    if (minutes < 60) {
      return 'Delivered in $minutes ${minutes == 1 ? 'min' : 'mins'}';
    }
    final h = minutes ~/ 60;
    final m = minutes % 60;
    final hours = '$h ${h == 1 ? 'hr' : 'hrs'}';
    return m == 0 ? 'Delivered in $hours' : 'Delivered in $hours $m mins';
  }

  static Map<String, int> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return <String, int>{};
    try {
      final d = jsonDecode(raw);
      if (d is! Map) return <String, int>{};
      return {
        for (final e in d.entries)
          if (e.value is num) e.key.toString(): (e.value as num).toInt(),
      };
    } catch (_) {
      return <String, int>{};
    }
  }

  static Map<String, int> _prune(Map<String, int> map) {
    final cutoff = DateTime.now().subtract(ttl).millisecondsSinceEpoch;
    map.removeWhere((_, v) => v < cutoff);
    return map;
  }
}
