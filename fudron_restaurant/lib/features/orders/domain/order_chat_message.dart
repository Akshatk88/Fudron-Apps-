/// Order chat (restaurant ↔ customer ↔ delivery partner) — one shared thread
/// per order, carried over the order's Socket.IO tracking room.
library;

/// Order statuses during which the server accepts new messages
/// (`ACTIVE_ORDER_STATUSES` on the server).
const Set<String> orderChatOpenStatuses = {
  'placed',
  'created',
  'cod_pending',
  'confirmed',
  'preparing',
  'ready_for_pickup',
  'picked_up',
};

/// Longest message the server keeps (it cuts anything longer).
const int orderChatMaxLength = 500;

/// The server ignores a second `chat:send` from the same socket within one
/// second — across every order, since the restaurant shares one socket.
const Duration orderChatMinSendGap = Duration(milliseconds: 1100);

/// How long a sent message waits for its echo before it is shown as not sent.
const Duration orderChatEchoTimeout = Duration(seconds: 6);

/// True while new messages can be sent for an order in [orderStatus].
bool isOrderChatOpen(String? orderStatus) =>
    orderChatOpenStatuses.contains((orderStatus ?? '').trim().toLowerCase());

/// Finished order statuses whose chat is still shown, read-only: the server
/// keeps serving the history after delivery and only stops accepting sends.
const Set<String> orderChatHistoryStatuses = {'delivered', 'completed'};

bool isOrderChatHistoryOnly(String? orderStatus) =>
    orderChatHistoryStatuses.contains((orderStatus ?? '').trim().toLowerCase());

/// The text as the server will store it: trimmed and cut to
/// [orderChatMaxLength].
String normalizeChatText(String text) {
  final trimmed = text.trim();
  return trimmed.length > orderChatMaxLength
      ? trimmed.substring(0, orderChatMaxLength).trim()
      : trimmed;
}

/// Who wrote a message, as the server labels it.
enum ChatSenderRole { user, restaurant, driver, unknown }

ChatSenderRole _roleFrom(dynamic raw) {
  switch ((raw ?? '').toString().trim().toLowerCase()) {
    case 'user':
    case 'customer':
      return ChatSenderRole.user;
    case 'restaurant':
      return ChatSenderRole.restaurant;
    case 'driver':
    case 'delivery_partner':
    case 'delivery':
      return ChatSenderRole.driver;
    default:
      return ChatSenderRole.unknown;
  }
}

class OrderChatMessage {
  const OrderChatMessage({
    required this.id,
    required this.orderId,
    required this.orderRef,
    required this.senderRole,
    required this.senderId,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.recipientRole = ChatSenderRole.unknown,
  });

  /// Parses one message from the history response or a `chat:message` event.
  static OrderChatMessage? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    String str(dynamic v) {
      if (v is Map) return (v[r'$oid'] ?? v['_id'] ?? '').toString();
      return (v ?? '').toString();
    }

