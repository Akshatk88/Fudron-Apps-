import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/failures.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/order_model.dart';
import '../../../di/chat_providers.dart';
import '../../../di/order_providers.dart';
import '../../../di/socket_providers.dart';
import '../../../platform/realtime/socket_service.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../orders/viewmodels/order_tracking_viewmodel.dart';

export '../../../data/models/chat_model.dart' show ChatPeer;

/// Everything one order conversation needs to start — passed via `go_router`'s
/// `extra`.
class ChatArgs {
  /// Mongo `_id` or human code — whichever the caller has.
  final String orderId;

  /// Human code (`FOD-…`) when known.
  final String orderRef;

  /// Seed for the open/closed gate; refreshed live once the chat loads.
  final String? orderStatus;
  final String restaurantName;
  final String partnerName;

  /// Whose conversation this is: the restaurant's or the delivery partner's.
  final ChatPeer focus;

  const ChatArgs({
    required this.orderId,
    this.orderRef = '',
    this.orderStatus,
    this.restaurantName = '',
    this.partnerName = '',
    this.focus = ChatPeer.restaurant,
  });

  /// [peer]'s conversation of [order].
  factory ChatArgs.forOrder(OrderModel order, ChatPeer peer) => ChatArgs(
    orderId: order.id,
    orderRef: order.orderNumber,
    orderStatus: order.orderStatus,
    restaurantName: order.restaurantName,
    partnerName: order.deliveryPartner?.name.trim() ?? '',
    focus: peer,
  );

  @override
  bool operator ==(Object other) =>
      other is ChatArgs &&
      other.orderId == orderId &&
      other.orderRef == orderRef &&
      other.focus == focus;

  @override
  int get hashCode => Object.hash(orderId, orderRef, focus);
}

bool _isMongoId(String id) => RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(id);

class OrderChatState {
  /// Every message of the order's (server-side shared) room — both
  /// conversations.
  final List<OrderChatMessage> messages;

  /// Whose conversation this is.
  final ChatPeer peer;

  /// Own message `_id` → the conversation it was sent to (remembered on this
  /// device).
  final Map<String, ChatPeer> ownTargets;
  final bool isLoading;

  /// History load error (shown with a retry when there's nothing to show).
  final String? error;

  /// 403 — the user isn't a participant of this order.
  final bool forbidden;
  final bool connected;

  /// Null until known.
  final String? orderStatus;
  final String orderMongoId;
  final String orderRef;
  final String restaurantName;
  final String partnerName;

  const OrderChatState({
    this.messages = const [],
    this.peer = ChatPeer.restaurant,
    this.ownTargets = const {},
    this.isLoading = true,
    this.error,
    this.forbidden = false,
    this.connected = false,
    this.orderStatus,
    this.orderMongoId = '',
    this.orderRef = '',
    this.restaurantName = '',
    this.partnerName = '',
  });

  /// The messages of this conversation only ([peer]'s messages + the user's own
  /// messages addressed to [peer]).
  List<OrderChatMessage> get thread =>
      OrderChat.thread(messages, peer, ownTargets: ownTargets);

  bool get isOpen => OrderChat.isOpenFor(orderStatus);

  /// Closed is only claimed once the status is actually known.
  bool get isClosed => orderStatus != null && !isOpen;

  /// Delivered/completed: history stays readable, sending is off.
  bool get isCompleted => OrderChat.isCompletedStatus(orderStatus);
  bool get canSend => isOpen && orderMongoId.isNotEmpty && !forbidden;

