import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/services/order_alert_service.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/services/socket_service.dart';
import 'package:food_user_application/core/utils/coalesced_task.dart';
import 'package:food_user_application/features/orders/data/order_repository.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';

class LiveOrdersController extends AsyncNotifier<List<OrderModel>> {
  bool _socketWired = false;
  AppLifecycleListener? _lifecycleListener;

  late final CoalescedTask _refresh = CoalescedTask(_fetchAndApply);

  @override
  Future<List<OrderModel>> build() async {
    await _wireSocket();
    _lifecycleListener ??= AppLifecycleListener(onResume: refresh);
    ref.onDispose(() {
      _lifecycleListener?.dispose();
      _lifecycleListener = null;
    });
    return _dedupe(await ref.read(orderRepositoryProvider).listCurrent());
  }

  static String? _eventOrderId(Map data) =>
      (data['orderMongoId'] ?? data['orderId'] ?? data['_id'])?.toString();

  Future<void> _wireSocket() async {
    if (_socketWired) return;
    _socketWired = true;
    final socket = ref.read(socketServiceProvider);
    await socket.connect();

    final handlers = <String, void Function(dynamic)>{
      'new_order': (data) {
        if (data is Map) {
          ref
              .read(orderAlertServiceProvider)
              .handleNewOrder(Map<String, dynamic>.from(data));
        }
        refresh();
      },
      'order_status_update': (data) {
        if (data is Map) {
          final status = (data['orderStatus'] ?? data['status'])
              ?.toString()
              .toLowerCase();
          if (status != null &&
              (status.contains('cancel') || status.contains('reject'))) {
            ref.read(orderAlertServiceProvider).stopAlert(_eventOrderId(data));
          }
        }
        refresh();
      },
      'order_cancelled': (data) {
        if (data is Map) {
          final id = _eventOrderId(data);
          if (id != null) ref.read(orderAlertServiceProvider).stopAlert(id);
        }
        refresh();
      },
      'cancel_order': (data) {
        if (data is Map) {
          final id = _eventOrderId(data);
          if (id != null) ref.read(orderAlertServiceProvider).stopAlert(id);
        }
        refresh();
      },
      'order_accepted': (_) => refresh(),
      'order_rejected': (data) {
        if (data is Map) {
          ref.read(orderAlertServiceProvider).stopAlert(_eventOrderId(data));
        } else {
          ref.read(orderAlertServiceProvider).stopAlert();
        }
        refresh();
      },
      'connect': (_) => refresh(),
    };
    handlers.forEach(socket.on);
    ref.onDispose(() {
      _socketWired = false;
      handlers.forEach(socket.off);
    });
  }

  Future<void> refresh() => _refresh();

  Future<void> _fetchAndApply() async {
    final next = await AsyncValue.guard(
      () async =>
          _dedupe(await ref.read(orderRepositoryProvider).listCurrent()),
    );
    if (ref.mounted) state = next;
  }

  /// The same order must never show as two cards.
  static List<OrderModel> _dedupe(List<OrderModel> orders) =>
      dedupeById(orders, (o) => o.id);

  Future<void> updateStatus(
    String orderId,
    String orderStatus, {
    String? note,
  }) async {
    final wasAwaitingAnswer =
        state.value?.any(
          (o) =>
              (o.id == orderId || o.displayId == orderId) &&
              const {'created', 'placed', 'pending'}.contains(o.orderStatus),
        ) ??
        false;
    try {
      await ref
          .read(orderRepositoryProvider)
          .updateStatus(orderId, orderStatus, note: note);
      if (wasAwaitingAnswer) {
        unawaited(ref.read(orderAlertServiceProvider).orderAnswered(orderId));
      }
    } catch (e) {
      // Someone else (customer, admin, rider, another device, the overlay) may
      // have moved the order first.
      await refresh();
      throw await staleUpdateError(
            ref.read(orderRepositoryProvider),
            orderId,
            orderStatus,
          ) ??
          e;
    }
    await refresh();
  }

  Future<void> resendNotification(String orderId) async {
    await ref.read(orderRepositoryProvider).resendNotification(orderId);
  }

  Future<OrderModel> handOverTakeaway(String orderId, String code) async {
    try {
      final order = await ref
          .read(orderRepositoryProvider)
          .handOverTakeaway(orderId, code);
      await refresh();
      return order;
    } catch (e) {
      await refresh();
      throw await staleUpdateError(
            ref.read(orderRepositoryProvider),
            orderId,
            'delivered',
          ) ??
          e;
    }
  }
}

Future<ApiException?> staleUpdateError(
  OrderRepository repo,
  String orderId,
  String attempted,
) async {
  try {
    final latest = await repo.getById(orderId);
    if (latest.orderStatus == attempted) {
      return ApiException('This order was already updated.');
    }
    if (latest.isCancelled) {
      return ApiException('This order was cancelled.');
    }
    const order = [
      'created',
      'confirmed',
      'preparing',
      'ready_for_pickup',
      'reached_pickup',
      'picked_up',
      'reached_drop',
      'delivered',
    ];
    final now = order.indexOf(latest.orderStatus);
    final want = order.indexOf(attempted);
    if (attempted.startsWith('cancel') && now > 1 ||
        now >= 0 && want >= 0 && now >= want) {
      return ApiException(
        'This order was already updated to "${latest.orderStatus.replaceAll('_', ' ')}".',
      );
    }
  } catch (_) {}
  return null;
}

final liveOrdersControllerProvider =
    AsyncNotifierProvider<LiveOrdersController, List<OrderModel>>(
      LiveOrdersController.new,
    );
