import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/result.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../../core/utils/responsive.dart';
import '../../../main/presentation/screens/main_screen.dart';
import '../../../wallet/data/wallet_repository.dart';

const _monthAbbr = [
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

const _statusOptions = ['ALL TRIPS', 'Completed', 'Pending', 'Cancelled'];

/// Whether a `GET /trip-history` trip was delivered — the backend labels each
/// trip `Completed`, `Pending` or `Cancelled`.
bool isCompletedTrip(Map<String, dynamic> trip) {
  final status = (trip['status'] ?? '').toString().trim().toLowerCase();
  return status == 'completed' || status == 'delivered';
}

/// A section title in the trip list ("Accepted orders (3)").
class _SectionHeader {
  const _SectionHeader(this.title, this.count, this.color);
  final String title;
  final int count;
  final Color color;
}

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  int _selectedTabIndex = 0;
  DateTime _selectedDate = DateTime.now();
  String _statusFilter = 'ALL TRIPS';

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _trips = const [];

  @override
  void initState() {
    super.initState();
    _loadTrips();
  }

  String get _period => switch (_selectedTabIndex) {
    1 => 'weekly',
    2 => 'monthly',
    _ => 'daily',
  };

  String _dateParam(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _dateLabel() {
    final formatted =
        '${_monthAbbr[_selectedDate.month - 1]} ${_selectedDate.day}';
    if (_selectedTabIndex == 2) {
      return '${_monthAbbr[_selectedDate.month - 1]} ${_selectedDate.year}';
    }
    return _isSameDay(_selectedDate, DateTime.now())
        ? 'Today: $formatted'
        : formatted;
  }

  /// Tolerates numbers sent as strings — a bare `as num` threw on those.
  num _num(Object? v) =>
      v is num ? v : (num.tryParse(v?.toString() ?? '') ?? 0);

  num _tripEarning(Map<String, dynamic> t) =>
      _num(t['deliveryEarning'] ?? t['earningAmount'] ?? t['amount']);

  /// Customer tip on this trip — already part of [_tripEarning].
  num _tripTip(Map<String, dynamic> t) {
    final v = t['tipAmount'] ?? t['tip'];
    return _num(v);
  }

  num _tripTotal(Map<String, dynamic> t) =>
      _num(t['totalAmount'] ?? t['orderTotal']);

  // The backend sends restaurantName: '' when the restaurant is gone.
  String _tripRestaurant(Map<String, dynamic> t) {
    final name = (t['restaurantName'] ?? t['restaurant'] ?? '')
        .toString()
        .trim();
    return name.isEmpty ? 'Restaurant' : name;
  }

  String _tripStatus(Map<String, dynamic> t) => (t['status'] ?? '').toString();

  bool _isCancelledTrip(Map<String, dynamic> t) =>
      _tripStatus(t).toLowerCase().contains('cancel');

  /// Accepted orders (completed or still pending) first, cancelled ones in
  /// their own section below.
  List<Object> _groupTrips(List<Map<String, dynamic>> trips) {
    final accepted = trips.where((t) => !_isCancelledTrip(t)).toList();
    final cancelled = trips.where(_isCancelledTrip).toList();
    return [
      if (accepted.isNotEmpty) ...[
        _SectionHeader(
          'Accepted orders',
          accepted.length,
          const Color(0xFF1EBE5D),
        ),
        ...accepted,
      ],
      if (cancelled.isNotEmpty) ...[
        _SectionHeader(
          'Cancelled orders',
          cancelled.length,
          StatusColors.error,
        ),
        ...cancelled,
      ],
    ];
  }

  List<Object> _rowsCache = const [];
  List<Map<String, dynamic>>? _rowsSource;

  /// [_trips] grouped into sections; recomputed only when the trips change.
  List<Object> get _rows {
    if (!identical(_rowsSource, _trips)) {
      _rowsSource = _trips;
      _rowsCache = _groupTrips(_trips);
    }
    return _rowsCache;
  }

  String _tripOrderId(Map<String, dynamic> t) =>
      (t['orderId'] ?? t['id'] ?? t['_id'] ?? '').toString();

  /// Trip time, formatted in the DEVICE's timezone.
  String _tripTime(Map<String, dynamic> t) {
    final iso = (t['date'] ?? t['deliveredAt'] ?? t['createdAt'])?.toString();
    final dt = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (dt != null) {
      final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
      final minute = dt.minute.toString().padLeft(2, '0');
      return '${hour.toString().padLeft(2, '0')}:$minute ${dt.hour >= 12 ? 'PM' : 'AM'}';
    }
    // Older payloads with no usable timestamp still have the server's string.
    return (t['time'] ?? '').toString();
  }

  // Tab / date / status changes can overlap; only the latest response lands.
  int _loadSeq = 0;

  Future<void> _loadTrips() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    final repo = ref.read(walletRepositoryProvider);
    final result = await repo.getTripHistory(
      period: _period,
      date: _dateParam(_selectedDate),
      status: _statusFilter == 'ALL TRIPS' ? null : _statusFilter,
      limit: 200,
    );
    if (!mounted || seq != _loadSeq) return;
    result.when(
      success: (data) {
        final trips = (data['trips'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .toList();
        setState(() {
          _trips = trips;
          _loading = false;
        });
      },
      failure: (e) => setState(() {
        _error = e.message;
        _loading = false;
      }),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = picked);
    _loadTrips();
  }

  Future<void> _pickStatus() async {
    final theme = Theme.of(context);
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => SafeArea(
        // Scrolls in landscape, where the sheet is capped well below 5 rows.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(height: 12.h),
              for (final option in _statusOptions)
                ListTile(
                  title: Text(
                    option == 'ALL TRIPS' ? 'All' : option,
                    style: TextStyle(
                      fontWeight: option == _statusFilter
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                  trailing: option == _statusFilter
                      ? Icon(Icons.check, color: theme.primaryColor)
                      : null,
                  onTap: () => Navigator.of(context).pop(option),
                ),
              SizedBox(height: 8.h),
            ],
          ),
        ),
      ),
    );
    if (picked == null || picked == _statusFilter || !mounted) return;
    setState(() => _statusFilter = picked);
    _loadTrips();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    // Only delivered trips have been earned.
    final earnedTrips = _trips.where(isCompletedTrip);
    final totalEarnings = earnedTrips.fold<num>(
      0,
      (sum, t) => sum + _tripEarning(t),
    );
    final totalTips = earnedTrips.fold<num>(0, (sum, t) => sum + _tripTip(t));

    // Tablets: keep the list a readable width, centered.
    final hPad = context.centeredHPadding(20.w, maxWidth: 720);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: theme.appBarTheme.iconTheme?.color,
          ),
          onPressed: () => ref.read(mainTabIndexProvider.notifier).setIndex(0),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TRIP HISTORY',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18.sp),
            ),
            Text(
              'YOUR MILESTONES',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 10.sp,
                color: Colors.grey,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
        centerTitle: false,
        actions: [
          Container(
            margin: EdgeInsets.only(right: 16.w),
            padding: EdgeInsets.all(8.r),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
            ),
            child: Icon(
              Icons.card_giftcard,
              color: theme.primaryColor,
              size: 20.sp,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Custom Tab Bar
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 16.h),
            child: Row(
              children: [
                _buildTab('DAILY', 0, isDarkMode),
                _buildTab('WEEKLY', 1, isDarkMode),
                _buildTab('MONTHLY', 2, isDarkMode),
              ],
            ),
          ),

          // Filters
          Padding(
            padding: EdgeInsets.symmetric(horizontal: hPad),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: _buildFilterDropdown(
                    icon: Icons.calendar_today_outlined,
                    label: _dateLabel(),
                    isDarkMode: isDarkMode,
                    onTap: _pickDate,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  flex: 2,
                  child: _buildFilterDropdown(
                    icon: Icons.filter_alt_outlined,
                    label: _statusFilter == 'ALL TRIPS' ? 'All' : _statusFilter,
                    isDarkMode: isDarkMode,
                    onTap: _pickStatus,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 20.h),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                SoundService.playRefresh();
                await _loadTrips();
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  left: hPad,
                  right: hPad,
                  bottom: 120.h + MediaQuery.paddingOf(context).bottom,
                ),
                itemCount:
                    1 +
                    (_loading || _error != null || _trips.isEmpty
                        ? 1
                        : _rows.length),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Column(
                      children: [
                        // Earnings Summary Card
                        Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 24.h),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surface,
                            borderRadius: BorderRadius.circular(24.r),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'EARNINGS',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12.sp,
                                  color: theme.primaryColor,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              SizedBox(height: 12.h),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '₹',
                                      style: TextStyle(
                                        fontSize: 24.sp,
                                        fontWeight: FontWeight.w900,
                                        color: isDarkMode
                                            ? Colors.white
                                            : const Color(0xFF101828),
                                      ),
                                    ),
                                    Text(
                                      // Not loaded: unknown, not ₹0.
                                      _loading || _error != null
                                          ? '—'
                                          : totalEarnings.toStringAsFixed(0),
                                      style: TextStyle(
                                        fontSize: 40.sp,
                                        fontWeight: FontWeight.w900,
                                        color: isDarkMode
                                            ? Colors.white
                                            : const Color(0xFF101828),
                                        height: 1.0,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (totalTips > 0 &&
                                  !_loading &&
                                  _error == null) ...[
                                SizedBox(height: 8.h),
                                Text(
                                  'incl. ₹${totalTips.toStringAsFixed(0)} tips',
                                  style: TextStyle(
                                    color: const Color(0xFF1EBE5D),
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.sp,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(height: 16.h),
                      ],
                    );
                  }

                  if (_loading) {
                    return Padding(
                      padding: EdgeInsets.only(top: 60.h),
                      child: const Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (_error != null) {
                    return _buildErrorCard(theme, isDarkMode);
                  }
                  if (_trips.isEmpty) {
                    return _buildEmptyState(theme, isDarkMode);
                  }
                  final row = _rows[index - 1];
                  if (row is _SectionHeader) {
                    return _buildSectionHeader(row, isDarkMode);
                  }
                  final trip = row as Map<String, dynamic>;
                  // Keyed by the row itself: unique even if the server lists an
                  // order twice, where an id key would clash.
                  return KeyedSubtree(
                    key: ObjectKey(trip),
                    child: _buildTripCard(trip, theme, isDarkMode),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(ThemeData theme, bool isDarkMode) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 40.h, horizontal: 20.w),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, color: Colors.grey[400], size: 40.sp),
          SizedBox(height: 16.h),
          Text(
            _error ?? 'Something went wrong',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
          SizedBox(height: 16.h),
          TextButton(onPressed: _loadTrips, child: const Text('Retry')),
        ],
      ),
    );
  }

  Widget _buildEmptyState(ThemeData theme, bool isDarkMode) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(vertical: 60.h, horizontal: 20.w),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(24.r),
      ),
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.all(20.r),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.grey[850] : const Color(0xFFF8F9FA),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.access_time,
              color: Colors.grey[400],
              size: 40.sp,
            ),
          ),
          SizedBox(height: 24.h),
          Text(
            'No Trips Yet',
            style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18.sp),
          ),
          SizedBox(height: 8.h),
          Text(
            "You haven't made any deliveries in this period.",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 14.sp),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(_SectionHeader h, bool isDarkMode) {
    return Padding(
      padding: EdgeInsets.only(top: 8.h, bottom: 10.h),
      child: Row(
        children: [
          Container(
            width: 10.r,
            height: 10.r,
            decoration: BoxDecoration(color: h.color, shape: BoxShape.circle),
          ),
          SizedBox(width: 8.w),
          Flexible(
            child: Text(
              h.title.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.sp,
                letterSpacing: 0.8,
                color: isDarkMode ? Colors.white : const Color(0xFF101828),
              ),
            ),
          ),
          SizedBox(width: 8.w),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
            decoration: BoxDecoration(
              color: h.color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Text(
              '${h.count}',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12.sp,
                color: h.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTripCard(
    Map<String, dynamic> trip,
    ThemeData theme,
    bool isDarkMode,
  ) {
    final status = _tripStatus(trip);
    final statusColor = switch (status.toLowerCase()) {
      'completed' || 'delivered' => StatusColors.success,
      'cancelled' => StatusColors.error,
      _ => StatusColors.pending,
    };
    final statusIcon = switch (status.toLowerCase()) {
      'completed' => Icons.check_circle_rounded,
      'cancelled' => Icons.cancel_rounded,
      _ => Icons.schedule_rounded,
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/trip-details', extra: trip),
        borderRadius: BorderRadius.circular(20.r),
        child: Container(
          margin: EdgeInsets.only(bottom: 12.h),
          padding: EdgeInsets.all(16.r),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(20.r),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40.r,
                height: 40.r,
                margin: EdgeInsets.only(top: 2.h),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(statusIcon, color: statusColor, size: 20.sp),
              ),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _tripRestaurant(trip),
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 15.sp,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 10.w,
                            vertical: 4.h,
                          ),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                          child: Text(
                            status.isEmpty ? '—' : status,
                            style: TextStyle(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11.sp,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    // Wrap: a long order code + time drops to a second line on
                    // narrow screens instead of overflowing.
                    Wrap(
                      children: [
                        if (_tripOrderId(trip).isNotEmpty)
                          Text(
                            '#${_tripOrderId(trip)}',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 12.sp,
                            ),
                          ),
                        if (_tripOrderId(trip).isNotEmpty &&
                            _tripTime(trip).isNotEmpty)
                          Text(
                            '  ·  ',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 12.sp,
                            ),
                          ),
                        if (_tripTime(trip).isNotEmpty)
                          Text(
                            _tripTime(trip),
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 12.sp,
                            ),
                          ),
                      ],
                    ),
                    SizedBox(height: 12.h),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            'Order ₹${_tripTotal(trip).toStringAsFixed(0)}',
                            style: TextStyle(
                              color: Colors.grey,
                              fontSize: 13.sp,
                            ),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '+₹${_tripEarning(trip).toStringAsFixed(0)}',
                              style: TextStyle(
                                color: const Color(0xFF1EBE5D),
                                fontWeight: FontWeight.w900,
                                fontSize: 15.sp,
                              ),
                            ),
                            if (_tripTip(trip) > 0)
                              Text(
                                'incl. ₹${_tripTip(trip).toStringAsFixed(0)} tip',
                                style: TextStyle(
                                  color: const Color(0xFF1EBE5D),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11.sp,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(width: 4.w),
              Icon(
                Icons.chevron_right_rounded,
                color: Colors.grey[400],
                size: 20.sp,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab(String label, int index, bool isDarkMode) {
    bool isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (_selectedTabIndex == index) return;
          setState(() {
            _selectedTabIndex = index;
          });
          _loadTrips();
        },
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 12.h),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDarkMode ? Colors.grey[800] : Colors.white)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(30.r),
            border: Border.all(
              color: isSelected ? Colors.transparent : Colors.transparent,
            ),
            boxShadow: isSelected && !isDarkMode
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12.sp,
                color: isSelected
                    ? (isDarkMode ? Colors.white : Colors.black)
                    : Colors.grey,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterDropdown({
    required IconData icon,
    required String label,
    required bool isDarkMode,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
        decoration: BoxDecoration(
          color: isDarkMode ? Colors.grey[900] : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.grey, size: 18.sp),
            SizedBox(width: 8.w),
            Expanded(
              child: Text(
                label,
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.sp),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.keyboard_arrow_down, color: Colors.grey, size: 20.sp),
          ],
        ),
      ),
    );
  }
}