  OrderChatState copyWith({
    List<OrderChatMessage>? messages,
    Map<String, ChatPeer>? ownTargets,
    bool? isLoading,
    String? error,
    bool clearError = false,
    bool? forbidden,
    bool? connected,
    String? orderStatus,
    String? orderMongoId,
    String? orderRef,
    String? restaurantName,
    String? partnerName,
  }) {
    return OrderChatState(
      messages: messages ?? this.messages,
      peer: peer,
      ownTargets: ownTargets ?? this.ownTargets,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
      forbidden: forbidden ?? this.forbidden,
      connected: connected ?? this.connected,
      orderStatus: orderStatus ?? this.orderStatus,
      orderMongoId: orderMongoId ?? this.orderMongoId,
      orderRef: orderRef ?? this.orderRef,
      restaurantName: restaurantName ?? this.restaurantName,
      partnerName: partnerName ?? this.partnerName,
    );
  }
}

/// Conversations currently on screen, as [OrderChat.threadKey] (order Mongo id
/// + peer) — their unread counters don't count.
final openOrderChatsProvider = Provider<Set<String>>((ref) => <String>{});

final orderChatProvider = NotifierProvider.autoDispose
    .family<OrderChatViewModel, OrderChatState, ChatArgs>(
      OrderChatViewModel.new,
    );

/// One order conversation (restaurant or delivery partner): REST history + live
/// `chat:message` over the app's shared socket, filtered to [ChatArgs.focus]'s
/// thread.
class OrderChatViewModel extends Notifier<OrderChatState> {
  final ChatArgs args;
  OrderChatViewModel(this.args);

  /// How long a send waits for the socket to (re)connect before the bubble is
  /// marked "Not sent".
  static const Duration connectWait = Duration(seconds: 8);

  /// The server throttles per socket (one message a second), and both
  /// conversations share the one socket — so the gap is app-wide.
  static DateTime _lastSendAt = DateTime.fromMillisecondsSinceEpoch(0);

  late SocketService _socket;
  late Set<String> _openChats;
  String? _senderName;

  StreamSubscription<ChatSocketMessage>? _chatSub;
  StreamSubscription<bool>? _connectionSub;
  StreamSubscription<OrderSocketMessage>? _orderSub;
  final Map<String, Timer> _echoTimers = {};
  String? _joinedRoom;
  bool _disposed = false;
  bool _historyInFlight = false;

  int _localSeq = 0;
  Future<void> _sendChain = Future.value();

  ChatPeer get _peer => args.focus;

  @override
  OrderChatState build() {
    ref.read(socketConnectionProvider);
    _socket = ref.read(socketServiceProvider);
    _openChats = ref.read(openOrderChatsProvider);
    _senderName = ref.read(authViewModelProvider).value?.name.trim();
    ref.onDispose(_dispose);

    _chatSub = _socket.chatMessages.listen(_onSocketMessage);
    _connectionSub = _socket.connectionChanges.listen(_onConnection);
    _orderSub = _socket.orderEvents.listen(_onOrderEvent);

    // The tracking screen already follows this order's status live.
    ref.listen<OrderTrackingState>(orderTrackingProvider, (_, next) {
      final order = next.order;
      if (order != null && _isThisOrder(order.id, order.orderNumber)) {
        _applyOrder(order);
      }
    });

    final mongoId = _isMongoId(args.orderId) ? args.orderId : '';
    unawaited(Future.microtask(_init));
    return OrderChatState(
      peer: _peer,
      orderStatus: args.orderStatus,
      orderMongoId: mongoId,
      orderRef: args.orderRef,
      restaurantName: args.restaurantName,
      partnerName: args.partnerName,
      connected: _socket.isConnected,
    );
  }

  bool _isThisOrder(String? a, [String? b]) {
    final ids = {
      args.orderId,
      args.orderRef,
      if (!_disposed) state.orderMongoId,
      if (!_disposed) state.orderRef,
    }..remove('');
    return (a != null && ids.contains(a)) || (b != null && ids.contains(b));
  }

  Future<void> _init() async {
    if (_disposed) return;
    if (state.orderMongoId.isNotEmpty) _attachRoom(state.orderMongoId);
    final tracked = ref.read(orderTrackingProvider).order;
    if (tracked != null && _isThisOrder(tracked.id, tracked.orderNumber)) {
      _applyOrder(tracked);
    }
    await _loadOwnTargets();
    await Future.wait([_loadHistory(showLoader: true), _loadOrder()]);
  }

