import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/result.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/utils/responsive.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../orders/application/delivery_timing_store.dart';
import '../../../orders/data/orders_repository.dart';
import '../../data/notifications_repository.dart';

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

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = const [];
  int _unreadCount = 0;
  bool _clearing = false;

  // Paging: the inbox endpoint takes page/limit.
  static const _pageSize = 50;
  int _page = 1;
  bool _hasMore = false;
  bool _loadingMore = false;
  // A refresh while a page is loading must not let the older answer land.
  int _loadSeq = 0;

  static String? _idOf(Map<String, dynamic> item) =>
      (item['_id'] ?? item['id'])?.toString();

  // "Delivered in N mins" per completed-order notification, keyed by the
  // notification id.
  final Map<String, String?> _durations = {};

  static final _completedTitle = RegExp(
    r'delivered|completed|payment collected',
    caseSensitive: false,
  );

  /// Whether this notification is the rider's "order completed" one.
  static bool _isCompleted(Map<String, dynamic> item) {
    final data = _dataOf(item);
    if (data['type']?.toString() == 'order_completed') return true;
    final title = '${item['title'] ?? ''}';
    return _completedTitle.hasMatch(title) &&
        !RegExp(r'cancel|reject|fail', caseSensitive: false).hasMatch(title);
  }

  /// Order ids this notification can be matched by (Mongo id, order code).
  static List<String> _orderKeys(Map<String, dynamic> item) {
    final data = _dataOf(item);
    final ref = _orderRef.firstMatch('${item['title']} ${item['message']}');
    return {
          data['orderMongoId'],
          data['orderId'],
          data['orderCode'],
          data['orderNumber'],
          ref?.group(1),
        }
        .map((e) => e?.toString().trim() ?? '')
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _ensureDuration(Map<String, dynamic> item) async {
    final id = _idOf(item);
    if (id == null || _durations.containsKey(id) || !_isCompleted(item)) {
      return;
    }
    _durations[id] = null;
    final keys = _orderKeys(item);
    if (keys.isEmpty) return;
    final end = _timeOf(item);
    var mins = await DeliveryTimingStore.minutesFor(keys, deliveredAt: end);
    if (mins == null) {
      final repo = ref.read(ordersRepositoryProvider);
      for (final key in keys) {
        final res = await repo.getOrderDetails(key);
        final accepted = res.when(
          success: (o) => o.acceptedAt,
          failure: (_) => null,
        );
        if (accepted != null) {
          mins = await DeliveryTimingStore.minutesFor(
            const [],
            serverAcceptedAt: accepted,
            deliveredAt: end,
          );
          break;
        }
      }
    }
    if (!mounted || mins == null) return;
    setState(() => _durations[id] = DeliveryTimingStore.label(mins!));
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final seq = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ref
        .read(notificationsRepositoryProvider)
        .getInbox(limit: _pageSize);
    if (!mounted || seq != _loadSeq) return;
    result.when(
      success: (data) {
        final items = (data['items'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .toList();
        setState(() {
          _items = items;
          _unreadCount = (data['unreadCount'] as num?)?.toInt() ?? 0;
          _loading = false;
          _page = 1;
          _hasMore = items.length >= _pageSize;
          _loadingMore = false;
        });
      },
      failure: (e) => setState(() {
        _error = e.message;
        _loading = false;
      }),
    );
  }

  /// Next inbox page, appended.
  Future<void> _loadMore() async {
    if (!_hasMore || _loadingMore || _loading) return;
    _loadingMore = true;
    final seq = _loadSeq;
    final result = await ref
        .read(notificationsRepositoryProvider)
        .getInbox(page: _page + 1, limit: _pageSize);
    if (!mounted || seq != _loadSeq) return;
    result.when(
      success: (data) {
        final page = (data['items'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .toList();
        final known = {for (final i in _items) _idOf(i)};
        final fresh = page.where((i) {
          final id = _idOf(i);
          return id == null || known.add(id);
        }).toList();
        setState(() {
          _loadingMore = false;
          if (fresh.isEmpty) {
            _hasMore = false;
            return;
          }
          _items = [..._items, ...fresh];
          _page++;
          _hasMore = page.length >= _pageSize;
        });
      },
      failure: (_) => setState(() {
        // Stop asking; pull-to-refresh starts paging over.
        _loadingMore = false;
        _hasMore = false;
      }),
    );
  }

  Future<void> _markRead(Map<String, dynamic> item) async {
    if (item['isRead'] == true) return;
    final id = (item['_id'] ?? item['id'])?.toString();
    if (id == null) return;
    final result = await ref.read(notificationsRepositoryProvider).markRead(id);
    if (!mounted) return;
    result.when(
      success: (_) => setState(() {
        item['isRead'] = true;
        if (_unreadCount > 0) _unreadCount--;
      }),
      failure: (_) {},
    );
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        scrollable: true,
        title: const Text('Clear All Notifications'),
        content: const Text('This will remove all notifications. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Clear',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || _clearing || !mounted) return;
    setState(() => _clearing = true);
    final result = await ref.read(notificationsRepositoryProvider).deleteAll();
    if (!mounted) return;
    setState(() => _clearing = false);
    result.when(
      success: (_) => setState(() {
        _items = const [];
        _unreadCount = 0;
        _hasMore = false;
      }),
      failure: (e) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.message))),
    );
  }

  static final _objectId = RegExp(r'^[0-9a-fA-F]{24}$');

  /// When the notification was created.
  static DateTime? _timeOf(Map<String, dynamic> item) {
    for (final key in const ['createdAt', 'updatedAt']) {
      final dt = DateTime.tryParse('${item[key] ?? ''}');
      if (dt != null) return dt.toLocal();
    }
    final id = _idOf(item) ?? '';
    if (_objectId.hasMatch(id)) {
      final seconds = int.parse(id.substring(0, 8), radix: 16);
      return DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
    }
    return null;
  }

  static String _clock(DateTime dt) {
    var hour = dt.hour % 12;
    if (hour == 0) hour = 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  static String _date(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')} ${_monthAbbr[dt.month - 1]}';

  /// "Just now", "12 min ago", "Today, 06:43 PM", "Yesterday, 06:43 PM", else
  /// "05 Dec, 06:43 PM".
  static String _cardTime(DateTime? dt) {
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1 && !diff.isNegative) return 'Just now';
    if (diff.inMinutes < 60 && !diff.isNegative) {
      return '${diff.inMinutes} min ago';
    }
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    if (day == today) return 'Today, ${_clock(dt)}';
    if (day == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${_clock(dt)}';
    }
    return '${_date(dt)}, ${_clock(dt)}';
  }

  /// The push payload the backend keeps with the inbox row.
  static Map<String, dynamic> _dataOf(Map<String, dynamic> item) {
    final meta = item['metadata'];
    if (meta is! Map) return const {};
    final data = meta['data'];
    return Map<String, dynamic>.from(data is Map ? data : meta);
  }

  /// Icon and colour by what the notification is about.
  static (IconData, Color) _visualFor(Map<String, dynamic> item) {
    final data = _dataOf(item);
    final text = [
      item['title'],
      item['message'],
      item['category'],
      item['source'],
      data['type'],
    ].map((e) => '${e ?? ''}').join(' ').toLowerCase();
    bool has(String pattern) => RegExp(pattern).hasMatch(text);
    if (has(r'cancel|reject|declin|fail')) {
      return (Icons.cancel_rounded, StatusColors.error);
    }
    if (has(
      r'earn|payment|cash|payout|withdraw|credit|wallet|bonus|tip|deposit|settle',
    )) {
      return (Icons.account_balance_wallet_rounded, StatusColors.success);
    }
    if (has(r'ready|pickup|pick up|picked')) {
      return (Icons.shopping_bag_rounded, const Color(0xFFF59E0B));
    }
    if (has(r'deliver|complet')) {
      return (Icons.check_circle_rounded, StatusColors.success);
    }
    if (has(r'order|assign|trip|ride')) {
      return (Icons.delivery_dining_rounded, const Color(0xFFE53935));
    }
    if (has(r'approv|verif|document|licen|kyc')) {
      return (Icons.verified_rounded, const Color(0xFF2563EB));
    }
    if (has(r'admin|broadcast|announce|offer|update')) {
      return (Icons.campaign_rounded, const Color(0xFF7C3AED));
    }
    return (Icons.info_rounded, const Color(0xFF2563EB));
  }

  static final _orderRef = RegExp(r'#\s?([A-Z0-9][A-Z0-9-]{3,})');
  static final _amountRef = RegExp(r'₹\s?([\d,]+(?:\.\d+)?)');

  /// Tap: the whole notification with its date, time, order and amount.
  void _showDetails(Map<String, dynamic> item) {
    final title = '${item['title'] ?? ''}'.trim();
    final message = '${item['message'] ?? ''}'.trim();
    final data = _dataOf(item);
    final when = _timeOf(item);
    final (icon, color) = _visualFor(item);
    final order =
        '${data['orderCode'] ?? data['orderNumber'] ?? data['orderId'] ?? ''}'
            .trim();
    final orderText = order.isNotEmpty
        ? (order.startsWith('#') ? order : '#$order')
        : (_orderRef.firstMatch('$title $message') != null
              ? '#${_orderRef.firstMatch('$title $message')!.group(1)}'
              : '');
    final amountRaw = '${data['amount'] ?? data['earning'] ?? ''}'.trim();
    final amountText = amountRaw.isNotEmpty
        ? '₹$amountRaw'
        : (_amountRef.firstMatch(message) != null
              ? '₹${_amountRef.firstMatch(message)!.group(1)}'
              : '');
    final kind = '${item['category'] ?? item['source'] ?? data['type'] ?? ''}'
        .replaceAll('_', ' ')
        .trim();
    final duration = _durations[_idOf(item)];
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (sheetContext) {
        final textColor =
            Theme.of(sheetContext).textTheme.bodyLarge?.color ?? Colors.black;
        Widget row(IconData i, String label, String value) => Padding(
          padding: EdgeInsets.only(bottom: 10.h),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(i, size: 18.sp, color: Colors.grey[500]),
              SizedBox(width: 10.w),
              SizedBox(
                width: 72.w,
                child: Text(
                  label,
                  style: TextStyle(fontSize: 13.sp, color: Colors.grey[600]),
                ),
              ),
              Expanded(
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 13.sp,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        );
        return SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20.w, 12.h, 20.w, 16.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Container(
                      width: 48.r,
                      height: 48.r,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: color, size: 26.sp),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.bold,
                          color: _earningTitle.hasMatch(title)
                              ? StatusColors.success
                              : textColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if (message.isNotEmpty) ...[
                  SizedBox(height: 14.h),
                  Text(
                    message,
                    style: TextStyle(
                      fontSize: 14.sp,
                      height: 1.45,
                      color: Colors.grey[700],
                    ),
                  ),
                ],
                SizedBox(height: 16.h),
                Divider(height: 1, color: Colors.grey[300]),
                SizedBox(height: 14.h),
                if (when != null) ...[
                  row(
                    Icons.calendar_today_rounded,
                    'Date',
                    '${_date(when)} ${when.year}',
                  ),
                  row(
                    Icons.access_time_rounded,
                    'Time',
                    '${_clock(when)}  (${_cardTime(when)})',
                  ),
                ],
                if (orderText.isNotEmpty)
                  row(Icons.receipt_long_rounded, 'Order', orderText),
                if (duration != null)
                  row(
                    Icons.timer_outlined,
                    'Delivery',
                    duration.replaceFirst('Delivered in ', ''),
                  ),
                if (amountText.isNotEmpty)
                  row(Icons.currency_rupee_rounded, 'Amount', amountText),
                if (kind.isNotEmpty)
                  row(
                    Icons.label_outline_rounded,
                    'Type',
                    kind[0].toUpperCase() + kind.substring(1).toLowerCase(),
                  ),
                SizedBox(height: 8.h),
                SizedBox(
                  width: double.infinity,
                  height: 46.h,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.r),
                      ),
                    ),
                    child: Text(
                      'Close',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final textColor = isDarkMode ? Colors.white : const Color(0xFF1E1E1E);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/main'),
        ),
        title: Row(
          children: [
            Flexible(
              child: Text(
                'Notifications',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textColor,
                  fontSize: 20.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (_unreadCount > 0) ...[
              SizedBox(width: 8.w),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  '$_unreadCount',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: _clearing ? null : _clearAll,
              child: Text(
                'Clear All',
                style: TextStyle(
                  color: Colors.red[400],
                  fontSize: 14.sp,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          SizedBox(width: 8.w),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          SoundService.playRefresh();
          await _load();
        },
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
            ? _buildErrorState()
            : _items.isEmpty
            ? _buildEmptyState(theme, textColor)
            : ListView.builder(
                padding: EdgeInsets.symmetric(
                  horizontal: context.centeredHPadding(20.w, maxWidth: 720),
                  vertical: 20.h,
                ),
                itemCount: _items.length + (_hasMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= _items.length - 5) _loadMore();
                  if (index >= _items.length) {
                    return Padding(
                      key: const ValueKey('notifications_more'),
                      padding: EdgeInsets.symmetric(vertical: 12.h),
                      child: const Center(
                        child: SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }
                  final item = _items[index];
                  _ensureDuration(item);
                  return Padding(
                    key: ObjectKey(item),
                    padding: EdgeInsets.only(bottom: 16.h),
                    child: GestureDetector(
                      onTap: () {
                        _markRead(item);
                        _showDetails(item);
                      },
                      child: _buildNotificationCard(
                        theme,
                        title: (item['title'] ?? '').toString(),
                        subtitle: (item['message'] ?? '').toString(),
                        time: _cardTime(_timeOf(item)),
                        visual: _visualFor(item),
                        duration: _durations[_idOf(item)],
                        isUnread: item['isRead'] != true,
                        textColor: textColor,
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }

  Widget _buildErrorState() {
    return ListView(
      padding: EdgeInsets.all(20.w),
      children: [
        SizedBox(height: 100.h),
        Icon(Icons.error_outline, color: Colors.grey[400], size: 40.sp),
        SizedBox(height: 16.h),
        Text(
          _error ?? 'Something went wrong',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey, fontSize: 14.sp),
        ),
        SizedBox(height: 16.h),
        Center(
          child: TextButton(onPressed: _load, child: const Text('Retry')),
        ),
      ],
    );
  }

  Widget _buildEmptyState(ThemeData theme, Color textColor) {
    return ListView(
      padding: EdgeInsets.all(20.w),
      children: [
        SizedBox(height: 100.h),
        Icon(Icons.notifications_none, color: Colors.grey[400], size: 48.sp),
        SizedBox(height: 16.h),
        Text(
          'No notifications yet',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16.sp,
            color: textColor,
          ),
        ),
      ],
    );
  }

  static final _earningTitle = RegExp(
    r'earn|credited|payment collected|payout|withdrawal (approved|paid|processed)|bonus|incentive|tip',
    caseSensitive: false,
  );

  Widget _buildNotificationCard(
    ThemeData theme, {
    required String title,
    required String subtitle,
    required String time,
    required (IconData, Color) visual,
    String? duration,
    required bool isUnread,
    required Color textColor,
  }) {
    final (icon, iconColor) = visual;
    return Container(
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isUnread
            ? theme.primaryColor.withValues(alpha: 0.05)
            : theme.cardColor,
        borderRadius: BorderRadius.circular(20.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 20,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isUnread) ...[
            Container(
              margin: EdgeInsets.only(top: 6.h),
              width: 8.r,
              height: 8.r,
              decoration: BoxDecoration(
                color: theme.primaryColor,
                shape: BoxShape.circle,
              ),
            ),
            SizedBox(width: 12.w),
          ] else ...[
            SizedBox(width: 20.w),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    // Money notifications (earnings, payment collected,
                    // payouts) stand out in green.
                    color: _earningTitle.hasMatch(title)
                        ? StatusColors.success
                        : textColor,
                  ),
                ),
                SizedBox(height: 4.h),
                Text(
                  subtitle,
                  // Preview; the full text opens on tap.
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14.sp, color: Colors.grey[600]),
                ),
                SizedBox(height: 12.h),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 14.sp,
                      color: Colors.grey[400],
                    ),
                    SizedBox(width: 6.w),
                    Flexible(
                      child: Text(
                        time,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey[500],
                        ),
                      ),
                    ),
                  ],
                ),
                if (duration != null) ...[
                  SizedBox(height: 6.h),
                  // How long the rider took for this order.
                  Row(
                    children: [
                      Icon(
                        Icons.timer_outlined,
                        size: 14.sp,
                        color: StatusColors.success,
                      ),
                      SizedBox(width: 6.w),
                      Flexible(
                        child: Text(
                          duration,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.w700,
                            color: StatusColors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: 10.w),
          // Icon by notification type (order, pickup, payment, ...).
          Container(
            width: 48.r,
            height: 48.r,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 24.sp),
          ),
        ],
      ),
    );
  }
}
