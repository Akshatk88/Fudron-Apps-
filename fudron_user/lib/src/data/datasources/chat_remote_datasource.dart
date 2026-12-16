import '../../core/config/api_config.dart';
import '../../core/network/api_client.dart';
import '../models/chat_model.dart';

/// Order chat history — `GET /food/orders/:orderId/chat`.
class ChatRemoteDataSource {
  final ApiClient _client;

  const ChatRemoteDataSource(this._client);

  /// [orderId] may be the Mongo `_id` or the human code (`FOD-…`).
  Future<List<OrderChatMessage>> getOrderChat(String orderId) async {
    final data = await _client.get<dynamic>(ApiPaths.orderChat(orderId));
    return parseHistory(data);
  }

  /// Messages from the history body.
  static List<OrderChatMessage> parseHistory(Object? data) {
    Object? raw = data;
    if (raw is Map && raw['messages'] == null && raw['data'] != null) {
      raw = raw['data'];
    }
    if (raw is Map) raw = raw['messages'];
    if (raw is! List) return const [];
    return raw
        .map(OrderChatMessage.tryParse)
        .whereType<OrderChatMessage>()
        .toList();
  }
}
