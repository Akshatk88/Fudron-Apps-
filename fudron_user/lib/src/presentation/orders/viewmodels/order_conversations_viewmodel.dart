import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/chat_model.dart';
import '../../../di/chat_providers.dart';

/// One order's chat history split into its two conversations.
class OrderConversations {
  /// Customer ↔ restaurant.
  final List<OrderChatMessage> restaurant;

  /// Customer ↔ delivery partner.
  final List<OrderChatMessage> driver;

  const OrderConversations({
    this.restaurant = const [],
    this.driver = const [],
  });

  static const empty = OrderConversations();

  /// Splits [messages] with [OrderChat.threadOf].
  factory OrderConversations.split(
    List<OrderChatMessage> messages, {
    Map<String, ChatPeer> ownTargets = const {},
  }) => OrderConversations(
    restaurant: OrderChat.thread(
      messages,
      ChatPeer.restaurant,
      ownTargets: ownTargets,
    ),
    driver: OrderChat.thread(messages, ChatPeer.driver, ownTargets: ownTargets),
  );

  List<OrderChatMessage> of(ChatPeer peer) =>
      peer == ChatPeer.driver ? driver : restaurant;
}

final orderConversationsProvider = FutureProvider.autoDispose
    .family<OrderConversations, String>((ref, orderId) async {
      if (orderId.isEmpty) return OrderConversations.empty;
      try {
        final messages = await ref
            .read(chatRemoteDataSourceProvider)
            .getOrderChat(orderId);
        Map<String, ChatPeer> targets = const {};
        try {
          targets = await ref.read(chatThreadLocalDataSourceProvider).readAll();
        } catch (_) {}
        return OrderConversations.split(messages, ownTargets: targets);
      } catch (_) {
        return OrderConversations.empty;
      }
    });
