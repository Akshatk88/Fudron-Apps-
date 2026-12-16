import 'package:food_user_application/core/utils/mongo_id.dart';
import 'package:food_user_application/core/utils/order_reference_text.dart';

class NotificationModel {
  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.link,
    required this.category,
    required this.source,
    required this.isRead,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ?? '').toString(),
      link: (json['link'] ?? '').toString(),
      category: (json['category'] ?? 'broadcast').toString(),
      source: (json['source'] ?? 'ADMIN_BROADCAST').toString(),
      isRead: json['isRead'] == true,
      // The live inbox sends no createdAt, so every card showed the time the
      // list was loaded.
      createdAt:
          DateTime.tryParse(
            (json['createdAt'] ?? json['sentAt'] ?? '').toString(),
          )?.toLocal() ??
          timeFromMongoId((json['_id'] ?? json['id'] ?? '').toString()) ??
          DateTime.now(),
    );
  }

  final String id;
  final String title;
  final String message;
  final String link;
  final String category;
  final String source;
  final bool isRead;
  final DateTime createdAt;

  NotificationModel copyWith({bool? isRead, String? title, String? message}) {
    return NotificationModel(
      id: id,
      title: title ?? this.title,
      message: message ?? this.message,
      link: link,
      category: category,
      source: source,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  /// Mongo ids mentioned in the title or message (e.g. the new-order text
  /// "Order #<_id> is waiting for review.").
  Set<String> get mentionedIds => {
    ...mongoIdsIn(title),
    ...mongoIdsIn(message),
  };

  /// The same notification with order ids shown as order codes, or as "your
  /// order" when [codeFor] doesn't know them.
  NotificationModel withReadableOrderRefs(String? Function(String) codeFor) {
    return copyWith(
      title: humanizeOrderReferences(title, codeFor: codeFor),
      message: humanizeOrderReferences(message, codeFor: codeFor),
    );
  }

  /// Pill label shown on each card — mirrors the backend's [source] enum.
  String get tag {
    switch (source) {
      case 'FSSAI_EXPIRY':
        return 'Alert';
      case 'SUPPORT_RESPONSE':
        return 'Support';
      // Order pushes arrive with source "ORDER" and were all labelled
      // "Broadcast".
      case 'ORDER':
        return 'Order';
      case 'ADMIN_BROADCAST':
      case '':
        return 'Broadcast';
      default:
        // Any other server source (PAYMENT, PAYOUT, ...) by its own name.
        final words = source.toLowerCase().replaceAll('_', ' ');
        return words[0].toUpperCase() + words.substring(1);
    }
  }
}
