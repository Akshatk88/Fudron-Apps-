import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../core/services/review_service.dart';
import '../../../data/models/order_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../viewmodels/orders_viewmodel.dart';

/// Bottom sheet for rating a delivered order — food, delivery partner (if any),
/// and individual items, submitted together in one PATCH call.
class RateOrderSheet extends ConsumerStatefulWidget {
  const RateOrderSheet({super.key, required this.order});

  final OrderModel order;

  @override
  ConsumerState<RateOrderSheet> createState() => _RateOrderSheetState();
}

class _RateOrderSheetState extends ConsumerState<RateOrderSheet> {
  int _restaurantRating = 0;
  int _deliveryRating = 0;
  final _restaurantComment = TextEditingController();
  final _deliveryComment = TextEditingController();
  final Map<String, int> _itemRatings = {};

  /// The server's rating validator has no `itemRatings` field and drops it, so
  /// the per-item stars are hidden until it does.
  static const _itemRatingsSupported = false;
  final Map<String, TextEditingController> _itemComments = {};
  bool _isSubmitting = false;
  String? _error;

  bool get _hasDeliveryPartner => widget.order.deliveryPartner != null;

  bool get _canSubmit =>
      _restaurantRating > 0 && (!_hasDeliveryPartner || _deliveryRating > 0);

  @override
  void dispose() {
    _restaurantComment.dispose();
    _deliveryComment.dispose();
    for (final controller in _itemComments.values) {
      controller.dispose();
    }
    super.dispose();
  }

  TextEditingController _commentControllerFor(String itemId) =>
      _itemComments.putIfAbsent(itemId, TextEditingController.new);

  Future<void> _submit() async {
    if (!_canSubmit) {
      setState(
        () => _error = _hasDeliveryPartner
            ? context.l10n.rateOrderRateBoth
            : context.l10n.orderDeliveredRateFood,
      );
      return;
    }

    Haptics.light();
    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    final itemRatings = _itemRatings.entries
        .where((e) => e.value > 0)
        .map(
          (e) => {
            'itemId': e.key,
            'rating': e.value,
            if (_commentControllerFor(e.key).text.trim().isNotEmpty)
              'comment': _commentControllerFor(e.key).text.trim(),
          },
        )
        .toList();

    final error = await ref
        .read(ordersViewModelProvider.notifier)
        .submitRating(
          widget.order.id,
          restaurantRating: _restaurantRating,
          deliveryPartnerRating: _hasDeliveryPartner ? _deliveryRating : null,
          restaurantComment: _restaurantComment.text.trim().isEmpty
              ? null
              : _restaurantComment.text.trim(),
          deliveryPartnerComment: _deliveryComment.text.trim().isEmpty
              ? null
              : _deliveryComment.text.trim(),
          itemRatings: !_itemRatingsSupported || itemRatings.isEmpty
              ? null
              : itemRatings,
        );

    if (!mounted) return;

    if (error == null) {
      Navigator.of(context).pop(true);
      ReviewService.requestReviewIfQualified(_restaurantRating);
    } else {
      setState(() {
        _isSubmitting = false;
        _error = error;
      });
      AppSnackbar.error(context, error);
    }
  }

  Widget _starPicker(int value, ValueChanged<int> onChanged) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final filled = index < value;
        return GestureDetector(
          onTap: () {
            Haptics.light();
            onChanged(index + 1);
          },
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.w),
            child: Icon(
              filled ? Icons.star_rounded : Icons.star_outline_rounded,
              color: filled ? AppColors.rating : const Color(0xFFD1D5DB),
              size: 30.sp,
            ),
          ),
        );
      }),
    );
  }

  Widget _commentField(TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      maxLines: 2,
      maxLength: 500,
      decoration: InputDecoration(
        hintText: hint,
        isDense: true,
        counterText: '',
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10.r)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1A1A1A);
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final order = widget.order;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 10.h),
              Container(
                width: 40.w,
                height: 4.h,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.borderDark
                      : const Color(0xFFE0E0E0),
                  borderRadius: BorderRadius.circular(2.r),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(20.r, 16.r, 20.r, 24.r),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.rateOrderTitle,
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        order.restaurantName.isNotEmpty
                            ? order.restaurantName
                            : context.l10n.trackingYourOrder,
                        style: TextStyle(
                          fontSize: 12.5.sp,
                          color: secondaryColor,
                        ),
                      ),
                      SizedBox(height: 20.h),

                      Text(
                        context.l10n.rateOrderFoodRating,
                        style: TextStyle(
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      SizedBox(height: 8.h),
                      _starPicker(
                        _restaurantRating,
                        (v) => setState(() => _restaurantRating = v),
                      ),
                      SizedBox(height: 10.h),
                      _commentField(
                        _restaurantComment,
                        context.l10n.rateOrderFoodCommentHint,
                      ),

                      if (_hasDeliveryPartner) ...[
                        SizedBox(height: 20.h),
                        Text(
                          context.l10n.rateOrderPartnerRating,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        _starPicker(
                          _deliveryRating,
                          (v) => setState(() => _deliveryRating = v),
                        ),
                        SizedBox(height: 10.h),
                        _commentField(
                          _deliveryComment,
                          context.l10n.rateOrderDeliveryCommentHint,
                        ),
                      ],

                      if (_itemRatingsSupported && order.items.isNotEmpty) ...[
                        SizedBox(height: 20.h),
                        Text(
                          context.l10n.rateOrderRateItems,
                          style: TextStyle(
                            fontSize: 13.sp,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        ...order.items.map(
                          (item) => Padding(
                            padding: EdgeInsets.only(bottom: 14.h),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.name,
                                  style: TextStyle(
                                    fontSize: 12.5.sp,
                                    color: textColor,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                SizedBox(height: 6.h),
                                _starPicker(
                                  _itemRatings[item.itemId] ?? 0,
                                  (v) => setState(
                                    () => _itemRatings[item.itemId] = v,
                                  ),
                                ),
                                SizedBox(height: 8.h),
                                _commentField(
                                  _commentControllerFor(item.itemId),
                                  context.l10n.rateOrderItemCommentHint,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],

                      if (_error != null) ...[
                        SizedBox(height: 8.h),
                        Text(
                          _error!,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppColors.error,
                          ),
                        ),
                      ],

                      SizedBox(height: 20.h),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _submit,
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size.fromHeight(48.h),
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          child: _isSubmitting
                              ? SizedBox(
                                  width: 20.w,
                                  height: 20.w,
                                  child: const CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  context.l10n.rateOrderSubmit,
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
