import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/error/result.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import 'models/chat_message.dart';

/// Earlier messages of an order's chat.
class ChatHistory {
  const ChatHistory(this.messages) : available = true;

  /// The server answered without a history for this rider (see
  /// [ChatRepository.getHistory]); live messages still work over the socket.
  const ChatHistory.unavailable() : messages = const [], available = false;

  /// Oldest first.
  final List<ChatMessage> messages;
  final bool available;
}

/// Order chat over REST.
class ChatRepository {
  ChatRepository(this._dio);

  final Dio _dio;

  /// `GET /food/orders/:orderId/chat` — up to the last 50 messages, oldest
  /// first, in `data.messages` (`{success, message: 'Chat loaded', data:
  /// {messages}}`).
  Future<Result<ChatHistory, AppError>> getHistory(String orderId) async {
    try {
      final res = await _dio.get(ApiEndpoints.orderChat(orderId));
      return Result.success(ChatHistory(parseHistory(res.data)));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 403 || status == 404) {
        return const Result.success(ChatHistory.unavailable());
      }
      return Result.failure(_mapError(e));
    }
  }

  /// Messages from a history response body; tolerates `data` being the list
  /// itself or the envelope missing.
  static List<ChatMessage> parseHistory(Object? body) {
    Object? data = body is Map ? (body['data'] ?? body) : body;
    if (data is Map) data = data['messages'];
    if (data is! List) return const [];
    return data.map(ChatMessage.tryParse).whereType<ChatMessage>().toList();
  }

  AppError _mapError(DioException e) {
    final responseData = e.response?.data;
    final message = responseData is Map
        ? (responseData['message']?.toString() ??
              responseData['error']?.toString() ??
              e.message ??
              'Something went wrong')
        : (e.message ?? 'Something went wrong');
    return NetworkError(message);
  }
}

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return ChatRepository(ref.read(dioProvider));
});