    final id = str(raw['_id'] ?? raw['id']).trim();
    final text = (raw['text'] ?? '').toString();
    if (id.isEmpty || text.trim().isEmpty) return null;
    return OrderChatMessage(
      id: id,
      orderId: str(raw['orderId']).trim(),
      orderRef: str(raw['orderRef']).trim(),
      senderRole: _roleFrom(raw['senderRole']),
      senderId: str(raw['senderId']).trim(),
      senderName: (raw['senderName'] ?? '').toString().trim(),
      text: text,
      createdAt:
          DateTime.tryParse(str(raw['createdAt']))?.toLocal() ?? DateTime.now(),
      recipientRole: _roleFrom(raw['recipientRole'] ?? raw['to']),
    );
  }

  final String id;

  /// The order's Mongo `_id`.
  final String orderId;

  /// The human order code (e.g. `FOD-1A2B3C`), when the server sent it.
  final String orderRef;
  final ChatSenderRole senderRole;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;

  /// Who the message is for, when the server sends it (`recipientRole` / `to`);
  /// [ChatSenderRole.unknown] on servers without recipients.
  final ChatSenderRole recipientRole;

  bool get belongsToRestaurantChat {
    if (senderRole == ChatSenderRole.driver) return false;
    if (senderRole == ChatSenderRole.user &&
        recipientRole != ChatSenderRole.unknown) {
      return recipientRole == ChatSenderRole.restaurant;
    }
    return true;
  }

  /// Sent by this restaurant (from this or another of its devices).
  bool get isMine => senderRole == ChatSenderRole.restaurant;

  /// Who sent it, for the label above someone else's bubble: "Customer · Asha",
  /// "Delivery partner · Ravi".
  String get senderLabel {
    final role = switch (senderRole) {
      ChatSenderRole.user => 'Customer',
      ChatSenderRole.driver => 'Delivery partner',
      ChatSenderRole.restaurant => 'You',
      ChatSenderRole.unknown => 'Participant',
    };
    return senderName.isEmpty || senderRole == ChatSenderRole.restaurant
        ? role
        : '$role · $senderName';
  }

  /// True when this message belongs to the order with Mongo id [orderId] or
  /// code [orderCode].
  bool belongsTo(String orderId, {String? orderCode}) {
    if (orderId.isNotEmpty && this.orderId == orderId) return true;
    final code = (orderCode ?? '').trim();
    return code.isNotEmpty && orderRef == code;
  }
}

/// The messages in a history response (`{messages: [...]}`, or the list
/// itself); entries that cannot be shown are skipped.
List<OrderChatMessage> parseChatHistory(dynamic data) {
  final raw = data is Map ? data['messages'] : data;
  if (raw is! List) return const [];
  return mergeChatMessages(
    const [],
    raw
        .map(OrderChatMessage.tryParse)
        .where((m) => m != null && m.belongsToRestaurantChat),
  );
}

List<OrderChatMessage> mergeChatMessages(
  List<OrderChatMessage> existing,
  Iterable<OrderChatMessage?> incoming,
) {
  final byId = <String, OrderChatMessage>{for (final m in existing) m.id: m};
  var changed = false;
  for (final m in incoming) {
    if (m == null || byId.containsKey(m.id)) continue;
    byId[m.id] = m;
    changed = true;
  }
  if (!changed && existing.isNotEmpty) return existing;
  final list = byId.values.toList();
  // Stable by time: List.sort is not stable, so ties keep arrival order via the
  // index.
  final order = {for (var i = 0; i < list.length; i++) list[i].id: i};
  list.sort((a, b) {
    final byTime = a.createdAt.compareTo(b.createdAt);
    return byTime != 0 ? byTime : order[a.id]!.compareTo(order[b.id]!);
  });
  return list;
}

/// A message this device sent that the server has not echoed yet.
class PendingChatMessage {
  PendingChatMessage({
    required this.localId,
    required this.text,
    required this.sentAt,
    this.failed = false,
  });

  final String localId;
  final String text;
  DateTime sentAt;

  /// No echo within [orderChatEchoTimeout] (or the socket was down): shown as
  /// "Not sent · Tap to retry".
  bool failed;
}

/// Index in [pending] of the message that [echo] confirms, or -1.
int matchPendingEcho(List<PendingChatMessage> pending, OrderChatMessage echo) {
  if (!echo.isMine) return -1;
  final text = normalizeChatText(echo.text);
  var failedMatch = -1;
  for (var i = 0; i < pending.length; i++) {
    if (normalizeChatText(pending[i].text) != text) continue;
    if (!pending[i].failed) return i;
    if (failedMatch < 0) failedMatch = i;
  }
  return failedMatch;
}

/// Whether a live [message] should count as unread / raise a notice: written by
/// someone else, while that order's chat is not on screen.
bool isUnreadChatMessage(OrderChatMessage message, {required bool chatOpen}) =>
    !message.isMine && !chatOpen;
