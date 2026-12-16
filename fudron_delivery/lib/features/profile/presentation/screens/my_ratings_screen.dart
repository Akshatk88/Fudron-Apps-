import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/error/result.dart';
import '../../../auth/application/auth_controller.dart';
import '../../../auth/application/auth_state.dart';
import '../../../auth/data/auth_repository.dart';
import '../../data/models/rider_rating.dart';
import '../../data/profile_repository.dart';

/// "My Ratings" — the rider's average from customers plus, when the backend
/// serves `GET /food/delivery/ratings`, each individual rating and comment.
class MyRatingsScreen extends ConsumerStatefulWidget {
  const MyRatingsScreen({super.key});

  @override
  ConsumerState<MyRatingsScreen> createState() => _MyRatingsScreenState();
}

class _MyRatingsScreenState extends ConsumerState<MyRatingsScreen> {
  static const _accent = Color.fromARGB(255, 205, 24, 24);
  static const _star = Color(0xFFFFB300);

  double? _average;
  int? _total;
  Map<int, int> _breakdown = const {};
  final List<RiderRating> _items = [];

  bool _loading = true;
  bool _loadingMore = false;
  bool _reviewsSupported = true;
  String? _error;
  int _page = 1;
  int _totalPages = 1;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(authControllerProvider);
    if (auth is AuthAuthenticated) {
      _average = auth.user.rating;
      _total = auth.user.totalRatings;
    }
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final meFuture = ref.read(authRepositoryProvider).getMe();
    final ratingsFuture = ref
        .read(profileRepositoryProvider)
        .getMyRatings(page: 1);
    final me = await meFuture;
    final ratings = await ratingsFuture;
    if (!mounted) return;

    me.when(
      success: (user) {
        _average = user.rating ?? _average;
        _total = user.totalRatings ?? _total;
      },
      failure: (_) {},
    );

    ratings.when(
      success: (page) {
        if (page == null) {
          _reviewsSupported = false;
          _items.clear();
          return;
        }
        _reviewsSupported = true;
        _items
          ..clear()
          ..addAll(page.items);
        _page = 1;
        _totalPages = page.totalPages;
        _breakdown = page.breakdown;
        _average = page.average ?? _average;
        _total = page.total ?? _total;
      },
      failure: (e) => _error = e.message,
    );