  Future<void> _loadOwnTargets() async {
    try {
      final targets = await ref
          .read(chatThreadLocalDataSourceProvider)
          .readAll();
      if (_disposed || targets.isEmpty) return;
      state = state.copyWith(ownTargets: {...targets, ...state.ownTargets});
    } catch (_) {
      // Unknown targets fall back to the default thread.
    }
  }

  void _setMessages(List<OrderChatMessage> messages) {
    final learnt = OrderChat.learnTargets(messages, state.ownTargets);
    if (learnt.isEmpty) {
      state = state.copyWith(messages: messages);
      return;
    }
    state = state.copyWith(
      messages: messages,
      ownTargets: {...state.ownTargets, ...learnt},
    );
    unawaited(
      ref
          .read(chatThreadLocalDataSourceProvider)
          .remember(learnt)
          .catchError((_) {}),
    );
  }

  /// Retry after a history error.
  Future<void> retry() => _loadHistory(showLoader: true);

  Future<void> _loadHistory({bool showLoader = false}) async {
    if (_disposed || _historyInFlight) return;
    _historyInFlight = true;
    if (showLoader) {
      state = state.copyWith(
        isLoading: state.messages.isEmpty,
        clearError: true,
      );
    }
    try {
      final history = await ref
          .read(chatRemoteDataSourceProvider)
          .getOrderChat(args.orderId);
      if (_disposed) return;
      final merged = OrderChat.mergeAll(state.messages, history);
      _cancelResolvedTimers(merged);
      _setMessages(merged);
      state = state.copyWith(
        isLoading: false,
        clearError: true,
        forbidden: false,
      );
      if (state.orderMongoId.isEmpty && history.isNotEmpty) {
        final id = history.first.orderId;
        if (id.isNotEmpty) {
          state = state.copyWith(orderMongoId: id);
          _attachRoom(id);
        }
      }
    } on AuthFailure {
      // 403: not a participant.
      if (_disposed) return;
      state = state.copyWith(
        isLoading: false,
        forbidden: true,
        error: appL10n.chatNoAccess,
      );
    } on Failure catch (f) {
      if (_disposed) return;
      state = state.copyWith(isLoading: false, error: f.message);
    } catch (_) {
      if (_disposed) return;
      state = state.copyWith(isLoading: false, error: appL10n.chatLoadFailed);
    } finally {
      _historyInFlight = false;
    }
  }

  /// The order gives us its Mongo id (for the room + `chat:send`), its live
  /// status (open/closed gate) and the names for the title / labels.
  Future<void> _loadOrder() async {
    try {
      final order = await ref
          .read(orderRemoteDataSourceProvider)
          .getOrderModel(args.orderId);
      if (_disposed) return;
      _applyOrder(order);
    } catch (_) {
      // Non-fatal: the seed status / history still drive the screen.
    }
  }

  void _applyOrder(OrderModel order) {
    if (_disposed) return;
    final partner = order.deliveryPartner?.name.trim() ?? '';
    state = state.copyWith(
      orderStatus: order.orderStatus.isEmpty ? null : order.orderStatus,
      orderMongoId: state.orderMongoId.isEmpty && order.id.isNotEmpty
          ? order.id
          : null,
      orderRef: order.orderNumber.isEmpty ? null : order.orderNumber,
      restaurantName: order.restaurantName.isEmpty
          ? null
          : order.restaurantName,
      partnerName: partner.isEmpty ? null : partner,
    );
    if (state.orderMongoId.isNotEmpty) _attachRoom(state.orderMongoId);
    if (state.isClosed) _failAllPending();
  }

