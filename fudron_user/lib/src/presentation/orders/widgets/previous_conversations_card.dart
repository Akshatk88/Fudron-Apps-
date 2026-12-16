import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/chat_model.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../../chat/viewmodels/chat_viewmodel.dart';
import '../../navigation/route_names.dart';
import '../viewmodels/order_conversations_viewmodel.dart';

/// "Order chat" section on the order details / delivered screens — one entry
/// per conversation: the restaurant and the delivery partner.
class PreviousConversationsCard extends ConsumerWidget {
  const PreviousConversationsCard({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (order.id.isEmpty) return const SizedBox.shrink();
    final history = ref.watch(orderConversationsProvider(order.id));
    final conversations = history.asData?.value ?? OrderConversations.empty;
    final active = OrderChat.isOpenFor(order.orderStatus);

    final showRestaurant = active || conversations.restaurant.isNotEmpty;
    final showPartner = active
        ? order.hasChatPartner
        : conversations.driver.isNotEmpty;
    if (!showRestaurant && !showPartner) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final l10n = context.l10n;

    final restaurantName = order.restaurantName.trim();
    final partnerName = order.deliveryPartner?.name.trim() ?? '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            l10n.chatOrderTitle.toUpperCase(),
            style: TextStyle(
              color: secondary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Material(
          color: cardBg,
          child: Column(
            children: [
              if (showRestaurant)
                _ConversationTile(
                  order: order,
                  peer: ChatPeer.restaurant,
                  title: restaurantName.isEmpty
                      ? l10n.chatWithRestaurant
                      : l10n.chatWithName(restaurantName),
                  icon: Icons.storefront_rounded,
                  messages: conversations.restaurant,
                  active: active,
                ),
              if (showRestaurant && showPartner)
                Divider(
                  height: 1,
                  indent: 70,
                  color: secondary.withValues(alpha: 0.15),
                ),
              if (showPartner)
                _ConversationTile(
                  order: order,
                  peer: ChatPeer.driver,
                  title: partnerName.isEmpty
                      ? l10n.orderChatWithDeliveryPartner
                      : l10n.chatWithName(partnerName),
                  icon: Icons.delivery_dining_rounded,
                  messages: conversations.driver,
                  active: active,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.order,
    required this.peer,
    required this.title,
    required this.icon,
    required this.messages,
    required this.active,
  });

  final OrderModel order;
  final ChatPeer peer;
  final String title;
  final IconData icon;
  final List<OrderChatMessage> messages;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final l10n = context.l10n;

    final last = messages.isEmpty ? null : messages.last;
    final when = last?.createdAt == null
        ? ''
        : DateFormat(
            'MMM d, h:mm a',
            l10n.localeName,
          ).format(last!.createdAt!.toLocal());
    final details = last == null
        ? (peer == ChatPeer.driver
              ? l10n.chatEmptyBodyPartner
              : l10n.chatEmptyBodyRestaurant)
        : [
            last.text,
            l10n.chatMessagesCount(messages.length),
            if (when.isNotEmpty) when,
          ].join(' · ');

    return InkWell(
      onTap: () {
        Haptics.light();
        context.push(RouteNames.chat, extra: ChatArgs.forOrder(order, peer));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    active ? details : '$details · ${l10n.chatStatusClosed}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: secondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: secondary.withValues(alpha: 0.6),
            ),
          ],
        ),
      ),
    );
  }
}
