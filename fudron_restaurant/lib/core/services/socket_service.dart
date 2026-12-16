import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:food_user_application/config/constants/app_constants.dart';
import 'package:food_user_application/core/providers/core_providers.dart';
import 'package:food_user_application/core/network/dio_client.dart';

/// Thin wrapper around the Socket.IO connection used for live restaurant events
/// (`new_order`, `order_status_update`, ...).
class SocketService {
  SocketService(this._ref);

  final Ref _ref;
  io.Socket? _socket;

  /// The connect in progress.
  Future<void>? _connecting;
  bool _disposed = false;

  /// Whether the socket is connected right now.
  bool get isConnected => _socket?.connected ?? false;

  Future<void> connect() {
    if (_socket != null || _disposed) return Future.value();
    return _connecting ??= _connect().whenComplete(() => _connecting = null);
  }

  Future<void> _connect() async {
    final token = await _ref.read(tokenStorageProvider).accessToken;
    if (token == null || token.isEmpty) return;
    if (_socket != null || _disposed) return;

    _socket = io.io(
      AppConstants.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableAutoConnect()
          .enableReconnection()
          .build(),
    );

    _socket?.connect();

    Future<void> joinRoom() async {
      final restaurantId = await _ref.read(tokenStorageProvider).restaurantId;
      if (restaurantId != null && restaurantId.isNotEmpty) {
        _socket?.emit('join-restaurant', restaurantId);
      }
    }

    _socket?.onConnect((_) {
      joinRoom();
    });

    _socket?.onReconnect((_) {
      joinRoom();
    });

    // Every (re)connect sends the CURRENT token from storage.
    _socket?.auth = (void Function(Map<dynamic, dynamic>) send) async {
      final latest = await _ref.read(tokenStorageProvider).accessToken;
      send({'token': (latest == null || latest.isEmpty) ? token : latest});
    };

    _socket?.onConnect((_) {
      _authRetries = 0;
      joinRoom();
    });

    _socket?.onReconnect((_) {
      joinRoom();
    });

    _socket?.onConnectError((error) {
      if (kDebugMode) debugPrint('Socket connect error: $error');
      unawaited(_recoverAfterRefusal());
    });

    _socket?.onDisconnect((_) {
      if (kDebugMode) {
        debugPrint('Socket disconnected. Attempting to reconnect...');
      }
      _socket?.connect();
    });
  }

  int _authRetries = 0;
  bool _recovering = false;

  Future<void> _recoverAfterRefusal() async {
    final socket = _socket;
    // Still active = a network error; socket.io reconnects on its own.
    if (socket == null || socket.active || _recovering || _disposed) return;
    _recovering = true;
    try {
      // Any signed-in call makes the HTTP client refresh an expired token.
      try {
        await _ref
            .read(dioProvider)
            .get(
              '/food/notifications/inbox',
              queryParameters: {'page': 1, 'limit': 1},
            );
      } catch (_) {}
      _authRetries++;
      final wait = Duration(seconds: (_authRetries * 3).clamp(2, 30));
      await Future<void>.delayed(wait);
      if (_disposed || !identical(_socket, socket) || socket.connected) return;
      socket.connect();
    } finally {
      _recovering = false;
    }
  }

  void on(String event, void Function(dynamic data) handler) {
    _socket?.on(event, handler);
  }

  /// Removes [handler] from [event], or every handler of [event] when none is
  /// given.
  void off(String event, [void Function(dynamic data)? handler]) {
    _socket?.off(event, handler);
  }

  /// Sends [event] to the server.
  void emit(String event, [dynamic data]) {
    _socket?.emit(event, data);
  }

  /// Sends [event] and calls [ack] with the server's reply.
  void emitWithAck(String event, dynamic data, void Function(dynamic) ack) {
    _socket?.emitWithAck(
      event,
      data,
      ack: (dynamic reply, [dynamic _]) => ack(reply),
    );
  }

  void disconnect() {
    _disposed = true;
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}

final socketServiceProvider = Provider<SocketService>((ref) {
  final service = SocketService(ref);
  ref.onDispose(service.disconnect);
  return service;
});
