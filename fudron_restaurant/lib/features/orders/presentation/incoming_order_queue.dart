import 'dart:collection';

/// One new order waiting for the in-app Accept/Reject dialog.
typedef IncomingOrderEntry = ({String orderId, String fssaiWarning});

/// Puts the in-app Accept/Reject dialogs for a burst of new orders in line: one
/// dialog at a time, the rest shown in arrival order as each is answered.
class IncomingOrderQueue {
  String? _showing;
  final LinkedHashMap<String, String> _waiting = LinkedHashMap();

  /// The order whose dialog is on screen, if any.
  String? get showing => _showing;

  /// Orders waiting behind the one on screen.
  int get waitingCount => _waiting.length;

  bool contains(String orderId) =>
      orderId == _showing || _waiting.containsKey(orderId);

  /// Offers [orderId] for a dialog.
  bool offer(String orderId, {String fssaiWarning = ''}) {
    if (orderId.isEmpty || contains(orderId)) return false;
    if (_showing == null) {
      _showing = orderId;
      return true;
    }
    _waiting[orderId] = fssaiWarning;
    return false;
  }

  /// Drops a waiting order (answered or cancelled elsewhere).
  void remove(String orderId) => _waiting.remove(orderId);

  /// The dialog on screen closed.
  IncomingOrderEntry? next({bool Function(String orderId)? skip}) {
    _showing = null;
    while (_waiting.isNotEmpty) {
      final orderId = _waiting.keys.first;
      final fssaiWarning = _waiting.remove(orderId)!;
      if (skip != null && skip(orderId)) continue;
      _showing = orderId;
      return (orderId: orderId, fssaiWarning: fssaiWarning);
    }
    return null;
  }

  void clear() {
    _showing = null;
    _waiting.clear();
  }
}
