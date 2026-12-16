import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_model.dart';

/// Remembers, on this device, which conversation (restaurant or delivery
/// partner) each of the user's own order-chat messages was sent to.
class ChatThreadLocalDataSource {
  ChatThreadLocalDataSource();

  static const _key = 'order_chat_own_targets_v1';

  Map<String, ({ChatPeer peer, int savedAtMs})>? _cache;
  Future<void> _writes = Future.value();

  Future<Map<String, ({ChatPeer peer, int savedAtMs})>> _load() async {
    final cached = _cache;
    if (cached != null) return cached;
    Map<String, ({ChatPeer peer, int savedAtMs})> entries;
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      entries = raw == null
          ? {}
          : OrderChat.decodeOwnTargets(jsonDecode(raw), DateTime.now());
    } catch (_) {
      entries = {};
    }
    return _cache ??= entries;
  }

  /// Message `_id` → peer, for every remembered own message.
  Future<Map<String, ChatPeer>> readAll() async {
    final entries = await _load();
    return {for (final e in entries.entries) e.key: e.value.peer};
  }

  /// Remembers [targets] (message `_id` → peer) and prunes expired entries.
  Future<void> remember(Map<String, ChatPeer> targets) async {
    if (targets.isEmpty) return;
    final entries = await _load();
    final now = DateTime.now();
    for (final e in targets.entries) {
      if (e.key.isEmpty) continue;
      entries[e.key] = (peer: e.value, savedAtMs: now.millisecondsSinceEpoch);
    }
    final kept = OrderChat.decodeOwnTargets(
      OrderChat.encodeOwnTargets(entries),
      now,
    );
    entries
      ..clear()
      ..addAll(kept);
    final encoded = jsonEncode(OrderChat.encodeOwnTargets(entries));
    _writes = _writes.then((_) async {
      try {
        await (await SharedPreferences.getInstance()).setString(_key, encoded);
      } catch (_) {
        // Not persisted: the message falls back to the default thread on the
        // next launch — never an error.
      }
    });
    await _writes;
  }
}
