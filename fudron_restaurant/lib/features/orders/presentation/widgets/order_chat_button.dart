import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/features/orders/domain/order_chat_message.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/controllers/order_chat_controller.dart';

/// "Chat with customer" — opens the order's chat, with a badge counting
/// messages that came in while it was closed.
class OrderChatButton extends ConsumerStatefulWidget {
  const OrderChatButton({super.key, required this.order, this.compact = false});

  final OrderModel order;

  /// Icon-only, for a row of icon buttons (order cards).
  final bool compact;

  static bool appliesTo(OrderModel order) =>
      order.id.isNotEmpty && isOrderChatOpen(order.orderStatus);

  static void open(BuildContext context, OrderModel order) {
    context.push('/order-chat/${order.id}', extra: order);
  }

  @override
  ConsumerState<OrderChatButton> createState() => _OrderChatButtonState();
}

class _OrderChatButtonState extends ConsumerState<OrderChatButton> {
  late final OrderChatController _chat;
  String? _watching;

  @override
  void initState() {
    super.initState();
    _chat = ref.read(orderChatControllerProvider.notifier);
    _syncWatch();
  }

  @override
  void didUpdateWidget(OrderChatButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncWatch();
  }

  @override
  void dispose() {
    final id = _watching;
    if (id != null) _chat.unwatch(id);
    super.dispose();
  }

  void _syncWatch() {
    final want = OrderChatButton.appliesTo(widget.order)
        ? widget.order.id
        : null;
    if (want == _watching) return;
    if (_watching != null) _chat.unwatch(_watching!);
    _watching = want;
    if (want != null) {
      _chat.watch(want, orderCode: widget.order.formattedDisplayId);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!OrderChatButton.appliesTo(widget.order)) {
      return const SizedBox.shrink();
    }
    final unread = ref.watch(
      orderChatControllerProvider.select((s) => s.unreadFor(widget.order.id)),
    );
    final label = unread > 0
        ? 'Chat with customer, $unread new message${unread == 1 ? '' : 's'}'
        : 'Chat with customer';

    final style = OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryDark,
      side: BorderSide(color: AppColors.primaryAlpha(0.35)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(widget.compact ? 12 : 30),
      ),
      padding: EdgeInsets.symmetric(vertical: widget.compact ? 12 : 14),
    );
    void onPressed() => OrderChatButton.open(context, widget.order);

    if (widget.compact) {
      return Tooltip(
        message: 'Chat with customer',
        child: Semantics(
          label: label,
          button: true,
          excludeSemantics: true,
          child: OutlinedButton(
            onPressed: onPressed,
            style: style,
            child: _Badged(
              count: unread,
              child: const Icon(Icons.chat_bubble_outline_rounded, size: 20),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: label,
      button: true,
      excludeSemantics: true,
      child: OutlinedButton(
        onPressed: onPressed,
        style: style,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Badged(
              count: unread,
              child: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'Chat with customer',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Badged extends StatelessWidget {
  const _Badged({required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Badge(
      isLabelVisible: count > 0,
      backgroundColor: AppColors.primary,
      textColor: Colors.white,
      offset: const Offset(8, -6),
      label: Text(count > 9 ? '9+' : '$count'),
      child: child,
    );
  }
}

/// "Chat history" — opens a delivered / completed order's chat read-only (REST
/// history only, no input; `OrderChatScreen.readOnly`).
class OrderChatHistoryButton extends StatelessWidget {
  const OrderChatHistoryButton({
    super.key,
    required this.order,
    this.compact = false,
  });

  final OrderModel order;

  /// Icon-only, for a row of icon buttons (order cards).
  final bool compact;

  static bool appliesTo(OrderModel order) =>
      order.id.isNotEmpty && isOrderChatHistoryOnly(order.orderStatus);

  static void open(BuildContext context, OrderModel order) {
    context.push('/order-chat/${order.id}?readOnly=1', extra: order);
  }

  @override
  Widget build(BuildContext context) {
    if (!appliesTo(order)) return const SizedBox.shrink();
    final style = OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryDark,
      side: BorderSide(color: AppColors.primaryAlpha(0.35)),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(compact ? 12 : 30),
      ),
      padding: EdgeInsets.symmetric(vertical: compact ? 12 : 14),
    );
    void onPressed() => open(context, order);

    if (compact) {
      return Tooltip(
        message: 'Chat history',
        child: OutlinedButton(
          onPressed: onPressed,
          style: style,
          child: const Icon(
            Icons.forum_outlined,
            size: 20,
            semanticLabel: 'Chat history',
          ),
        ),
      );
    }

    return OutlinedButton.icon(
      onPressed: onPressed,
      style: style,
      icon: const Icon(Icons.forum_outlined, size: 18),
      label: const Text(
        'Chat history',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    );
  }
}
