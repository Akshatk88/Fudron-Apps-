library;

/// The other side of one order conversation.
enum ChatPeer {
  restaurant,
  driver;

  /// The backend `senderRole` / `to` value for this peer.
  String get role => switch (this) {
    ChatPeer.restaurant => OrderChat.roleRestaurant,
    ChatPeer.driver => OrderChat.roleDriver,
  };

  /// Null for anything that isn't a restaurant / delivery-partner role.
  static ChatPeer? fromRole(String? role) {
    switch (role?.trim().toLowerCase()) {
      case OrderChat.roleRestaurant:
        return ChatPeer.restaurant;
      case OrderChat.roleDriver:
      case 'delivery_partner':
      case 'delivery':
        return ChatPeer.driver;
      default:
        return null;
    }
  }
}

/// Local delivery state of a message.
enum ChatDeliveryState { sent, pending, failed }

/// One order-chat message, as sent by the REST history and `chat:message`.
class OrderChatMessage {
  /// Server `_id`.
  final String id;

  /// Order Mongo `_id`.
  final String orderId;

  /// Human order code, e.g. `FOD-1234`.
  final String orderRef;

  /// `user` | `restaurant` | `driver`.
  final String senderRole;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime? createdAt;

  /// Who a `user` message is addressed to: `restaurant` | `driver`, or empty
  /// when unknown.
  final String recipientRole;

  /// Client-only id of an optimistic bubble (null for server messages).
  final String? clientId;
  final ChatDeliveryState delivery;

  const OrderChatMessage({
    this.id = '',
    this.orderId = '',
    this.orderRef = '',
    this.senderRole = '',
    this.senderId = '',
    this.senderName = '',
    required this.text,
    this.createdAt,
    this.recipientRole = '',
    this.clientId,
    this.delivery = ChatDeliveryState.sent,
  });

  bool get isMine => senderRole == OrderChat.roleUser;
  bool get isRestaurant => senderRole == OrderChat.roleRestaurant;
  bool get isDriver => senderRole == OrderChat.roleDriver;
  bool get isPending => delivery == ChatDeliveryState.pending;
  bool get isFailed => delivery == ChatDeliveryState.failed;
  bool get isLocal => clientId != null && id.isEmpty;

  static String _idOf(Object? value) {
    if (value == null) return '';
    if (value is Map) {
      // Some serializers send ObjectIds as `{"$oid": "..."}`.
      return (value[r'$oid'] ?? value['_id'] ?? value['id'] ?? '').toString();
    }
    return value.toString();
  }

  factory OrderChatMessage.fromJson(Map<String, dynamic> json) {
    final created = json['createdAt']?.toString();
    return OrderChatMessage(
      id: _idOf(json['_id'] ?? json['id']),
      orderId: _idOf(json['orderId']),
      orderRef: (json['orderRef'] ?? '').toString(),
      senderRole: (json['senderRole'] ?? '').toString().toLowerCase(),
      senderId: _idOf(json['senderId']),
      senderName: (json['senderName'] ?? '').toString().trim(),
      text: (json['text'] ?? '').toString(),
      createdAt: (created == null || created.isEmpty)
          ? null
          : DateTime.tryParse(created),
      recipientRole: (json['recipientRole'] ?? json['to'] ?? '')
          .toString()
          .trim()
          .toLowerCase(),
    );
  }

  /// Null when [raw] isn't a usable message map (no id or no text).
  static OrderChatMessage? tryParse(Object? raw) {
    if (raw is! Map) return null;
    try {
      final message = OrderChatMessage.fromJson(raw.cast<String, dynamic>());
      if (message.id.isEmpty || message.text.trim().isEmpty) return null;
      return message;
    } catch (_) {
      return null;
    }
  }

  OrderChatMessage copyWith({
    ChatDeliveryState? delivery,
    DateTime? createdAt,
    String? recipientRole,
  }) {
    return OrderChatMessage(
      id: id,
      orderId: orderId,
      orderRef: orderRef,
      senderRole: senderRole,
      senderId: senderId,
      senderName: senderName,
      text: text,
      createdAt: createdAt ?? this.createdAt,
      recipientRole: recipientRole ?? this.recipientRole,
      clientId: clientId,
      delivery: delivery ?? this.delivery,
    );
  }
}

/// Pure helpers for the order chat — kept free of Flutter/Riverpod so they are
/// unit-testable.
class OrderChat {
  const OrderChat._();

  static const roleUser = 'user';
  static const roleRestaurant = 'restaurant';
  static const roleDriver = 'driver';

  /// The server truncates anything longer.
  static const int maxLength = 500;

  /// The server throttles to one message per second per socket.
  static const Duration minSendGap = Duration(milliseconds: 1100);

  /// No echo within this window → the bubble is marked "Not sent".
  static const Duration echoTimeout = Duration(seconds: 10);

  /// Order statuses in which the server accepts `chat:send` (backend
  /// `ACTIVE_ORDER_STATUSES`).
  static const Set<String> activeStatuses = {
    'placed',
    'created',
    'cod_pending',
    'confirmed',
    'preparing',
    'ready_for_pickup',
    'picked_up',
  };

  static bool isOpenFor(String? orderStatus) =>
      orderStatus != null && activeStatuses.contains(orderStatus);

  /// Finished orders whose thread stays readable (read-only history).
  static const Set<String> completedStatuses = {'delivered', 'completed'};

  static bool isCompletedStatus(String? orderStatus) =>
      orderStatus != null && completedStatuses.contains(orderStatus);

  /// Normalizes what the user typed into what the server will store.
  static String normalize(String raw) {
    final text = raw.trim();
    return text.length > maxLength ? text.substring(0, maxLength) : text;
  }

