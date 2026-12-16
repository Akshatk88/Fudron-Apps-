import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../core/config/api_config.dart';

/// Events the user app cares about.
enum OrderSocketEvent { statusUpdate, orderReady, riderMoved, dropOtp }

class OrderSocketMessage {
  final OrderSocketEvent event;
  final Map<String, dynamic> data;

  const OrderSocketMessage(this.event, this.data);

  static double? _num(dynamic v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  double? get lat => _num(data['lat'] ?? data['latitude'] ?? data['boy_lat']);
  double? get lng => _num(data['lng'] ?? data['longitude'] ?? data['boy_lng']);
  double get heading => _num(data['heading']) ?? 0.0;
  String? get otp => data['otp']?.toString();
  String? get orderId => (data['orderId'] ?? data['orderMongoId'])?.toString();
  String? get orderMongoId => data['orderMongoId']?.toString();
  String? get orderStatus =>
      (data['orderStatus'] ?? data['status'])?.toString();
}

/// One raw `chat:message` payload (parsed by `OrderChatMessage.tryParse`).
class ChatSocketMessage {
  final Map<String, dynamic> data;
  const ChatSocketMessage(this.data);
}

/// The app's single Socket.IO connection — shared by order tracking and chat.
class SocketService {
  SocketService({this.readToken, this.touchAuth});

  /// The current access token from storage (the HTTP client refreshes it).
  final Future<String?> Function()? readToken;

  /// Any signed-in HTTP call: makes the HTTP client refresh an expired token.
  final Future<void> Function()? touchAuth;

  int _authRetries = 0;
  bool _recovering = false;

  io.Socket? _socket;
  final _orderController = StreamController<OrderSocketMessage>.broadcast();
  final _chatMessageController =
      StreamController<ChatSocketMessage>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  /// room id → holders.
  final Map<String, Set<Object>> _roomHolders = {};

  /// Default holder for callers that don't pass one.
  static final Object _anonymousHolder = Object();

  Stream<OrderSocketMessage> get orderEvents => _orderController.stream;
  Stream<ChatSocketMessage> get chatMessages => _chatMessageController.stream;

  /// `true` on every (re)connect, `false` on every disconnect.
  Stream<bool> get connectionChanges => _connectionController.stream;
  bool get isConnected => _socket?.connected ?? false;

  /// Connects once for the app.
  void connect(String accessToken) {
    if (_socket != null) return;

    try {
      final socket = io.io(
        ApiConfig.host,
        io.OptionBuilder()
            // Use websocket directly (matches Backend/Frontend PM2 cluster
            // setup; polling fails with timeout without sticky sessions).
            .setTransports(['websocket'])
            .setAuth({'token': accessToken})
            .disableAutoConnect()
            .enableReconnection()
            .setReconnectionAttempts(1 << 30)
            .setReconnectionDelay(2000)
            .setReconnectionDelayMax(10000)
            .build(),
      );

      final reader = readToken;
      if (reader != null) {
        socket.auth = (void Function(Map<dynamic, dynamic>) send) async {
          String? latest;
          try {
            latest = await reader();
          } catch (_) {}
          send({
            'token': (latest == null || latest.isEmpty) ? accessToken : latest,
          });
        };
      }

      socket.onConnect((_) {
        _authRetries = 0;
        _log('connected');
        _rejoinAll(socket);
        _emitConnection(true);
      });
      socket.onReconnect((_) {
        _log('reconnected');
        _rejoinAll(socket);
        _emitConnection(true);
      });
      socket.onDisconnect((_) {
        _log('disconnected');
        _emitConnection(false);
      });

      socket.on(
        'order_status_update',
        (d) => _emitOrder(OrderSocketEvent.statusUpdate, d),
      );
      socket.on(
        'order_ready',
        (d) => _emitOrder(OrderSocketEvent.orderReady, d),
      );
      socket.on(
        'location-update',
        (d) => _emitOrder(OrderSocketEvent.riderMoved, d),
      );
      socket.on(
        'delivery_drop_otp',
        (d) => _emitOrder(OrderSocketEvent.dropOtp, d),
      );
      socket.on('chat:message', _emitChat);

      socket.onConnectError((e) {
        _log('connect error: $e');
        unawaited(_recoverAfterRefusal(socket));
      });
      socket.onError((e) => _log('error: $e'));

      socket.connect();
      _socket = socket;
    } catch (e) {
      // Polling covers us; never surface a socket failure to the UI.
      _log('socket unavailable: $e');
    }
  }

