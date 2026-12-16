import '../data/models/chat_message.dart';

/// The backend's order-chat rules (`config/socket.js` `chat:send` and
/// `orderChat.model.js`), mirrored so the app does not offer what the server
/// silently drops.
abstract final class OrderChatRules {
  /// `ACTIVE_ORDER_STATUSES`: chat is open only while the order is in one of
  /// these `orderStatus` values; sends for any other order are dropped.
  static const Set<String> activeStatuses = {
    'placed',
    'created',
    'cod_pending',
    'confirmed',
    'preparing',
    'ready_for_pickup',
    'picked_up',
  };

  /// Longer messages are cut by the server.
  static const int maxLength = 500;

  /// The server keeps at most one message per second per socket.
  static const Duration minSendInterval = Duration(seconds: 1);

  /// How long a sent message waits for the server's echo before it is shown as
  /// not sent.
  static const Duration echoTimeout = Duration(seconds: 6);

  /// Finished orders whose chat is shown as read-only history: the messages
  /// still load over REST (`GET /food/orders/:id/chat`), nothing can be sent.
  static const Set<String> historyStatuses = {'delivered', 'completed'};

  static bool isOpen(String orderStatus) =>
      activeStatuses.contains(orderStatus.trim().toLowerCase());

  /// Whether an order in [orderStatus] offers its chat as read-only history.
  static bool isHistoryOnly(String orderStatus) =>
      historyStatuses.contains(orderStatus.trim().toLowerCase());

  /// Whether the app offers chat for an order whose status reads [orderStatus].
  static bool allowsChat(String orderStatus) =>
      orderStatus.trim().isEmpty || isOpen(orderStatus);

  /// The text as the server will store it: trimmed and capped at [maxLength].
  static String normalize(String raw) {
    final text = raw.trim();
    return text.length > maxLength ? text.substring(0, maxLength) : text;
  }
}

/// Pure helpers that keep a chat thread free of duplicates.
abstract final class ChatThread {
  /// Adds [incoming] to [messages].
  static List<ChatMessage> merge(
    List<ChatMessage> messages,
    ChatMessage incoming,
  ) {
    if (messages.any((m) => m.id == incoming.id)) return messages;
    final next = List<ChatMessage>.of(messages);
    if (incoming.isFromDriver && !incoming.isLocal) {
      var index = next.indexWhere(
        (m) => m.isLocal && m.isPending && m.text == incoming.text,
      );
      if (index < 0) {
        index = next.indexWhere(
          (m) => m.isLocal && m.isFailed && m.text == incoming.text,
        );
      }
      if (index >= 0) {
        next[index] = incoming;
        return next;
      }
    }
    next.add(incoming);
    return next;
  }

  /// [history] (oldest first) followed by whatever in [current] it lacks — live
  /// messages that arrived while history loaded, and local sends.
  static List<ChatMessage> withHistory(
    List<ChatMessage> history,
    List<ChatMessage> current,
  ) {
    var result = <ChatMessage>[];
    for (final m in history) {
      result = merge(result, m);
    }
    for (final m in current) {
      if (!m.isLocal) {
        result = merge(result, m);
      }
    }
    for (final m in current.where((m) => m.isLocal)) {
      final since = m.createdAt.subtract(const Duration(seconds: 30));
      final stored = history.any(
        (h) => h.isFromDriver && h.text == m.text && h.createdAt.isAfter(since),
      );
      if (!stored) result.add(m);
    }
    return result;
  }

  /// Marks the local message [localId] as not sent (its echo timed out).
  static List<ChatMessage> markFailed(
    List<ChatMessage> messages,
    String localId,
  ) {
    final index = messages.indexWhere((m) => m.id == localId && m.isPending);
    if (index < 0) return messages;
    final next = List<ChatMessage>.of(messages);
    next[index] = next[index].copyWith(status: ChatMessageStatus.failed);
    return next;
  }
}
