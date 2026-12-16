import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Orders this rider turned down, so they are not offered to them again.
class RejectedOffersStore {
  RejectedOffersStore._();

  static const prefKey = 'rider_rejected_orders';
  static const ttl = Duration(hours: 12);

  /// id or order code → when it was rejected (ms since epoch).
  static final Map<String, int> _entries = <String, int>{};
  static Future<void>? _loading;

  /// Reads the saved entries once per isolate.
  static Future<void> ensureLoaded() => _loading ??= _load();

  static Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = decode(prefs.getString(prefKey));
      // Entries added before the load finished win over the saved ones.
      _entries.addAll({...saved, ..._entries});
      prune(_entries, DateTime.now());
    } catch (_) {
      // Best-effort; the in-memory set still applies this session.
    }
  }

  /// Whether [id] (a Mongo `_id` or an order code) was rejected within [ttl].
  static bool contains(String? id) => isRejected(_entries, id, DateTime.now());

  /// Records a rejection for every non-empty id in [ids].
  static Future<void> add(Iterable<String?> ids) async {
    await ensureLoaded();
    final now = DateTime.now();
    var changed = false;
    for (final id in ids) {
      final key = id?.trim() ?? '';
      if (key.isEmpty) continue;
      _entries[key] = now.millisecondsSinceEpoch;
      changed = true;
    }
    if (changed) await _save(now);
  }

  /// Forgets [ids] — the rider took the order after all.
  static Future<void> remove(Iterable<String?> ids) async {
    await ensureLoaded();
    var changed = false;
    for (final id in ids) {
      final key = id?.trim() ?? '';
      if (key.isNotEmpty && _entries.remove(key) != null) changed = true;
    }
    if (changed) await _save(DateTime.now());
  }

  static Future<void> _save(DateTime now) async {
    prune(_entries, now);
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_entries.isEmpty) {
        await prefs.remove(prefKey);
      } else {
        await prefs.setString(prefKey, encode(_entries));
      }
    } catch (_) {
      // Best-effort; the in-memory set still applies this session.
    }
  }

  @visibleForTesting
  static void resetForTest() {
    _entries.clear();
    _loading = null;
  }

  /// Parses the saved JSON (`{ id: msSinceEpoch }`); anything unreadable is
  /// dropped.
  @visibleForTesting
  static Map<String, int> decode(String? raw) {
    if (raw == null || raw.trim().isEmpty) return <String, int>{};
    try {
      final json = jsonDecode(raw);
      if (json is! Map) return <String, int>{};
      final out = <String, int>{};
      json.forEach((key, value) {
        final at = value is num ? value.toInt() : int.tryParse('$value');
        final id = key.toString().trim();
        if (id.isNotEmpty && at != null) out[id] = at;
      });
      return out;
    } catch (_) {
      return <String, int>{};
    }
  }

  @visibleForTesting
  static String encode(Map<String, int> entries) => jsonEncode(entries);

  /// Drops entries older than [ttl] (and any dated in the future, which a clock
  /// change could leave behind) from [entries].
  @visibleForTesting
  static void prune(Map<String, int> entries, DateTime now) {
    final nowMs = now.millisecondsSinceEpoch;
    entries.removeWhere(
      (_, at) => at > nowMs || nowMs - at >= ttl.inMilliseconds,
    );
  }

  @visibleForTesting
  static bool isRejected(Map<String, int> entries, String? id, DateTime now) {
    final key = id?.trim() ?? '';
    if (key.isEmpty) return false;
    final at = entries[key];
    if (at == null) return false;
    final age = now.millisecondsSinceEpoch - at;
    return age >= 0 && age < ttl.inMilliseconds;
  }

  /// Whether a raw `GET /orders/available` entry is an offer this rider
  /// rejected.
  static bool isRejectedOffer(
    Map<String, dynamic> raw, {
    bool Function(String? id)? rejected,
  }) {
    final check = rejected ?? contains;
    if (raw['dispatchOfferType'] == 'split_leg') return false;
    if (raw['assignedDispatchLeg'] != null) return false;
    final partner = raw['deliveryPartnerId'];
    if (partner != null && partner.toString().trim().isNotEmpty) return false;
    return check(raw['_id']?.toString()) ||
        check(raw['orderMongoId']?.toString()) ||
        check(raw['orderId']?.toString()) ||
        check(raw['order_id']?.toString());
  }
}
