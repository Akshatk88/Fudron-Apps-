/// Delivery state of a message in this app's copy of the thread.
enum ChatMessageStatus {
  /// Stored by the server (from history, or its `chat:message` echo).
  sent,

  /// Emitted with `chat:send`, waiting for the server's echo.
  pending,

  /// No echo arrived in time; the rider can tap to retry.
  failed,
}

/// One message of an order's chat thread.
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.orderId,
    this.orderRef,
    required this.senderRole,
    required this.senderId,
    this.senderName = '',
    required this.text,
    required this.createdAt,
    this.status = ChatMessageStatus.sent,
    this.recipientRole,
  });

  static const String roleUser = 'user';
  static const String roleRestaurant = 'restaurant';
  static const String roleDriver = 'driver';

  /// Prefix of the id given to a message this app sent and the server has not
  /// echoed yet.
  static const String localIdPrefix = 'local-';

  final String id;

  /// Who the message is for (`user` / `restaurant` / `driver`), when the server
  /// sends it (`recipientRole` or `to`).
  final String? recipientRole;

  bool get belongsToRiderChat {
    if (senderRole == roleRestaurant) return false;
    final to = recipientRole;
    if (senderRole == roleUser && to != null && to.isNotEmpty) {
      return to == roleDriver;
    }
    return true;
  }

  /// The order's Mongo `_id`.
  final String orderId;

  /// The order's display code (e.g. `FOD-123`).
  final String? orderRef;
  final String senderRole;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final ChatMessageStatus status;

  bool get isFromDriver => senderRole == roleDriver;
  bool get isLocal => id.startsWith(localIdPrefix);
  bool get isPending => status == ChatMessageStatus.pending;
  bool get isFailed => status == ChatMessageStatus.failed;

  /// Whether the rider with [partnerId] wrote this.
  bool isMine(String? partnerId) {
    if (!isFromDriver) return false;
    if (isLocal || partnerId == null || partnerId.isEmpty) return true;
    return senderId.isEmpty || senderId == partnerId;
  }

  /// Who the sender is, for others' messages: "Customer · Asha", "Restaurant ·
  /// Spice Hub", "Rider".
  String get senderLabel {
    final role = switch (senderRole) {
      roleUser => 'Customer',
      roleRestaurant => 'Restaurant',
      roleDriver => 'Rider',
      _ => 'Fudron',
    };
    final name = senderName.trim();
    return name.isEmpty ? role : '$role · $name';
  }

  /// A message this app just emitted, shown until the server echoes it.
  factory ChatMessage.pending({
    required String orderId,
    required String text,
    required String senderId,
    String senderName = '',
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    return ChatMessage(
      id: '$localIdPrefix${at.microsecondsSinceEpoch}',
      orderId: orderId,
      senderRole: roleDriver,
      senderId: senderId,
      senderName: senderName,
      text: text,
      createdAt: at,
      status: ChatMessageStatus.pending,
    );
  }

  ChatMessage copyWith({ChatMessageStatus? status, DateTime? createdAt}) {
    return ChatMessage(
      id: id,
      orderId: orderId,
      orderRef: orderRef,
      senderRole: senderRole,
      senderId: senderId,
      senderName: senderName,
      text: text,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      recipientRole: recipientRole,
    );
  }

  /// Parses a server message; null when [json] is not one (no id or text).
  static ChatMessage? tryParse(Object? json) {
    if (json is! Map) return null;
    final id = _idOf(json['_id'] ?? json['id']);
    final text = json['text'];
    if (id.isEmpty || text is! String || text.isEmpty) return null;
    final created = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    final orderRef = json['orderRef']?.toString();
    return ChatMessage(
      id: id,
      orderId: _idOf(json['orderId']),
      orderRef: (orderRef == null || orderRef.isEmpty) ? null : orderRef,
      senderRole: (json['senderRole'] ?? '').toString().toLowerCase(),
      senderId: _idOf(json['senderId']),
      senderName: (json['senderName'] ?? '').toString(),
      text: text,
      createdAt: (created ?? DateTime.now()).toLocal(),
      recipientRole: _roleOf(json['recipientRole'] ?? json['to']),
    );
  }

  static String? _roleOf(Object? value) {
    final role = value?.toString().trim().toLowerCase() ?? '';
    if (role.isEmpty) return null;
    return role == 'delivery_partner' || role == 'rider' ? roleDriver : role;
  }

  /// Ids may arrive as strings or, unserialised, as `{ _id }` / `{ $oid }`.
  static String _idOf(Object? value) {
    if (value == null) return '';
    if (value is Map) {
      return (value[r'$oid'] ?? value['_id'] ?? value['id'] ?? '').toString();
    }
    return value.toString();
  }
}