  void _attachRoom(String mongoId) {
    if (_disposed || _joinedRoom == mongoId) return;
    final previous = _joinedRoom;
    if (previous != null) {
      _socket.leaveTracking(previous, holder: this);
      _openChats.remove(OrderChat.threadKey(previous, _peer));
    }
    _socket.joinTracking(mongoId, holder: this);
    _joinedRoom = mongoId;
    _openChats.add(OrderChat.threadKey(mongoId, _peer));
    ref
        .read(
          orderChatUnreadProvider((
            orderMongoId: mongoId,
            peer: _peer,
          )).notifier,
        )
        .clear();
  }

  void _onSocketMessage(ChatSocketMessage raw) {
    if (_disposed) return;
    final message = OrderChatMessage.tryParse(raw.data);
    if (message == null) return;
    if (!_isThisOrder(message.orderId, message.orderRef)) return;
    final before = state.messages;
    final merged = OrderChat.merge(before, message);
    if (identical(merged, before)) return;
    _cancelResolvedTimers(merged);
    _setMessages(merged);
    if (message.isMine &&
        message.recipientRole.isEmpty &&
        !state.ownTargets.containsKey(message.id) &&
        !merged.any((m) => m.id == message.id && m.recipientRole.isNotEmpty)) {
      Timer(const Duration(milliseconds: 300), () {
        if (!_disposed) unawaited(_loadOwnTargets());
      });
    }
  }

  void _onConnection(bool connected) {
    if (_disposed) return;
    final wasConnected = state.connected;
    state = state.copyWith(connected: connected);
    // Back online: the socket has re-joined the room by itself; pull the
    // history to catch anything sent while we were away.
    if (connected && !wasConnected && !state.isLoading) {
      unawaited(_loadHistory());
    }
  }

  void _onOrderEvent(OrderSocketMessage message) {
    if (_disposed) return;
    if (message.event != OrderSocketEvent.statusUpdate &&
        message.event != OrderSocketEvent.orderReady) {
      return;
    }
    if (!_isThisOrder(message.orderId, message.orderMongoId)) return;
    final status = message.orderStatus;
    if (status != null && status.isNotEmpty) {
      state = state.copyWith(orderStatus: status);
      if (state.isClosed) _failAllPending();
    }
    // REST stays authoritative (and brings a newly assigned partner's name).
    unawaited(_loadOrder());
  }

  // sending

  /// Adds a pending bubble (addressed to this conversation's peer) immediately
  /// and queues the socket send.
  void send(String raw) {
    if (_disposed || !state.canSend) return;
    final text = OrderChat.normalize(raw);
    if (text.isEmpty) return;
    final clientId = 'local-${_localSeq++}';
    final local = OrderChatMessage(
      clientId: clientId,
      orderId: state.orderMongoId,
      orderRef: state.orderRef,
      senderRole: OrderChat.roleUser,
      senderName: _senderName ?? '',
      text: text,
      createdAt: DateTime.now(),
      recipientRole: _peer.role,
      delivery: ChatDeliveryState.pending,
    );
    state = state.copyWith(messages: [...state.messages, local]);
    _enqueue(clientId);
  }

  /// Re-sends a "Not sent" bubble.
  void retrySend(String clientId) {
    if (_disposed || !state.canSend) return;
    final index = state.messages.indexWhere((m) => m.clientId == clientId);
    if (index < 0 || !state.messages[index].isFailed) return;
    final next = [...state.messages]..removeAt(index);
    next.add(
      state.messages[index].copyWith(
        delivery: ChatDeliveryState.pending,
        createdAt: DateTime.now(),
      ),
    );
    state = state.copyWith(messages: next);
    _enqueue(clientId);
  }

  void _enqueue(String clientId) {
    _sendChain = _sendChain.then((_) => _emit(clientId)).catchError((_) {});
  }