  /// Whether [message] belongs to the order identified by [ids] (Mongo id
  /// and/or human code — whichever are known).
  static bool belongsTo(OrderChatMessage message, Iterable<String> ids) {
    for (final id in ids) {
      if (id.isEmpty) continue;
      if (message.orderId == id || message.orderRef == id) return true;
    }
    return false;
  }

  // threads

  static const ChatPeer defaultOwnThread = ChatPeer.restaurant;

  /// How long a locally remembered "own message → peer" entry is kept — the
  /// server deletes chat messages after 7 days (TTL index).
  static const Duration ownTargetTtl = Duration(days: 7);

  static ChatPeer? threadOf(
    OrderChatMessage message, {
    Map<String, ChatPeer> ownTargets = const {},
  }) {
    if (message.isRestaurant) return ChatPeer.restaurant;
    if (message.isDriver) return ChatPeer.driver;
    if (!message.isMine) return null;
    final explicit = ChatPeer.fromRole(message.recipientRole);
    if (explicit != null) return explicit;
    if (message.id.isNotEmpty) {
      final remembered = ownTargets[message.id];
      if (remembered != null) return remembered;
    }
    return defaultOwnThread;
  }

  /// The messages of [peer]'s conversation, order preserved.
  static List<OrderChatMessage> thread(
    Iterable<OrderChatMessage> messages,
    ChatPeer peer, {
    Map<String, ChatPeer> ownTargets = const {},
  }) => [
    for (final m in messages)
      if (threadOf(m, ownTargets: ownTargets) == peer) m,
  ];

  /// Own server messages whose target is known on the message itself
  /// (`recipientRole`) but missing/different in [known] — what this device
  /// should remember.
  static Map<String, ChatPeer> learnTargets(
    Iterable<OrderChatMessage> messages,
    Map<String, ChatPeer> known,
  ) {
    final learnt = <String, ChatPeer>{};
    for (final m in messages) {
      if (!m.isMine || m.id.isEmpty) continue;
      final peer = ChatPeer.fromRole(m.recipientRole);
      if (peer != null && known[m.id] != peer) learnt[m.id] = peer;
    }
    return learnt;
  }

  /// Parses the persisted target map (`{id: {"p": role, "t": epochMs}}`),
  /// dropping malformed entries and anything older than [ownTargetTtl].
  static Map<String, ({ChatPeer peer, int savedAtMs})> decodeOwnTargets(
    Object? decoded,
    DateTime now,
  ) {
    final result = <String, ({ChatPeer peer, int savedAtMs})>{};
    if (decoded is! Map) return result;
    final cutoff = now.subtract(ownTargetTtl).millisecondsSinceEpoch;
    decoded.forEach((key, value) {
      if (value is! Map) return;
      final peer = ChatPeer.fromRole(value['p']?.toString());
      final at = value['t'];
      if (peer == null || at is! num) return;
      if (at.toInt() < cutoff) return;
      final id = key.toString();
      if (id.isEmpty) return;
      result[id] = (peer: peer, savedAtMs: at.toInt());
    });
    return result;
  }

  static Map<String, Object> encodeOwnTargets(
    Map<String, ({ChatPeer peer, int savedAtMs})> entries,
  ) => {
    for (final e in entries.entries)
      e.key: {'p': e.value.peer.role, 't': e.value.savedAtMs},
  };

  /// Whether an incoming [message] bumps [peer]'s unread badge for the order
  /// [orderMongoId]: only that peer's own messages count (never the user's,
  /// never the other peer's).
  static bool countsAsUnread(
    OrderChatMessage message,
    String orderMongoId,
    ChatPeer peer,
  ) =>
      orderMongoId.isNotEmpty &&
      message.orderId == orderMongoId &&
      !message.isMine &&
      ChatPeer.fromRole(message.senderRole) == peer;

  /// Key of one open conversation (order Mongo id + peer).
  static String threadKey(String orderMongoId, ChatPeer peer) =>
      '$orderMongoId|${peer.name}';

  static List<OrderChatMessage> merge(
    List<OrderChatMessage> current,
    OrderChatMessage incoming,
  ) {
    if (incoming.id.isNotEmpty && current.any((m) => m.id == incoming.id)) {
      return current;
    }
    final next = [...current];
    if (incoming.isMine) {
      final target = ChatPeer.fromRole(incoming.recipientRole);
      final index = next.indexWhere(
        (m) =>
            m.isLocal &&
            m.text.trim() == incoming.text.trim() &&
            (target == null || ChatPeer.fromRole(m.recipientRole) == target),
      );
      if (index >= 0) {
        final local = next[index];
        next[index] = target == null && local.recipientRole.isNotEmpty
            ? incoming.copyWith(recipientRole: local.recipientRole)
            : incoming;
        return _sorted(next);
      }
    }
    next.add(incoming);
    return _sorted(next);
  }

  /// Merges a full history page into [current], keeping local bubbles that the
  /// history doesn't account for.
  static List<OrderChatMessage> mergeAll(
    List<OrderChatMessage> current,
    Iterable<OrderChatMessage> incoming,
  ) {
    var result = current;
    for (final message in incoming) {
      result = merge(result, message);
    }
    return result;
  }

  static List<OrderChatMessage> _sorted(List<OrderChatMessage> list) {
    // Stable sort: local bubbles have no server time yet, so they stay after
    // whatever they were appended behind.
    final indexed = list.asMap().entries.toList();
    indexed.sort((a, b) {
      final ta = a.value.createdAt;
      final tb = b.value.createdAt;
      if (ta != null && tb != null) {
        final c = ta.compareTo(tb);
        if (c != 0) return c;
      }
      return a.key.compareTo(b.key);
    });
    return [for (final e in indexed) e.value];
  }
}
