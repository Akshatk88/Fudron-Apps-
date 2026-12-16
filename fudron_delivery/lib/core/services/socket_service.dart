import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../constants/app_constants.dart';
import '../network/api_endpoints.dart';
import '../network/dio_client.dart';
import '../storage/token_storage.dart';

/// Wraps the Socket.IO connection to the delivery backend and exposes broadcast
/// streams for the events documented in the realtime section of
/// DELIVERY_API_SPEC.md.
class SocketService {
  SocketService({this.readToken, this.touchAuth});

  /// The current access token from storage (the HTTP client refreshes it).
  final Future<String?> Function()? readToken;

  /// Any signed-in HTTP call: makes the HTTP client refresh an expired token.
  final Future<void> Function()? touchAuth;

  io.Socket? _socket;
  int _authRetries = 0;
  bool _recovering = false;

  final _newOrderController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _orderClaimedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _orderDeassignedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _orderReadyController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _orderStatusUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _locationUpdateController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _chatMessageController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _paymentReceivedController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _forcedOfflineController =
      StreamController<Map<String, dynamic>>.broadcast();
  final _connectionController = StreamController<bool>.broadcast();

  Stream<Map<String, dynamic>> get onNewOrderAvailable =>
      _newOrderController.stream;
  Stream<Map<String, dynamic>> get onOrderClaimed =>
      _orderClaimedController.stream;
  Stream<Map<String, dynamic>> get onOrderDeassigned =>
      _orderDeassignedController.stream;
  Stream<Map<String, dynamic>> get onOrderReady => _orderReadyController.stream;
  Stream<Map<String, dynamic>> get onOrderStatusUpdate =>
      _orderStatusUpdateController.stream;
  Stream<Map<String, dynamic>> get onLocationUpdate =>
      _locationUpdateController.stream;

  Stream<Map<String, dynamic>> get onChatMessage =>
      _chatMessageController.stream;

  /// `payment_received`: the customer paid the door QR — `{ orderId, orderCode,
  /// method, amount, paymentId, paid, collectCash, message }`.
  Stream<Map<String, dynamic>> get onPaymentReceived =>
      _paymentReceivedController.stream;

  /// `forced_offline` `{ reason }`: the server set this rider offline (e.g.
  /// `CASH_LIMIT_EXCEEDED`).
  Stream<Map<String, dynamic>> get onForcedOffline =>
      _forcedOfflineController.stream;
  Stream<bool> get onConnectionChange => _connectionController.stream;

  bool get isConnected => _socket?.connected ?? false;

  void connect({required String accessToken, required String partnerId}) {
    disconnect();

    _socket = io.io(
      AppConstants.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': accessToken})
          .enableReconnection()
          .disableAutoConnect()
          .build(),
    );

    final socket = _socket!;

    // Every (re)connect sends the CURRENT token.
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
      _connectionController.add(true);
      socket.emit('join-delivery', partnerId);
    });
    socket.onDisconnect((_) => _connectionController.add(false));
    socket.onConnectError((_) {
      _connectionController.add(false);
      unawaited(_recoverAfterRefusal(socket));
    });

    socket.on(
      'new_order_available',
      (data) => _newOrderController.add(_asMap(data)),
    );
    socket.on('new_order', (data) => _newOrderController.add(_asMap(data)));
    // Another rider took the offer: `{ orderId, orderMongoId, legId, claimedBy
    // }`.
    socket.on(
      'order_claimed',
      (data) => _orderClaimedController.add(_asMap(data)),
    );
    for (final event in const [
      'order_deassigned',
      'order_cancelled',
      'order_deleted',
      'order_reassigned_elsewhere',
    ]) {
      socket.on(event, (data) => _orderDeassignedController.add(_asMap(data)));
    }
    socket.on(
      'forced_offline',
      (data) => _forcedOfflineController.add(_asMap(data)),
    );
    socket.on('order_ready', (data) => _orderReadyController.add(_asMap(data)));
    socket.on(
      'order_status_update',
      (data) => _orderStatusUpdateController.add(_asMap(data)),
    );
    socket.on(
      'location-update',
      (data) => _locationUpdateController.add(_asMap(data)),
    );
    socket.on(
      'chat:message',
      (data) => _chatMessageController.add(_asMap(data)),
    );
    socket.on(
      'payment_received',
      (data) => _paymentReceivedController.add(_asMap(data)),
    );

    socket.connect();
  }

  void joinTracking(String orderId) => _socket?.emit('join-tracking', orderId);

  void leaveTracking(String orderId) =>
      _socket?.emit('leave-tracking', orderId);

  void sendLocationUpdate({
    required String orderId,
    required double lat,
    required double lng,
    String? userId,
    String? restaurantId,
    double? heading,
    double? speed,
    double? accuracy,
  }) {
    _socket?.emit('update-location', {
      'orderId': orderId,
      'lat': lat,
      'lng': lng,
      'userId': ?userId,
      'restaurantId': ?restaurantId,
      'heading': ?heading,
      'speed': ?speed,
      'accuracy': ?accuracy,
    });
  }

  /// Posts [text] to the chat of the order [orderMongoId].
  bool sendChatMessage({
    required String orderMongoId,
    required String text,
    String? senderName,
    void Function(String error)? onRejected,
  }) {
    final socket = _socket;
    if (socket == null || !socket.connected) return false;
    socket.emitWithAck(
      'chat:send',
      {
        'orderId': orderMongoId,
        'text': text,
        // Rider messages are for the customer only.
        'recipientRole': 'user',
        'to': 'user',
        if (senderName != null && senderName.isNotEmpty)
          'senderName': senderName,
      },
      // `{ok, message}` or `{error}` (order_not_active, not_participant,
      // rate_limited, ...).
      ack: (dynamic reply, [dynamic _]) {
        final error = reply is Map ? reply['error'] : null;
        if (error != null) {
          onRejected?.call(error.toString());
          return;
        }
        // The saved message confirms the send even if the room echo is lost.
        if (reply is Map &&
            reply['message'] is Map &&
            !_chatMessageController.isClosed) {
          _chatMessageController.add(_asMap(reply['message']));
        }
      },
    );
    return true;
  }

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
    _socket?.dispose();
    _socket = null;
  }

  void dispose() {
    disconnect();
    _newOrderController.close();
    _orderClaimedController.close();
    _orderDeassignedController.close();
    _orderReadyController.close();
    _orderStatusUpdateController.close();
    _locationUpdateController.close();
    _chatMessageController.close();
    _paymentReceivedController.close();
    _forcedOfflineController.close();
    _connectionController.close();
  }

  Map<String, dynamic> _asMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return <String, dynamic>{};
  }
}

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService(
    readToken: () => ref.read(tokenStorageProvider).getAccessToken(),
    touchAuth: () async {
      await ref
          .read(dioProvider)
          .get(
            ApiEndpoints.notificationsInbox,
            queryParameters: {'page': 1, 'limit': 1},
          );
    },
  );
  ref.onDispose(service.dispose);
  return service;
});