  Future<void> _emit(String clientId) async {
    // The server drops anything closer than 1s to the previous send.
    final wait = _lastSendAt
        .add(OrderChat.minSendGap)
        .difference(DateTime.now());
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (_disposed) return;

    OrderChatMessage? pendingMessage() => state.messages
        .where((m) => m.clientId == clientId && m.isLocal && m.isPending)
        .firstOrNull;

    if (pendingMessage() == null) return;
    if (!state.canSend) {
      _markFailed(clientId);
      return;
    }

    // Still connecting (app just opened / network blip): wait for the socket
    // instead of failing the bubble straight away.
    if (!_socket.isConnected) {
      await _socket.waitForConnection(connectWait);
      if (_disposed) return;
    }
    final message = pendingMessage();
    if (message == null) return;
    if (!state.canSend) {
      _markFailed(clientId);
      return;
    }

    final emitted = _socket.sendChat(
      orderId: state.orderMongoId,
      text: message.text,
      senderName: _senderName,
      to: _peer.role,
      onRejected: (error) {
        _echoTimers.remove(clientId)?.cancel();
        _markFailed(clientId);
      },
    );
    _lastSendAt = DateTime.now();
    if (!emitted) {
      _markFailed(clientId);
      return;
    }
    _echoTimers[clientId]?.cancel();
    _echoTimers[clientId] = Timer(OrderChat.echoTimeout, () {
      _echoTimers.remove(clientId);
      _markFailed(clientId);
    });
  }

  void _markFailed(String clientId) {
    if (_disposed) return;
    final index = state.messages.indexWhere(
      (m) => m.clientId == clientId && m.isLocal && m.isPending,
    );
    if (index < 0) return;
    final next = [...state.messages];
    next[index] = next[index].copyWith(delivery: ChatDeliveryState.failed);
    state = state.copyWith(messages: next);
  }

  void _failAllPending() {
    for (final m in state.messages) {
      if (m.isLocal && m.isPending && m.clientId != null) {
        _echoTimers.remove(m.clientId)?.cancel();
        _markFailed(m.clientId!);
      }
    }
  }

  /// Stops the echo timers of local bubbles an echo has just replaced.
  void _cancelResolvedTimers(List<OrderChatMessage> messages) {
    if (_echoTimers.isEmpty) return;
    final live = messages.map((m) => m.clientId).whereType<String>().toSet();
    _echoTimers.removeWhere((clientId, timer) {
      if (live.contains(clientId)) return false;
      timer.cancel();
      return true;
    });
  }

  void _dispose() {
    _disposed = true;
    _chatSub?.cancel();
    _connectionSub?.cancel();
    _orderSub?.cancel();
    for (final t in _echoTimers.values) {
      t.cancel();
    }
    _echoTimers.clear();
    final room = _joinedRoom;
    if (room != null) {
      // Only emits `leave-tracking` if no tracking screen / home banner still
      // holds the room.
      _socket.leaveTracking(room, holder: this);
      _openChats.remove(OrderChat.threadKey(room, _peer));
    }
    _joinedRoom = null;
  }
}

/// One order conversation's unread counter key.
typedef ChatThreadKey = ({String orderMongoId, ChatPeer peer});

final orderChatUnreadProvider = NotifierProvider.autoDispose
    .family<OrderChatUnreadNotifier, int, ChatThreadKey>(
      OrderChatUnreadNotifier.new,
    );

class OrderChatUnreadNotifier extends Notifier<int> {
  final ChatThreadKey key;
  OrderChatUnreadNotifier(this.key);

  @override
  int build() {
    if (key.orderMongoId.isEmpty) return 0;
    final open = ref.read(openOrderChatsProvider);
    final threadKey = OrderChat.threadKey(key.orderMongoId, key.peer);
    final sub = ref.read(socketServiceProvider).chatMessages.listen((raw) {
      final message = OrderChatMessage.tryParse(raw.data);
      if (message == null) return;
      if (!OrderChat.countsAsUnread(message, key.orderMongoId, key.peer)) {
        return;
      }
      if (open.contains(threadKey)) return;
      state = state + 1;
    });
    ref.onDispose(sub.cancel);
    return 0;
  }

  void clear() {
    if (state != 0) state = 0;
  }
}