  void _rejoinAll(io.Socket socket) {
    for (final id in _roomHolders.keys) {
      socket.emit('join-tracking', id);
    }
  }

  /// Joins `tracking:<orderId>` on behalf of [holder] — the server verifies the
  /// role and silently refuses otherwise.
  void joinTracking(String orderId, {Object? holder}) {
    if (orderId.isEmpty) return;
    final holders = _roomHolders.putIfAbsent(orderId, () => <Object>{});
    final firstHolder = holders.isEmpty;
    holders.add(holder ?? _anonymousHolder);
    if (firstHolder) _socket?.emit('join-tracking', orderId);
  }

  /// Releases [holder]'s claim on the room; the socket only leaves when no
  /// holder remains.
  void leaveTracking(String orderId, {Object? holder}) {
    final holders = _roomHolders[orderId];
    if (holders == null) return;
    holders.remove(holder ?? _anonymousHolder);
    if (holders.isNotEmpty) return;
    _roomHolders.remove(orderId);
    _socket?.emit('leave-tracking', orderId);
  }

  /// Whether some holder currently keeps [orderId]'s room joined.
  bool isInRoom(String orderId) => _roomHolders[orderId]?.isNotEmpty ?? false;

  /// Completes with true as soon as the socket is connected, or false after
  /// [timeout].
  Future<bool> waitForConnection(Duration timeout) async {
    if (isConnected) return true;
    try {
      return await connectionChanges
          .firstWhere((connected) => connected)
          .timeout(timeout);
    } catch (_) {
      return isConnected;
    }
  }

  /// Emits `chat:send`.
  bool sendChat({
    required String orderId,
    required String text,
    String? senderName,
    String? to,
    void Function(String error)? onRejected,
  }) {
    final socket = _socket;
    if (socket == null || !socket.connected) return false;
    socket.emitWithAck(
      'chat:send',
      {
        'orderId': orderId,
        'text': text,
        if (senderName != null && senderName.isNotEmpty)
          'senderName': senderName,
        // The backend reads `recipientRole` (10f70d5); `to` for older ones.
        if (to != null && to.isNotEmpty) 'recipientRole': to,
        if (to != null && to.isNotEmpty) 'to': to,
      },
      ack: (dynamic reply, [dynamic _]) {
        final error = reply is Map ? reply['error'] : null;
        if (error != null) {
          onRejected?.call(error.toString());
          return;
        }
        if (reply is Map && reply['message'] is Map) {
          _emitChat(reply['message']);
        }
      },
    );
    return true;
  }

  void _emitOrder(OrderSocketEvent event, dynamic payload) {
    if (_orderController.isClosed) return;
    final map = payload is Map
        ? payload.cast<String, dynamic>()
        : <String, dynamic>{};
    _orderController.add(OrderSocketMessage(event, map));
  }

  void _emitChat(dynamic payload) {
    if (_chatMessageController.isClosed || payload is! Map) return;
    _chatMessageController.add(
      ChatSocketMessage(payload.cast<String, dynamic>()),
    );
  }

  void _emitConnection(bool connected) {
    if (_connectionController.isClosed) return;
    _connectionController.add(connected);
  }

  /// Disconnects entirely — called on logout.
  Future<void> _recoverAfterRefusal(io.Socket socket) async {
    if (socket.active || _recovering || !identical(_socket, socket)) return;
    _recovering = true;
    try {
      try {
        await touchAuth?.call();
      } catch (_) {}
      _authRetries++;
      await Future<void>.delayed(
        Duration(seconds: (_authRetries * 3).clamp(2, 30)),
      );
      if (!identical(_socket, socket) || socket.connected) return;
      socket.connect();
    } finally {
      _recovering = false;
    }
  }

  void disconnect() {
    final socket = _socket;
    _socket = null;
    _roomHolders.clear();
    if (socket == null) return;
    try {
      socket.dispose();
    } catch (_) {
      // Already gone.
    }
    _emitConnection(false);
  }

  void dispose() {
    disconnect();
    _orderController.close();
    _chatMessageController.close();
    _connectionController.close();
  }

  void _log(String msg) {
    if (kDebugMode) debugPrint('[Socket] $msg');
  }
}