    setState(() => _loading = false);
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_reviewsSupported || _page >= _totalPages) return;
    setState(() => _loadingMore = true);
    final result = await ref
        .read(profileRepositoryProvider)
        .getMyRatings(page: _page + 1);
    if (!mounted) return;
    result.when(
      success: (page) {
        if (page != null) {
          _page++;
          _items.addAll(page.items);
          _totalPages = page.totalPages;
        }
      },
      failure: (_) {},
    );
    setState(() => _loadingMore = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1E1E1E);
    final subTextColor = isDark ? Colors.grey[400] : Colors.grey[600];

    return Scaffold(
      backgroundColor: isDark
          ? theme.scaffoldBackgroundColor
          : const Color(0xFFF5F6F8),
      appBar: AppBar(title: const Text('My Ratings'), centerTitle: false),
      body: RefreshIndicator(
        onRefresh: _load,
        child: NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.pixels >= n.metrics.maxScrollExtent - 200) {
              _loadMore();
            }
            return false;
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16.w,
              16.h,
              16.w,
              24.h + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              _summaryCard(theme, textColor, subTextColor),
              SizedBox(height: 20.h),
              Text(
                'Customer feedback',
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.w800,
                  color: textColor,
                ),
              ),
              SizedBox(height: 10.h),
              ..._reviewSection(theme, textColor, subTextColor),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryCard(ThemeData theme, Color textColor, Color? subTextColor) {
    final hasRating = (_average ?? 0) > 0 && (_total ?? 0) > 0;
    final totalForBars = _breakdown.values.fold<int>(0, (sum, v) => sum + v);

    return Container(
      padding: EdgeInsets.all(18.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20.r),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Column(
            children: [
              Text(
                hasRating ? _average!.toStringAsFixed(1) : '—',
                style: TextStyle(
                  fontSize: 40.sp,
                  fontWeight: FontWeight.w900,
                  color: textColor,
                  height: 1,
                ),
              ),
              SizedBox(height: 6.h),
              _stars((_average ?? 0).round(), 16.sp),
              SizedBox(height: 6.h),
              Text(
                hasRating
                    ? '${_total!} rating${_total == 1 ? '' : 's'}'
                    : 'No ratings yet',
                style: TextStyle(fontSize: 12.sp, color: subTextColor),
              ),
            ],
          ),
          SizedBox(width: 20.w),
          Expanded(
            child: totalForBars > 0
                ? Column(
                    children: [
                      for (var star = 5; star >= 1; star--)
                        _breakdownBar(
                          star,
                          _breakdown[star] ?? 0,
                          totalForBars,
                          subTextColor,
                        ),
                    ],
                  )
                : Text(
                    hasRating
                        ? 'Customers rate you after each delivery. Keep it up!'
                        : 'Customers can rate you after each delivery. '
                              'Your average will show here.',
                    style: TextStyle(
                      fontSize: 12.5.sp,
                      color: subTextColor,
                      height: 1.4,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _breakdownBar(int star, int count, int total, Color? subTextColor) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2.h),
      child: Row(
        children: [
          SizedBox(
            width: 14.w,
            child: Text(
              '$star',
              style: TextStyle(fontSize: 11.sp, color: subTextColor),
            ),
          ),
          Icon(Icons.star_rounded, size: 12.sp, color: _star),
          SizedBox(width: 6.w),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4.r),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : count / total,
                minHeight: 6.h,
                backgroundColor: Colors.grey.withValues(alpha: 0.2),
                valueColor: const AlwaysStoppedAnimation(_star),
              ),
            ),
          ),
          SizedBox(width: 6.w),
          SizedBox(
            width: 26.w,
            // Large counts shrink to fit instead of wrapping.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                '$count',
                maxLines: 1,
                textAlign: TextAlign.end,
                style: TextStyle(fontSize: 11.sp, color: subTextColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _reviewSection(
    ThemeData theme,
    Color textColor,
    Color? subTextColor,
  ) {
    if (_loading && _items.isEmpty) {
      return [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40.h),
          child: const Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_error != null && _items.isEmpty) {
      return [
        _emptyState(
          theme,
          subTextColor,
          Icons.wifi_off_rounded,
          'Could not load ratings',
          _error!,
          action: TextButton(onPressed: _load, child: const Text('Retry')),
        ),
      ];
    }
    if (!_reviewsSupported) {
      return [
        _emptyState(
          theme,
          subTextColor,
          Icons.reviews_outlined,
          'Detailed feedback coming soon',
          'Your overall rating above is live. Individual customer comments '
              'will appear here once they are enabled.',
        ),
      ];
    }
    if (_items.isEmpty) {
      return [
        _emptyState(
          theme,
          subTextColor,
          Icons.star_outline_rounded,
          'No feedback yet',
          'When customers rate your deliveries, their feedback shows here.',
        ),
      ];
    }
    return [
      for (final r in _items) _reviewTile(theme, r, textColor, subTextColor),
      if (_loadingMore)
        Padding(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          child: const Center(child: CircularProgressIndicator()),
        ),
    ];
  }

  Widget _reviewTile(
    ThemeData theme,
    RiderRating r,
    Color textColor,
    Color? subTextColor,
  ) {
    final subtitle = [
      if (r.orderNumber != null) '#${r.orderNumber}',
      if (r.restaurantName != null) r.restaurantName!,
      if (r.ratedAt != null) _formatDate(r.ratedAt!),
    ].join(' • ');

    return Container(
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16.r,
                backgroundColor: _accent.withValues(alpha: 0.1),
                child: Text(
                  (r.customerName ?? 'C').characters.first.toUpperCase(),
                  style: TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w800,
                    fontSize: 13.sp,
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.customerName ?? 'Customer',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5.sp,
                        color: textColor,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 11.sp, color: subTextColor),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
              _stars(r.rating, 15.sp),
            ],
          ),
          if (r.comment != null) ...[
            SizedBox(height: 10.h),
            Text(
              r.comment!,
              style: TextStyle(fontSize: 13.sp, color: textColor, height: 1.4),
            ),
          ],
        ],
      ),
    );
  }

  Widget _emptyState(
    ThemeData theme,
    Color? subTextColor,
    IconData icon,
    String title,
    String body, {
    Widget? action,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 28.h),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Column(
        children: [
          Icon(icon, size: 36.sp, color: subTextColor),
          SizedBox(height: 10.h),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.sp),
          ),
          SizedBox(height: 6.h),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5.sp,
              color: subTextColor,
              height: 1.4,
            ),
          ),
          ?action,
        ],
      ),
    );
  }

  Widget _stars(int value, double size) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: i <= value ? _star : Colors.grey.withValues(alpha: 0.5),
        ),
    ],
  );

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _formatDate(DateTime d) =>
      '${d.day} ${_months[d.month - 1]} ${d.year}';
}
