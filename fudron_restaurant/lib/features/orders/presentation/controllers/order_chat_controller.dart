import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/config/router/app_router.dart';
import 'package:food_user_application/core/services/socket_service.dart';
import 'package:food_user_application/features/orders/domain/order_chat_message.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';

class OrderChatState {
  const OrderChatState({this.unread = const {}, this.connected = false});

  /// Messages from the customer / delivery partner that arrived while that
  /// order's chat was closed, by order Mongo id.
  final Map<String, int> unread;

  /// The shared socket is connected (chat can send).
  final bool connected;

  int unreadFor(String orderId) => unread[orderId] ?? 0;

  OrderChatState copyWith({Map<String, int>? unread, bool? connected}) =>
      OrderChatState(
        unread: unread ?? this.unread,
        connected: connected ?? this.connected,
      );
}

/// App-wide side of the order chat, on the restaurant's one shared socket.
class OrderChatController extends Notifier<OrderChatState> {
  SocketService? _socket;
  StreamController<OrderChatMessage>? _incoming;

  /// Messages per order Mongo id, oldest first.
  final Map<String, List<OrderChatMessage>> _threads = {};

  /// Order code shown in notices, per order Mongo id.
  final Map<String, String> _codes = {};

  Set<String> _liveOpen = const {};
  final Map<String, int> _watchers = {};
  final Map<String, int> _openChats = {};
  final Set<String> _joined = {};

  DateTime _lastSendAt = DateTime.fromMillisecondsSinceEpoch(0);
  Future<void> _sendChain = Future.value();
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _notice;

  static const int _maxPerThread = 200;

  @override
  OrderChatState build() {
    final socket = ref.watch(socketServiceProvider);
    _socket = socket;
    _threads.clear();
    _codes.clear();
    _joined.clear();
    _liveOpen = const {};
    final incoming = StreamController<OrderChatMessage>.broadcast();
    _incoming = incoming;

    final handlers = <String, void Function(dynamic)>{
      'chat:message': _onMessage,
      'connect': (_) => _onConnect(),
      'disconnect': (_) => _onDisconnect(),
    };
    var disposed = false;
    unawaited(
      socket.connect().then((_) {
        if (disposed) return;
        handlers.forEach(socket.on);
        if (socket.isConnected) _onConnect();
      }),
    );

    ref.listen<AsyncValue<List<OrderModel>>>(liveOrdersControllerProvider, (
      _,
      next,
    ) {
      final orders = next.value;
      if (orders != null) _onLiveOrders(orders);
    }, fireImmediately: true);

    ref.onDispose(() {
      disposed = true;
      handlers.forEach(socket.off);
      incoming.close();
      if (identical(_incoming, incoming)) _incoming = null;
      if (identical(_socket, socket)) _socket = null;
    });

    return const OrderChatState();
  }

  /// Live messages for every order; filter by [OrderChatMessage.orderId].
  Stream<OrderChatMessage> get incoming =>
      _incoming?.stream ?? const Stream.empty();

  bool get isConnected => _socket?.isConnected ?? false;

  /// The messages known for [orderId] (live ones and loaded history).
  List<OrderChatMessage> messagesFor(String orderId) =>
      _threads[orderId] ?? const [];

  /// Adds loaded history to [orderId]'s thread; returns the whole thread.
  List<OrderChatMessage> addHistory(
    String orderId,
    List<OrderChatMessage> history,
  ) {
    final merged = _cap(mergeChatMessages(messagesFor(orderId), history));
    _threads[orderId] = merged;
    return merged;
  }

  /// A screen shows [order] (details, a card): stay in its room so its messages
  /// arrive and count as unread.
  void watch(String orderId, {String? orderCode}) {
    if (orderId.isEmpty) return;
    if (orderCode != null && orderCode.isNotEmpty) _codes[orderId] = orderCode;
    _watchers.update(orderId, (n) => n + 1, ifAbsent: () => 1);
    _syncRooms();
  }

  void unwatch(String orderId) {
    _decrement(_watchers, orderId);
    _syncRooms();
  }

  /// The chat for [orderId] is on screen: no unread count or notice for it, and
  /// its badge is cleared.
  void openChat(String orderId, {String? orderCode}) {
    if (orderId.isEmpty) return;
    if (orderCode != null && orderCode.isNotEmpty) _codes[orderId] = orderCode;
    _openChats.update(orderId, (n) => n + 1, ifAbsent: () => 1);
    _syncRooms();
    markRead(orderId);
  }

  void closeChat(String orderId) {
    _decrement(_openChats, orderId);
    _syncRooms();
  }

  bool isChatOpen(String orderId) => (_openChats[orderId] ?? 0) > 0;

  void markRead(String orderId) {
    if (!ref.mounted || state.unreadFor(orderId) == 0) return;
    state = state.copyWith(unread: {...state.unread}..remove(orderId));
  }

