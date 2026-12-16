import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/orders/domain/order_chat_message.dart';

/// The earlier messages of an order's chat.
class OrderChatHistory {
  const OrderChatHistory(this.messages, {this.unavailable = false});

  const OrderChatHistory.unavailable()
    : messages = const [],
      unavailable = true;

  final List<OrderChatMessage> messages;

  /// The server refused or does not have the history route (see
  /// [OrderChatRepository.history]).
  final bool unavailable;
}

class OrderChatRepository {
  OrderChatRepository(this._dio);

  final Dio _dio;

  /// `GET /food/orders/:orderId/chat` → `{ messages }`, oldest first, up to 50.
  Future<OrderChatHistory> history(String orderId) async {
    try {
      final response = await _dio.get(
        '/food/orders/${Uri.encodeComponent(orderId)}/chat',
      );
      return OrderChatHistory(parseChatHistory(response.data));
    } on DioException catch (e) {
      final status = e.response?.statusCode ?? _statusOf(e.error);
      if (status == 403 || status == 404) {
        return const OrderChatHistory.unavailable();
      }
      rethrow;
    }
  }

  static int? _statusOf(Object? error) =>
      error is ApiException ? error.statusCode : null;
}

final orderChatRepositoryProvider = Provider<OrderChatRepository>((ref) {
  return OrderChatRepository(ref.watch(dioProvider));
});
