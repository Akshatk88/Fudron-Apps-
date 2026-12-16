import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../orders/data/models/delivery_order.dart';
import '../../application/order_chat_inbox.dart';
import '../../domain/order_chat_rules.dart';
import '../screens/chat_order_loader.dart';
import '../screens/chat_screen.dart';

/// Whether a chat entry point is shown for [order]: one of this rider's active
/// (accepted) orders, in a status the server still allows chat for.
bool canChatAbout(DeliveryOrder order) =>
    AppConstants.chatEnabled &&
    order.id.isNotEmpty &&
    OrderChatRules.allowsChat(order.orderStatus);

void openOrderChat(BuildContext context, DeliveryOrder order) {
  HapticService.light();
  Navigator.of(
    context,
  ).push(MaterialPageRoute(builder: (_) => ChatScreen(order: order)));
}

/// Whether a read-only "Chat history" entry is shown for an order in
/// [orderStatus] with id [orderId]: delivered/completed orders only.
bool canViewChatHistory(String orderId, String orderStatus) =>
    AppConstants.chatEnabled &&
    orderId.trim().isNotEmpty &&
    OrderChatRules.isHistoryOnly(orderStatus);

/// Opens the read-only chat history of a finished order.
void openOrderChatHistory(
  BuildContext context, {
  DeliveryOrder? order,
  required String orderId,
}) {
  HapticService.light();
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => order != null
          ? ChatScreen(order: order, readOnly: true)
          : ChatOrderLoader(orderId: orderId, readOnly: true),
    ),
  );
}

/// [child] with a red count of unread chat messages for [orderId] on its
/// top-right corner (nothing when there are none).
class OrderChatUnreadBadge extends ConsumerWidget {
  const OrderChatUnreadBadge({
    super.key,
    required this.orderId,
    required this.child,
  });

  final String orderId;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(
      orderChatInboxProvider.select((counts) => counts[orderId] ?? 0),
    );
    if (unread <= 0) return child;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        child,
        Positioned(
          top: -4,
          right: -4,
          child: Semantics(
            label: '$unread unread messages',
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              child: Text(
                unread > 9 ? '9+' : '$unread',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  height: 1.1,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
