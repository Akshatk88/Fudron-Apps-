import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/utils/order_reference_text.dart';
import 'package:food_user_application/features/orders/data/order_repository.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/controllers/order_history_controller.dart';

/// Finds the code (`#FOD-…`) of an order known only by its Mongo id — what
/// server notification texts carry.
class OrderCodeResolver {
  OrderCodeResolver(this._ref);

  final Ref _ref;

  /// Ids whose lookup failed — not asked again this session.
  final Set<String> _unknown = {};
  final Map<String, Future<String?>> _inFlight = {};

  /// The code from the cache or the loaded order lists; never hits the network.
  String? cached(String mongoId) {
    final id = mongoId.toLowerCase();
    final known = OrderCodeCache.lookup(id);
    if (known != null) return known;
    for (final order in _loadedOrders()) {
      if (order.id.toLowerCase() == id) return _remember(order);
    }
    return null;
  }

  /// [cached], else one detail request.
  Future<String?> resolve(String mongoId) {
    final id = mongoId.toLowerCase();
    final hit = cached(id);
    if (hit != null) return Future.value(hit);
    if (_unknown.contains(id)) return Future.value(null);
    return _inFlight.putIfAbsent(id, () async {
      try {
        final order = await _ref.read(orderRepositoryProvider).getById(id);
        final code = _remember(order, mongoId: id);
        if (code == null) _unknown.add(id);
        return code;
      } catch (_) {
        _unknown.add(id);
        return null;
      } finally {
        _inFlight.remove(id);
      }
    });
  }

  /// Resolves up to [max] of [mongoIds] in parallel (the rest fall back to
  /// "your order" wording), so a long inbox can't fan out into many requests.
  Future<void> resolveAll(Iterable<String> mongoIds, {int max = 10}) async {
    final pending = mongoIds
        .map((id) => id.toLowerCase())
        .where((id) => cached(id) == null && !_unknown.contains(id))
        .toSet()
        .take(max)
        .toList();
    if (pending.isEmpty) return;
    await Future.wait(pending.map(resolve));
  }

  /// Only lists that are already loaded — reading a provider that does not
  /// exist yet would start its own network fetch.
  Iterable<OrderModel> _loadedOrders() sync* {
    if (_ref.exists(liveOrdersControllerProvider)) {
      yield* _ref.read(liveOrdersControllerProvider).value ?? const [];
    }
    if (_ref.exists(orderHistoryControllerProvider)) {
      yield* _ref.read(orderHistoryControllerProvider).value?.orders ??
          const [];
    }
  }

  String? _remember(OrderModel order, {String? mongoId}) {
    if (order.displayId.trim().isEmpty) return null;
    final code = order.formattedDisplayId;
    OrderCodeCache.remember(mongoId ?? order.id, code);
    if (order.id.isNotEmpty) OrderCodeCache.remember(order.id, code);
    return code;
  }
}

final orderCodeResolverProvider = Provider<OrderCodeResolver>(
  OrderCodeResolver.new,
);