  /// Sends [text] to [orderId]'s chat.
  Future<bool> send(String orderId, String text, {String senderName = ''}) {
    final body = normalizeChatText(text);
    if (orderId.isEmpty || body.isEmpty) return Future.value(false);
    final run = _sendChain.then((_) async {
      final wait = orderChatMinSendGap - DateTime.now().difference(_lastSendAt);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      final socket = _socket;
      if (socket == null || !socket.isConnected) return false;
      // The echo only comes back through the room.
      if (_joined.add(orderId)) socket.emit('join-tracking', orderId);
      socket.emitWithAck(
        'chat:send',
        {
          'orderId': orderId,
          'text': body,
          // For the customer only.
          'recipientRole': 'user',
          'to': 'user',
          if (senderName.trim().isNotEmpty) 'senderName': senderName.trim(),
        },
        // `{ok, message}`: the saved message, shown even if the room echo is
        // missed.
        (reply) {
          if (!ref.mounted || reply is! Map) return;
          if (reply['message'] is Map) _onMessage(reply['message']);
        },
      );
      _lastSendAt = DateTime.now();
      return true;
    });
    _sendChain = run.then<void>((_) {}, onError: (_) {});
    return run;
  }

  // socket events

  void _onConnect() {
    // A (re)connected socket is in no tracking room yet.
    _joined.clear();
    _syncRooms();
    if (ref.mounted && !state.connected) {
      state = state.copyWith(connected: true);
    }
  }

  void _onDisconnect() {
    _joined.clear();
    if (ref.mounted && state.connected) {
      state = state.copyWith(connected: false);
    }
  }

  void _onMessage(dynamic data) {
    final message = OrderChatMessage.tryParse(data);
    if (message == null || !ref.mounted) return;
    // The rider's chat with the customer is not shown here.
    if (!message.belongsToRestaurantChat) return;
    var orderId = message.orderId;
    if (orderId.isEmpty && message.orderRef.isNotEmpty) {
      orderId = _codes.entries
          .firstWhere(
            (e) =>
                e.value == message.orderRef ||
                e.value == 'FOD-${message.orderRef}',
            orElse: () => const MapEntry('', ''),
          )
          .key;
    }
    if (orderId.isEmpty) return;
    final before = messagesFor(orderId);
    final after = _cap(mergeChatMessages(before, [message]));
    if (identical(after, before)) return; // already have it
    _threads[orderId] = after;
    _incoming?.add(message);

    if (isUnreadChatMessage(message, chatOpen: isChatOpen(orderId))) {
      state = state.copyWith(
        unread: {...state.unread, orderId: state.unreadFor(orderId) + 1},
      );
      _showNotice(orderId, message);
    }
  }

  // rooms

  void _onLiveOrders(List<OrderModel> orders) {
    final open = <String>{};
    for (final o in orders) {
      if (o.id.isEmpty) continue;
      _codes[o.id] = o.formattedDisplayId;
      if (isOrderChatOpen(o.orderStatus)) open.add(o.id);
    }
    _liveOpen = open;
    // Forget the threads of orders nothing shows any more.
    final keep = _wanted();
    _threads.removeWhere((id, _) => !keep.contains(id));
    _syncRooms();
  }

  Set<String> _wanted() => {
    ..._liveOpen,
    ..._watchers.keys,
    ..._openChats.keys,
  };

  void _syncRooms() {
    final socket = _socket;
    if (socket == null || !socket.isConnected) return;
    final wanted = _wanted();
    for (final id in wanted) {
      if (_joined.add(id)) socket.emit('join-tracking', id);
    }
    for (final id in _joined.difference(wanted).toList()) {
      socket.emit('leave-tracking', id);
      _joined.remove(id);
    }
  }

  static void _decrement(Map<String, int> counts, String id) {
    final n = (counts[id] ?? 0) - 1;
    if (n <= 0) {
      counts.remove(id);
    } else {
      counts[id] = n;
    }
  }

  static List<OrderChatMessage> _cap(List<OrderChatMessage> list) =>
      list.length <= _maxPerThread
      ? list
      : list.sublist(list.length - _maxPerThread);

  // notice

  void _showNotice(String orderId, OrderChatMessage message) {
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final who = message.senderRole == ChatSenderRole.driver
        ? 'delivery partner'
        : 'customer';
    var code = _codes[orderId] ?? message.orderRef;
    if (code.isEmpty) code = orderId;
    // One chat notice at a time: a newer message replaces the older notice
    // (other snackbars are left alone).
    _notice?.close();
    final controller = messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: const Color(0xFF1F1F1F),
        duration: const Duration(seconds: 5),
        content: Row(
          children: [
            const Icon(
              Icons.chat_bubble_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'New message from $who — Order #$code',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'OPEN',
          textColor: const Color(0xFFFF6666),
          onPressed: () {
            if (isChatOpen(orderId)) return;
            ref.read(goRouterProvider).push('/order-chat/$orderId');
          },
        ),
      ),
    );
    _notice = controller;
    controller.closed.whenComplete(() {
      if (identical(_notice, controller)) _notice = null;
    });
  }
}

final orderChatControllerProvider =
    NotifierProvider<OrderChatController, OrderChatState>(
      OrderChatController.new,
    );
