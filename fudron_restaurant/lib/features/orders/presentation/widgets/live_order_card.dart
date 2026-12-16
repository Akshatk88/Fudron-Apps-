import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/phone_launcher.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/features/orders/domain/order_model.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_chat_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/order_type_badges.dart';
import 'package:food_user_application/features/orders/presentation/widgets/resend_rider_button.dart';
import 'package:food_user_application/features/orders/presentation/widgets/takeaway_handover_button.dart';

class LiveOrderCard extends ConsumerStatefulWidget {
  const LiveOrderCard({super.key, required this.order});

  final OrderModel order;

  @override
  ConsumerState<LiveOrderCard> createState() => _LiveOrderCardState();
}

class _LiveOrderCardState extends ConsumerState<LiveOrderCard> {
  bool _isExpanded = true;

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: isDarkMode ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: isDarkMode
                ? Colors.black.withValues(alpha: 0.3)
                : Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            spreadRadius: 1,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeader(context),
          if (_isExpanded) ...[
            const SizedBox(height: 16),
            _buildTimeline(context),
            const SizedBox(height: 16),
            _buildInfoGrid(context),
            const SizedBox(height: 16),
            if (widget.order.canResendToRiders)
              ResendRiderButton(order: widget.order),
            if (widget.order.canHandOver)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: TakeawayHandoverButton(order: widget.order),
              ),
            _buildActionButtons(context),
          ] else
            const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final timeStr = DateFormat(
      'h:mm a',
    ).format(widget.order.createdAt.toLocal());
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    final statusSince =
        const {
          'preparing',
          'ready_for_pickup',
        }.contains(widget.order.orderStatus)
        ? widget.order.statusTimes[widget.order.orderStatus]
        : null;

    Color pillColor;
    Color pillTextColor;
    IconData pillIcon;
    String pillText;

    switch (widget.order.orderStatus) {
      case 'created':
      case 'placed':
        pillColor = AppColors.primaryTint;
        pillTextColor = AppColors.primaryDark;
        pillIcon = Icons.notifications_active_outlined;
        pillText = 'Awaiting acceptance';
        break;
      case 'confirmed':
        pillColor = AppColors.successLight;
        pillTextColor = AppColors.primaryDeep;
        pillIcon = Icons.check_circle;
        pillText = 'Accepted';
        break;
      case 'preparing':
        pillColor = AppColors.primaryTint;
        pillTextColor = AppColors.primaryDark;
        pillIcon = Icons.soup_kitchen;
        pillText = 'Preparing Food';
        break;
      case 'ready_for_pickup':
        pillColor = AppColors.successLight;
        pillTextColor = AppColors.primaryDeep;
        pillIcon = Icons.shopping_bag;
        pillText = 'Ready for Pickup';
        break;
      case 'reached_pickup':
        pillColor = AppColors.primaryTint;
        pillTextColor = AppColors.primary;
        pillIcon = Icons.two_wheeler;
        pillText = 'Rider Arrived';
        break;
      case 'picked_up':
      case 'reached_drop':
        pillColor = AppColors.primaryTint;
        pillTextColor = AppColors.primary;
        pillIcon = Icons.two_wheeler;
        pillText = 'Picked Up';
        break;
      case 'delivered':
      case 'completed':
        pillColor = StatusColors.successBg;
        pillTextColor = StatusColors.success;
        pillIcon = Icons.check_circle;
        pillText = widget.order.isTakeaway ? 'Collected' : 'Delivered';
        break;
      default:
        pillColor = Colors.grey.shade100;
        pillTextColor = Colors.grey.shade700;
        pillIcon = Icons.info;
        pillText = widget.order.orderStatus;
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#${widget.order.formattedDisplayId}',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: isDarkMode ? Colors.white : Colors.black87,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$timeStr  •  ${widget.order.items.length} items',
                      style: const TextStyle(
                        color: Colors.grey,
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(pillIcon, color: pillTextColor, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          pillText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: pillTextColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () {
                  setState(() {
                    _isExpanded = !_isExpanded;
                  });
                },
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.grey.shade700,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
          if (OrderTypeBadges.hasAny(widget.order))
            OrderTypeBadges(
              order: widget.order,
              padding: const EdgeInsets.only(top: 8),
            ),
          // Only when the server sent the order's status history.
          if (statusSince != null)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time, size: 12, color: pillTextColor),
                    const SizedBox(width: 4),
                    Text(
                      '${widget.order.orderStatus == 'preparing' ? 'Preparing' : 'Ready'} since ${DateFormat('h:mm a').format(statusSince.toLocal())}',
                      style: TextStyle(
                        color: pillTextColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (widget.order.isPickedUp)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Align(
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.access_time, size: 12, color: pillTextColor),
                    const SizedBox(width: 4),
                    Text(
                      widget.order.pickedUpAt != null
                          ? 'Picked up at ${DateFormat('h:mm a').format(widget.order.pickedUpAt!.toLocal())}'
                          : 'Picked up',
                      style: TextStyle(
                        color: pillTextColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTimeline(BuildContext context) {
    // Single source of truth, derived from orderStatus in the model.
    final int currentStep =
        const {'created', 'placed'}.contains(widget.order.orderStatus)
        ? -1
        : widget.order.deliveryStepIndex;

    /// Real time this step was reached, or null while it is still pending.
    String timeFor(int step, String status) {
      if (currentStep < step) return 'Pending';
      final at = widget.order.statusTimes[status];
      if (at == null) return '--';
      return DateFormat('h:mm a').format(at.toLocal());
    }

    final minTimelineWidth = MediaQuery.textScalerOf(context).scale(240) + 32;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final timeline = _buildTimelineRow(currentStep, timeFor);
          if (constraints.maxWidth >= minTimelineWidth) return timeline;
          return FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: SizedBox(width: minTimelineWidth, child: timeline),
          );
        },
      ),
    );
  }

  Widget _buildTimelineRow(
    int currentStep,
    String Function(int step, String status) timeFor,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _TimelineStep(
          title: 'Accepted',
          time: timeFor(0, 'confirmed'),
          icon: Icons.check,
          isActive: currentStep >= 0,
          isCurrent: currentStep == 0,
          color: Colors.green,
          isFirst: true,
        ),
        _TimelineLine(isActive: currentStep >= 1),
        _TimelineStep(
          title: 'Preparing',
          time: timeFor(1, 'preparing'),
          icon: Icons.soup_kitchen,
          isActive: currentStep >= 1,
          isCurrent: currentStep == 1,
          color: AppColors.primaryLight,
        ),
        _TimelineLine(isActive: currentStep >= 2),
        _TimelineStep(
          title: 'Ready',
          time: timeFor(2, 'ready_for_pickup'),
          icon: Icons.shopping_bag,
          isActive: currentStep >= 2,
          isCurrent: currentStep == 2,
          color: Colors.green,
        ),
        // Takeaway has no rider leg: the customer collects straight from Ready.
        if (!widget.order.isTakeaway) ...[
          _TimelineLine(isActive: currentStep >= 3),
          _TimelineStep(
            title: 'Picked Up',
            time: timeFor(3, 'picked_up'),
            icon: Icons.two_wheeler,
            isActive: currentStep >= 3,
            isCurrent: currentStep == 3,
            color: AppColors.primaryDark,
          ),
        ],
        _TimelineLine(isActive: currentStep >= 4),
        _TimelineStep(
          title: widget.order.isTakeaway ? 'Collected' : 'Delivered',
          time: timeFor(4, 'delivered'),
          icon: Icons.check_circle_outline,
          isActive: currentStep >= 4,
          isCurrent: currentStep == 4,
          color: StatusColors.success,
          isLast: true,
        ),
      ],
    );
  }

  Widget _buildInfoGrid(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    // Like the web: no ETA once the food is ready.
    final eta = widget.order.deliveryStepIndex < 2
        ? widget.order.etaMinutes
        : null;
    final distance = widget.order.pricing.deliveryDistanceKm;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Customer
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 14,
                      color: Colors.grey.shade600,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        'Customer',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  widget.order.customerName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: isDarkMode ? Colors.white : Colors.black87,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.phone,
                      size: 12,
                      color: AppColors.primaryDark,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        widget.order.customerPhone.isNotEmpty
                            ? '+91 ${widget.order.customerPhone}'
                            : 'No phone',
                        style: const TextStyle(
                          color: AppColors.primaryDark,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Container(width: 1, height: 48, color: Colors.grey.shade200),
          const SizedBox(width: 6),
          // Delivery Partner (takeaway: the customer collects, no rider)
          if (widget.order.isTakeaway)
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.shopping_bag_outlined,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Takeaway',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Customer collects',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            )
          else
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        widget.order.hasRider
                            ? Icons.circle
                            : Icons.circle_outlined,
                        size: 10,
                        color: widget.order.hasRider
                            ? AppColors.primary
                            : Colors.grey.shade400,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Delivery Partner',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (widget.order.hasRider) ...[
                    Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.grey.shade200,
                          ),
                          child: const Icon(
                            Icons.person,
                            size: 16,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      widget.order.riderName,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: isDarkMode
                                            ? Colors.white
                                            : Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  if (widget.order.riderRating != null) ...[
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.star,
                                      size: 12,
                                      color: AppColors.rating,
                                    ),
                                    Text(
                                      widget.order.riderRating!.toStringAsFixed(
                                        1,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  const Icon(
                                    Icons.phone,
                                    size: 10,
                                    color: AppColors.primaryDark,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      widget.order.riderPhone.isNotEmpty
                                          ? '+91 ${widget.order.riderPhone}'
                                          : 'No phone',
                                      style: const TextStyle(
                                        color: AppColors.primaryDark,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else
                    const Padding(
                      padding: EdgeInsets.only(top: 4.0),
                      child: Text(
                        'Looking for partner...',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontStyle: FontStyle.italic,
                          color: Colors.grey,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              ),
            ),
          // ETA / distance: only what the server sent for this order.
          if (eta != null || distance != null) ...[
            const SizedBox(width: 6),
            Container(width: 1, height: 48, color: Colors.grey.shade200),
            const SizedBox(width: 6),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          eta != null ? 'ETA' : 'Distance',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    eta != null
                        ? '$eta mins'
                        : '${distance!.toStringAsFixed(1)} km',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: isDarkMode ? Colors.white : Colors.black87,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (eta != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      distance != null
                          ? 'Dist: ${distance.toStringAsFixed(1)} km'
                          : 'from order time',
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: OutlinedButton(
              // Rider once assigned, otherwise the customer.
              onPressed: () => callPhone(
                context,
                widget.order.hasRider && widget.order.riderPhone.isNotEmpty
                    ? widget.order.riderPhone
                    : widget.order.customerPhone,
              ),
              // Red call button, before chat.
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Icon(Icons.call_rounded, size: 20),
            ),
          ),
          if (OrderChatButton.appliesTo(widget.order)) ...[
            const SizedBox(width: 12),
            Expanded(
              child: OrderChatButton(order: widget.order, compact: true),
            ),
          ],
          if (OrderChatHistoryButton.appliesTo(widget.order)) ...[
            const SizedBox(width: 12),
            Expanded(
              child: OrderChatHistoryButton(order: widget.order, compact: true),
            ),
          ],
          const SizedBox(width: 12),
          Expanded(
            child: OutlinedButton(
              onPressed: () =>
                  context.push('/order-details/${widget.order.id}'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                side: BorderSide(color: AppColors.primaryAlpha(0.35)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Icon(Icons.visibility_outlined, size: 20),
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final String time;
  final IconData icon;
  final bool isActive;
  final bool isCurrent;
  final Color color;
  final bool isFirst;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.time,
    required this.icon,
    required this.isActive,
    required this.isCurrent,
    required this.color,
    this.isFirst = false,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isActive ? color : Colors.grey.shade200,
            boxShadow: isCurrent
                ? [
                    BoxShadow(
                      color: color.withValues(alpha: 0.4),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            size: 16,
            color: isActive ? Colors.white : Colors.grey.shade500,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          title,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
            color: isActive ? Colors.black87 : Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          time,
          style: TextStyle(
            fontSize: 10,
            color: isActive
                ? (isCurrent ? color : Colors.grey.shade600)
                : Colors.grey.shade400,
            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ],
    );
  }
}

class _TimelineLine extends StatelessWidget {
  final bool isActive;

  const _TimelineLine({required this.isActive});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(
          top: 15,
        ), // Align with center of 32px circle
        height: 2,
        color: isActive ? Colors.green : Colors.grey.shade300,
      ),
    );
  }
}
