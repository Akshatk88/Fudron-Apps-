import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/localizations.dart';
import '../../../data/models/restaurant_model.dart';
import '../../../data/models/restaurant_review_model.dart';
import '../../../di/catalog_providers.dart';
import '../../branding/app_colors.dart';

Future<void> showRestaurantReviewsSheet(
  BuildContext context,
  RestaurantModel restaurant,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RestaurantReviewsSheet(restaurant: restaurant),
  );
}

/// Chip colour by rating: green (4+), amber (3+), red (below 3).
Color reviewRatingColor(double rating) {
  if (rating >= 4) return const Color(0xFF1FA855);
  if (rating >= 3) return const Color(0xFFF59E0B);
  return const Color(0xFFE53935);
}

class _RestaurantReviewsSheet extends ConsumerStatefulWidget {
  const _RestaurantReviewsSheet({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  ConsumerState<_RestaurantReviewsSheet> createState() =>
      _RestaurantReviewsSheetState();
}

class _RestaurantReviewsSheetState
    extends ConsumerState<_RestaurantReviewsSheet> {
  static const _pageSize = 20;

  RestaurantReviewsPage? _summary;
  final List<RestaurantReview> _reviews = [];
  int _page = 0;
  bool _hasMore = false;
  bool _loading = false;
  bool _loadingMore = false;
  Object? _error;
  bool _moreFailed = false;

  @override
  void initState() {
    super.initState();
    _loadFirst();
  }

  Future<void> _loadFirst() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await ref
          .read(catalogRemoteDataSourceProvider)
          .getRestaurantReviews(widget.restaurant.id, limit: _pageSize);
      if (!mounted) return;
      setState(() {
        _summary = res;
        _reviews
          ..clear()
          ..addAll(res.reviews);
        _page = res.page;
        _hasMore = res.hasMore;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() {
      _loadingMore = true;
      _moreFailed = false;
    });
    try {
      final res = await ref
          .read(catalogRemoteDataSourceProvider)
          .getRestaurantReviews(
            widget.restaurant.id,
            page: _page + 1,
            limit: _pageSize,
          );
      if (!mounted) return;
      // Skip any review already shown (a new review can shift pages).
      final seen = _reviews.map((r) => r.id).toSet();
      setState(() {
        _reviews.addAll(res.reviews.where((r) => !seen.contains(r.id)));
        _page = res.page;
        _hasMore = res.hasMore;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingMore = false;
        _moreFailed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final name = (_summary?.restaurantName.isNotEmpty ?? false)
        ? _summary!.restaurantName
        : widget.restaurant.name;

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, controller) => Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
        ),
        child: Column(
          children: [
            SizedBox(height: 10.h),
            Container(
              width: 40.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: secondary.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2.r),
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(20.w, 14.h, 8.w, 8.h),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.reviewsTitle,
                          style: TextStyle(
                            fontSize: 19.sp,
                            fontWeight: FontWeight.w800,
                            color: textColor,
                          ),
                        ),
                        SizedBox(height: 2.h),
                        Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13.sp, color: secondary),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(Icons.close_rounded, color: secondary),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: secondary.withValues(alpha: 0.15)),
            Expanded(child: _body(controller, textColor, secondary, isDark)),
          ],
        ),
      ),
    );
  }

  Widget _body(
    ScrollController controller,
    Color textColor,
    Color secondary,
    bool isDark,
  ) {
    final l10n = context.l10n;
    if (_loading && _summary == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _summary == null) {
      return _StateMessage(
        controller: controller,
        icon: Icons.cloud_off_rounded,
        title: l10n.reviewsLoadError,
        subtitle: l10n.reviewsLoadErrorHint,
        textColor: textColor,
        secondary: secondary,
        action: OutlinedButton.icon(
          onPressed: _loadFirst,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(l10n.retry),
        ),
      );
    }
    final s = _summary!;
    return RefreshIndicator(
      onRefresh: _loadFirst,
      child: ListView(
        controller: controller,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(20.w, 16.h, 20.w, 24.h),
        children: [
          _SummaryRow(
            summary: s,
            fallbackRating: widget.restaurant.rating,
            textColor: textColor,
            secondary: secondary,
            isDark: isDark,
          ),
          SizedBox(height: 16.h),
          Divider(height: 1, color: secondary.withValues(alpha: 0.15)),
          if (_reviews.isEmpty)
            Padding(
              padding: EdgeInsets.only(top: 36.h),
              child: Column(
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 48.sp,
                    color: secondary.withValues(alpha: 0.6),
                  ),
                  SizedBox(height: 10.h),
                  Text(
                    l10n.reviewsEmpty,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    l10n.reviewsEmptyHint,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5.sp, color: secondary),
                  ),
                ],
              ),
            )
          else
            for (var i = 0; i < _reviews.length; i++) ...[
              _ReviewTile(
                review: _reviews[i],
                textColor: textColor,
                secondary: secondary,
                isDark: isDark,
              ),
              if (i < _reviews.length - 1)
                Divider(height: 1, color: secondary.withValues(alpha: 0.12)),
            ],
          if (_hasMore) ...[
            SizedBox(height: 12.h),
            Center(
              child: _loadingMore
                  ? Padding(
                      padding: EdgeInsets.all(8.r),
                      child: SizedBox(
                        width: 24.r,
                        height: 24.r,
                        child: const CircularProgressIndicator(
                          strokeWidth: 2.5,
                        ),
                      ),
                    )
                  : OutlinedButton(
                      onPressed: _loadMore,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(color: AppColors.primary),
                        minimumSize: Size(180.w, 44.h),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        _moreFailed ? l10n.retry : l10n.reviewsLoadMore,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.summary,
    required this.fallbackRating,
    required this.textColor,
    required this.secondary,
    required this.isDark,
  });

  final RestaurantReviewsPage summary;
  final double fallbackRating;
  final Color textColor;
  final Color secondary;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rating = summary.rating > 0 ? summary.rating : fallbackRating;
    final rated = rating > 0;
    final total = summary.total;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 96.w,
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                decoration: BoxDecoration(
                  color: rated ? reviewRatingColor(rating) : AppColors.primary,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          rated
                              ? rating.toStringAsFixed(1)
                              : l10n.restaurantMenuNew,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 24.sp,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: 3.w),
                    Icon(Icons.star_rounded, color: Colors.white, size: 20.sp),
                  ],
                ),
              ),
              SizedBox(height: 6.h),
              Text(
                total > 0
                    ? l10n.reviewsRatingsCount(total)
                    : l10n.reviewsNoRatingsYet,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11.5.sp, color: secondary),
              ),
            ],
          ),
        ),
        SizedBox(width: 16.w),
        Expanded(
          child: Column(
            children: [
              for (var star = 5; star >= 1; star--)
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 2.5.h),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 12.w,
                        child: Text(
                          '$star',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.star_rounded,
                        size: 13.sp,
                        color: const Color(0xFFF5A623),
                      ),
                      SizedBox(width: 6.w),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4.r),
                          child: LinearProgressIndicator(
                            minHeight: 7.h,
                            value: total > 0
                                ? (summary.breakdown[star] ?? 0) / total
                                : 0,
                            backgroundColor: isDark
                                ? Colors.white.withValues(alpha: 0.1)
                                : const Color(0xFFEDEDED),
                            valueColor: AlwaysStoppedAnimation(
                              reviewRatingColor(star.toDouble()),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      SizedBox(
                        width: 28.w,
                        child: Text(
                          '${summary.breakdown[star] ?? 0}',
                          textAlign: TextAlign.end,
                          style: TextStyle(fontSize: 12.sp, color: secondary),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({
    required this.review,
    required this.textColor,
    required this.secondary,
    required this.isDark,
  });

  final RestaurantReview review;
  final Color textColor;
  final Color secondary;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = review.ratedAt == null
        ? ''
        : DateFormat('d MMM y', locale).format(review.ratedAt!.toLocal());
    final initial = review.userName.trim().isEmpty
        ? '?'
        : review.userName.trim().characters.first.toUpperCase();
    final chip = reviewRatingColor(review.rating);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 14.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18.r,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                child: Text(
                  initial,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 15.sp,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.userName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.sp,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    if (date.isNotEmpty)
                      Text(
                        date,
                        style: TextStyle(fontSize: 11.5.sp, color: secondary),
                      ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: chip,
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      review.rating == review.rating.roundToDouble()
                          ? review.rating.toStringAsFixed(0)
                          : review.rating.toStringAsFixed(1),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.5.sp,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 2.w),
                    Icon(Icons.star_rounded, color: Colors.white, size: 13.sp),
                  ],
                ),
              ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            SizedBox(height: 8.h),
            Text(
              review.comment,
              style: TextStyle(
                fontSize: 13.5.sp,
                height: 1.4,
                color: isDark ? Colors.white70 : const Color(0xFF3A3A3A),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StateMessage extends StatelessWidget {
  const _StateMessage({
    required this.controller,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.textColor,
    required this.secondary,
    this.action,
  });

  final ScrollController controller;
  final IconData icon;
  final String title;
  final String subtitle;
  final Color textColor;
  final Color secondary;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(24.w, 48.h, 24.w, 24.h),
      children: [
        Icon(icon, size: 52.sp, color: secondary.withValues(alpha: 0.6)),
        SizedBox(height: 12.h),
        Text(
          title,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 16.sp,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.sp, color: secondary),
        ),
        if (action != null) ...[SizedBox(height: 16.h), Center(child: action!)],
      ],
    );
  }
}
