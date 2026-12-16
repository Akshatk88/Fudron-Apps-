import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/router/app_router.dart';
import '../../../core/services/app_messenger.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/services/socket_service.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/application/auth_state.dart';
import '../../orders/application/orders_controller.dart';
import '../../orders/application/orders_state.dart';
import '../data/models/chat_message.dart';

/// Unread order-chat messages, keyed by order Mongo id.
class OrderChatInbox extends Notifier<Map<String, int>> {
  StreamSubscription<Map<String, dynamic>>? _sub;

  /// Orders whose chat screen is on screen (count, in case one is stacked on
  /// another).
  final Map<String, int> _open = {};

  @override
  Map<String, int> build() {
    _sub = ref.read(socketServiceProvider).onChatMessage.listen(_onMessage);
    ref.onDispose(() => _sub?.cancel());
    return const {};
  }

  int unreadFor(String orderId) => state[orderId] ?? 0;

  bool isOpen(String orderId) => (_open[orderId] ?? 0) > 0;

  /// A chat screen for [orderId] is showing: its messages are not counted or
  /// announced until [closed].
  void opened(String orderId) {
    _open[orderId] = (_open[orderId] ?? 0) + 1;
  }

  void closed(String orderId) {
    final count = (_open[orderId] ?? 0) - 1;
    if (count > 0) {
      _open[orderId] = count;
    } else {
      _open.remove(orderId);
    }
  }

  void markRead(String orderId) {
    if (!state.containsKey(orderId)) return;
    state = Map.of(state)..remove(orderId);
  }

  String? get _partnerId {
    final auth = ref.read(authControllerProvider);
    return auth is AuthAuthenticated ? auth.user.id : null;
  }

  void _onMessage(Map<String, dynamic> data) {
    final message = ChatMessage.tryParse(data);
    if (message == null || message.orderId.isEmpty) return;
    if (!message.belongsToRiderChat) return;
    if (message.isMine(_partnerId)) return;
    if (isOpen(message.orderId)) return;

    // Only orders this rider is delivering now.
    final orders = ref.read(ordersControllerProvider);
    if (orders is OrdersLoaded &&
        orders.activeOrderById(message.orderId) == null) {
      return;
    }

    state = {...state, message.orderId: (state[message.orderId] ?? 0) + 1};
    HapticService.light();
    _announce(message);
  }

  void _announce(ChatMessage message) {
    final messenger = appMessengerKey.currentState;
    if (messenger == null) return;
    final from = switch (message.senderRole) {
      ChatMessage.roleUser => 'customer',
      ChatMessage.roleRestaurant => 'restaurant',
      _ => 'chat',
    };
    final orderId = message.orderId;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          content: Text(
            'New message from $from: ${message.text}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          action: SnackBarAction(
            label: 'OPEN',
            onPressed: () => ref.read(goRouterProvider).push('/chat/$orderId'),
          ),
        ),
      );
  }
}

final orderChatInboxProvider =
    NotifierProvider<OrderChatInbox, Map<String, int>>(OrderChatInbox.new);
