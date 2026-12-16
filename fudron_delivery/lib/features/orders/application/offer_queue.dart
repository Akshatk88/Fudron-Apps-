import '../data/models/delivery_order.dart';

/// Offers waiting behind the one on screen.
class OfferQueue {
  OfferQueue({
    this.maxLength = 20,
    this.maxAge = const Duration(seconds: 45),
    this.minRemaining = const Duration(seconds: 3),
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now;

  final int maxLength;
  final Duration maxAge;

  /// An offer with less than this left is not worth putting on screen.
  final Duration minRemaining;
  final DateTime Function() _now;

  final List<_Queued> _items = <_Queued>[];

  int get length => _items.length;
  bool get isEmpty => _items.isEmpty;

  static bool matches(DeliveryOrder order, Iterable<String?> ids) {
    for (final raw in ids) {
      final id = raw?.trim() ?? '';
      if (id.isEmpty) continue;
      if (id == order.id ||
          (order.orderCode.isNotEmpty && id == order.orderCode)) {
        return true;
      }
    }
    return false;
  }

  bool contains(Iterable<String?> ids) =>
      _items.any((q) => matches(q.order, ids));

  /// Queues [order].
  bool add(DeliveryOrder order) {
    if (order.id.isEmpty) return false;
    final ids = [order.id, order.orderCode];
    for (var i = 0; i < _items.length; i++) {
      if (matches(_items[i].order, ids)) {
        final waiting = _items[i].order;
        if (waiting.restaurant.name.isEmpty &&
            order.restaurant.name.isNotEmpty) {
          _items[i] = _Queued(order, _items[i].queuedAt);
        }
        return false;
      }
    }
    _items.add(_Queued(order, _now()));
    // Oldest offers are the likeliest to be gone already.
    while (_items.length > maxLength) {
      _items.removeAt(0);
    }
    return true;
  }

  /// Drops every waiting offer named by any of [ids].
  void removeWhereIds(Iterable<String?> ids) {
    final list = ids.toList(growable: false);
    _items.removeWhere((q) => matches(q.order, list));
  }

  void clear() => _items.clear();

  /// The oldest offer still worth showing, removed from the queue.
  DeliveryOrder? takeNext({bool Function(DeliveryOrder order)? discard}) {
    while (_items.isNotEmpty) {
      final next = _items.removeAt(0);
      if (_isExpired(next)) continue;
      if (discard != null && discard(next.order)) continue;
      return next.order;
    }
    return null;
  }

  bool _isExpired(_Queued q) {
    final now = _now();
    final deadline = q.order.acceptanceDeadlineAt ?? q.queuedAt.add(maxAge);
    return deadline.difference(now) < minRemaining;
  }
}

class _Queued {
  const _Queued(this.order, this.queuedAt);
  final DeliveryOrder order;
  final DateTime queuedAt;
}
