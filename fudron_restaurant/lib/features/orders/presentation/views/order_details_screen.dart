import 'dart:async';
import 'package:flutter/material.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_reason_dialog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/phone_launcher.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/core/services/new_order_action_channel.dart';
import 'package:food_user_application/core/services/order_resolution_tracker.dart';
import 'package:food_user_application/core/services/fcm_service.dart';
import 'package:food_user_application/features/orders/data/order_repository.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/controllers/live_orders_controller.dart';
import 'package:food_user_application/features/orders/presentation/widgets/cancel_accepted_order_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_chat_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_earnings.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_type_badges.dart';
import 'package:food_user_application/features/orders/presentation/widgets/print_bill_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/takeaway_handover_button.dart';
import 'package:food_user_application/features/business_settings/data/business_settings_repository.dart';
import 'package:food_user_application/core/widgets/app_refresh_indicator.dart';

class OrderDetailsScreen extends ConsumerStatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});

  final String orderId;

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  OrderModel? _order;
  Object? _error;
  bool _loading = true;

  /// A status change is in flight — blocks double taps on Accept/Reject etc.
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    // Fast path: if order is in cache, display immediately so UI doesn't
    // flicker
    final cached = ref.read(liveOrdersControllerProvider).value;
    final match = cached?.where(
      (o) => o.id == widget.orderId || o.displayId == widget.orderId,
    );
    if (match != null && match.isNotEmpty) {
      setState(() {
        _order = match.first;
        _loading = false;
      });
      // Always fetch fresh full order details in the background so
      // items/billing hydrate
      _fetchFresh(widget.orderId);
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetchFresh(widget.orderId);
  }

  Future<void> _fetchFresh(String orderId) async {
    try {
      final order = await ref.read(orderRepositoryProvider).getById(orderId);
      if (!mounted) return;
      setState(() {
        _order = order;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (_order == null) {
        setState(() {
          _error = e;
          _loading = false;
        });
      }
    }
  }

  Future<void> _updateStatus(String newStatus, {String? reason}) async {
    final order = _order;
    if (order == null || _updating) return;
    setState(() => _updating = true);
    try {
      OrderResolutionTracker.markResolved(order.id);
      await NewOrderActionChannel.stopSound(order.id);
      await NewOrderActionChannel.dismiss(order.id);
      await cancelFcmTrayCopy(order.id);
      final updated = await ref
          .read(orderRepositoryProvider)
          .updateStatus(order.id, newStatus, note: reason);
      await ref.read(liveOrdersControllerProvider.notifier).refresh();
      if (!mounted) return;
      if (updated.items.isNotEmpty) {
        setState(() => _order = updated);
      } else {
        setState(() => _order = order.copyWith(orderStatus: newStatus));
        _fetchFresh(widget.orderId);
      }
    } catch (e) {
      if (!mounted) return;
      // Changed elsewhere first?
      final stale = await staleUpdateError(
        ref.read(orderRepositoryProvider),
        order.id,
        newStatus,
      );
      if (!mounted) return;
      unawaited(ref.read(liveOrdersControllerProvider.notifier).refresh());
      unawaited(_fetchFresh(widget.orderId));
      final message = apiErrorMessage(
        stale ?? e,
        'Failed to update order. Please try again.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<List<OrderModel>>>(liveOrdersControllerProvider, (
      previous,
      next,
    ) {
      final list = next.value;
      if (list == null) return;
      final match = list.where(
        (o) => o.id == widget.orderId || o.displayId == widget.orderId,
      );
      if (match.isNotEmpty) {
        final liveOrder = match.first;
        if (_order == null ||
            liveOrder.orderStatus != _order!.orderStatus ||
            (liveOrder.items.isNotEmpty && _order!.items.isEmpty) ||
            liveOrder.hasRider != _order!.hasRider) {
          setState(() {
            _order = liveOrder.items.isNotEmpty
                ? liveOrder
                : _order?.copyWith(
                        orderStatus: liveOrder.orderStatus,
                        riderName: liveOrder.riderName,
                        riderPhone: liveOrder.riderPhone,
                      ) ??
                      liveOrder;
          });
          if (liveOrder.items.isEmpty) {
            _fetchFresh(widget.orderId);
          }
        }
      }
    });

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        title: Text(
          _order != null
              ? 'Order ${_order!.formattedDisplayId}'
              : 'Order Details',
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/orders'),
        ),
        actions: [
          if (_order != null && PrintBillButton.appliesTo(_order!))
            PrintBillButton(order: _order!, compact: true),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      apiErrorMessage(_error!, 'Failed to load order.'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _load,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : _order == null
          ? const Center(child: Text('Order not found.'))
          : AppRefreshIndicator(
              onRefresh: () {
                ref.invalidate(restaurantBusinessSettingsProvider);
                return _load();
              },
              child: _buildContent(context, _order!),
            ),
    );
  }

  Widget _buildContent(BuildContext context, OrderModel order) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDarkMode ? AppColors.surfaceDark : Colors.white;

    final screenWidth = MediaQuery.sizeOf(context).width;
    const maxContentWidth = 720.0;
    final horizontalPadding = screenWidth > maxContentWidth + 32
        ? (screenWidth - maxContentWidth) / 2
        : 16.0;

    return ListView(
      padding: EdgeInsets.symmetric(
        horizontal: horizontalPadding,
        vertical: 16,
      ),
      children: [
        _StatusHeaderCard(order: order, cardColor: cardColor),
        const SizedBox(height: 16),
        if (order.isCancelled &&
            order.cancellationReason.trim().isNotEmpty) ...[
          _SectionCard(
            cardColor: cardColor,
            title: 'Rejection Reason',
            icon: Icons.info_outline,
            child: _CancellationInfo(order: order),
          ),
          const SizedBox(height: 16),
        ],
        _SectionCard(
          cardColor: cardColor,
          title: 'Customer',
          icon: Icons.person_outline,
          child: CustomerInfo(order: order),
        ),
        // Chat only while the order is active; it also keeps this order's chat
        // room joined so a new message raises its badge here.
        if (order.customerPhone.isNotEmpty ||
            OrderChatButton.appliesTo(order) ||
            OrderChatHistoryButton.appliesTo(order)) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              if (order.customerPhone.isNotEmpty)
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => callPhone(context, order.customerPhone),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: const Text(
                      'Call',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (order.customerPhone.isNotEmpty &&
                  OrderChatButton.appliesTo(order))
                const SizedBox(width: 12),
              if (OrderChatButton.appliesTo(order))
                Expanded(flex: 2, child: OrderChatButton(order: order)),
              if (order.customerPhone.isNotEmpty &&
                  OrderChatHistoryButton.appliesTo(order))
                const SizedBox(width: 12),
              if (OrderChatHistoryButton.appliesTo(order))
                Expanded(flex: 2, child: OrderChatHistoryButton(order: order)),
            ],
          ),
        ],
        if (!order.isTakeaway && !order.deliveryAddress.isEmpty) ...[
          const SizedBox(height: 16),
          _SectionCard(
            cardColor: cardColor,
            title: 'Delivery address',
            icon: Icons.location_on_outlined,
            child: AddressInfo(order: order),
          ),
        ],
        if (!order.isTakeaway && order.hasRider) ...[
          const SizedBox(height: 16),
          _SectionCard(
            cardColor: cardColor,
            title: 'Delivery partner',
            icon: Icons.delivery_dining_outlined,
            child: RiderInfo(order: order),
          ),
        ],
        const SizedBox(height: 16),
        _SectionCard(
          cardColor: cardColor,
          title: 'Items',
          icon: Icons.receipt_long_outlined,
          child: ItemsList(order: order),
        ),
        const SizedBox(height: 16),
        _SectionCard(
          cardColor: cardColor,
          title: 'Earnings',
          icon: Icons.account_balance_wallet_outlined,
          child: BillDetails(order: order),
        ),
        if (order.note.isNotEmpty || order.deliveryInstructions.isNotEmpty) ...[
          const SizedBox(height: 16),
          _SectionCard(
            cardColor: cardColor,
            title: 'Notes',
            icon: Icons.sticky_note_2_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (order.note.isNotEmpty)
                  Text(order.note, style: const TextStyle(fontSize: 14)),
                if (order.note.isNotEmpty &&
                    order.deliveryInstructions.isNotEmpty)
                  const SizedBox(height: 8),
                if (order.deliveryInstructions.isNotEmpty)
                  Text(
                    'Delivery instructions: ${order.deliveryInstructions}',
                    style: const TextStyle(fontSize: 14),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        _buildActions(context, order),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildActions(BuildContext context, OrderModel order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildStatusActions(context, order),
        TakeawayHandoverButton(
          order: order,
          onHandedOver: (updated) {
            if (!mounted) return;
            if (updated.items.isNotEmpty) {
              setState(() => _order = updated);
            } else {
              setState(
                () => _order = order.copyWith(orderStatus: updated.orderStatus),
              );
              _fetchFresh(widget.orderId);
            }
          },
        ),
        CancelAcceptedOrderButton(
          order: order,
          onCancel: (reason) =>
              _updateStatus('cancelled_by_restaurant', reason: reason),
        ),
        if (PrintBillButton.appliesTo(order)) PrintBillButton(order: order),
      ],
    );
  }

  Widget _buildStatusActions(BuildContext context, OrderModel order) {
    switch (order.orderStatus) {
      case 'created':
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _updating
                    ? null
                    : () async {
                        final reason = await showOrderReasonDialog(
                          context,
                          title: 'Reject this order?',
                          confirmLabel: 'Reject',
                        );
                        if (reason != null && mounted) {
                          await _updateStatus(
                            'cancelled_by_restaurant',
                            reason: reason,
                          );
                        }
                      },
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.close, size: 18),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Reject',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: ElevatedButton(
                onPressed: _updating ? null : () => _updateStatus('confirmed'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.check, size: 18),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Accept',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      case 'confirmed':
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _updating ? null : () => _updateStatus('preparing'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text(
              'Start Preparing',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        );
      case 'preparing':
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _updating
                ? null
                : () => _updateStatus('ready_for_pickup'),
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
            child: const Text(
              'Mark Ready for Pickup',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        );
      default:
        if (order.isCancelled) {
          return Text(
            order.cancellationReason.isNotEmpty
                ? 'Cancelled: ${order.cancellationReason}'
                : 'Cancelled',
            style: const TextStyle(color: AppColors.error, fontSize: 14),
          );
        }
        return const SizedBox.shrink();
    }
  }
}

Color _statusColor(String status) {
  switch (status) {
    case 'created':
      return StatusColors.pending;
    case 'confirmed':
      return AppColors.primary;
    case 'preparing':
      return AppColors.rating;
    case 'ready_for_pickup':
    case 'reached_pickup':
    case 'picked_up':
    case 'reached_drop':
      return AppColors.primaryDark;
    case 'delivered':
      return StatusColors.success;
    default:
      return StatusColors.failed;
  }
}

String _statusLabel(String status) {
  switch (status) {
    case 'created':
      return 'Awaiting acceptance';
    case 'confirmed':
      return 'Accepted';
    case 'preparing':
      return 'Preparing';
    case 'ready_for_pickup':
      return 'Ready for pickup';
    case 'reached_pickup':
      return 'Rider at restaurant';
    case 'picked_up':
      return 'Out for delivery';
    case 'reached_drop':
      return 'Arriving';
    case 'delivered':
      return 'Delivered';
    case 'cancelled_by_user':
      return 'Cancelled by customer';
    case 'cancelled_by_restaurant':
      return 'Cancelled by restaurant';
    case 'cancelled_by_admin':
      return 'Cancelled';
    default:
      return status;
  }
}

class _StatusHeaderCard extends StatelessWidget {
  const _StatusHeaderCard({required this.order, required this.cardColor});

  final OrderModel order;
  final Color cardColor;

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(order.orderStatus);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: StatusColors.bgFor(color, alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    order.isTakeaway && order.orderStatus == 'ready_for_pickup'
                        ? 'Ready for collection'
                        : order.isTakeaway && order.orderStatus == 'delivered'
                        ? 'Collected'
                        : _statusLabel(order.orderStatus),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                DateFormat(
                  'd MMM  •  h:mm a',
                ).format(order.createdAt.toLocal()),
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  order.formattedDisplayId,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // The restaurant's earning, not the customer's bill; the item
              // total until the server's earning is known.
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // A cancelled order pays the restaurant nothing — "You'll
                  // receive ₹172" on it was misleading.
                  Text(
                    order.isCancelled
                        ? 'Order value'
                        : order.restaurantEarning != null
                        ? "You'll receive"
                        : 'Item total',
                    style: const TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                  Text(
                    '₹${(order.isCancelled ? order.itemTotal : (order.restaurantEarning ?? order.itemTotal)).toStringAsFixed(2)}',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: order.isCancelled ? Colors.grey : null,
                      decoration: order.isCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (OrderTypeBadges.hasAny(order))
            OrderTypeBadges(
              order: order,
              padding: const EdgeInsets.only(top: 12),
            ),
          // A scheduled order's deadline runs from its release time, so no
          // countdown until it is released.
          if (order.orderStatus == 'created' &&
              !order.isAwaitingRelease &&
              order.acceptanceDeadlineAt != null) ...[
            const SizedBox(height: 12),
            AcceptanceCountdown(deadline: order.acceptanceDeadlineAt!),
          ],
        ],
      ),
    );
  }
}

class AcceptanceCountdown extends StatefulWidget {
  const AcceptanceCountdown({super.key, required this.deadline});

  final DateTime deadline;

  @override
  State<AcceptanceCountdown> createState() => _AcceptanceCountdownState();
}

class _AcceptanceCountdownState extends State<AcceptanceCountdown> {
  late Duration _remaining = widget.deadline.difference(DateTime.now());

  @override
  void initState() {
    super.initState();
    Future.doWhile(() async {
      await Future.delayed(const Duration(seconds: 1));
      if (!mounted) return false;
      setState(() => _remaining = widget.deadline.difference(DateTime.now()));
      return !_remaining.isNegative;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining.isNegative) return const SizedBox.shrink();
    final minutes = _remaining.inMinutes
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    final seconds = _remaining.inSeconds
        .remainder(60)
        .toString()
        .padLeft(2, '0');
    return Row(
      children: [
        const Icon(Icons.timer_outlined, size: 16, color: AppColors.error),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            'Accept within $minutes:$seconds',
            style: const TextStyle(
              color: AppColors.error,
              fontWeight: FontWeight.bold,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _CancellationInfo extends StatelessWidget {
  const _CancellationInfo({required this.order});

  final OrderModel order;

  String get _by {
    switch (order.cancelledBy.toLowerCase()) {
      case 'restaurant':
        return 'Cancelled by you';
      case 'user':
      case 'customer':
        return 'Cancelled by customer';
      case 'admin':
        return 'Cancelled by admin';
      case 'system':
        return 'Cancelled automatically';
      default:
        return 'Cancelled';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _by,
          style: const TextStyle(
            color: AppColors.error,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 6),
        SelectableText(
          order.cancellationReason.trim(),
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
      ],
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.cardColor,
    required this.title,
    required this.icon,
    required this.child,
  });

  final Color cardColor;
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class CustomerInfo extends StatelessWidget {
  const CustomerInfo({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.customerName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (order.customerPhone.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  order.customerPhone,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
        if (order.customerPhone.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.copy_outlined, size: 18, color: Colors.grey),
            tooltip: 'Copy number',
            onPressed: () {
              Clipboard.setData(ClipboardData(text: order.customerPhone));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Phone number copied')),
              );
            },
          ),
      ],
    );
  }
}

class AddressInfo extends StatelessWidget {
  const AddressInfo({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final address = order.deliveryAddress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (address.label.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              address.label,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        Text(address.fullAddress, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}

class RiderInfo extends StatelessWidget {
  const RiderInfo({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.riderName,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (order.riderPhone.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  order.riderPhone,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ],
          ),
        ),
        if (order.riderRating != null)
          Row(
            children: [
              const Icon(Icons.star, size: 16, color: AppColors.rating),
              const SizedBox(width: 4),
              Text(
                order.riderRating!.toStringAsFixed(1),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class ItemsList extends StatelessWidget {
  const ItemsList({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final item in order.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  item.isVeg ? Icons.circle_outlined : Icons.change_history,
                  size: 14,
                  color: item.isVeg ? Colors.green : Colors.red,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${item.quantity} x ${item.name}',
                        style: const TextStyle(fontSize: 14),
                      ),
                      if (item.variantName.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            item.variantName,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      if (item.notes.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Text(
                            'Note: ${item.notes}',
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Text(
                  '₹${(item.price * item.quantity).toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        if (order.sendCutlery) ...[
          const Divider(height: 8),
          const Row(
            children: [
              Icon(Icons.restaurant_outlined, size: 16, color: Colors.grey),
              SizedBox(width: 8),
              Text(
                'Cutlery requested',
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class BillDetails extends StatelessWidget {
  const BillDetails({super.key, required this.order});

  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        OrderEarningsBreakdown(order: order),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Payment method',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                order.paymentMethod.isEmpty
                    ? '—'
                    : order.paymentMethod.toUpperCase(),
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        if (order.paymentStatus.isNotEmpty) ...[
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Payment status',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  order.paymentStatus.toUpperCase(),
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: statusTone(order.paymentStatus) == null
                        ? null
                        : statusColor(order.paymentStatus),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
