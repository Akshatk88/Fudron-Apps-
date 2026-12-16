import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/result.dart';
import '../../../../core/theme/status_colors.dart';
import '../../../wallet/data/wallet_repository.dart';

const _months = [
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

String _dateLabel(DateTime d) {
  final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
  final m = d.minute.toString().padLeft(2, '0');
  return '${d.day.toString().padLeft(2, '0')} ${_months[d.month - 1]} ${d.year}, '
      '$h:$m ${d.hour < 12 ? 'AM' : 'PM'}';
}

/// Withdrawal requests with their status (web PayoutV2).
class PayoutHistoryScreen extends ConsumerStatefulWidget {
  const PayoutHistoryScreen({super.key});

  @override
  ConsumerState<PayoutHistoryScreen> createState() =>
      _PayoutHistoryScreenState();
}

class _PayoutHistoryScreenState extends ConsumerState<PayoutHistoryScreen> {
  bool _loading = true;
  String? _error;
  List<WithdrawalRecord> _items = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final result = await ref.read(walletRepositoryProvider).getWithdrawals();
    if (!mounted) return;
    result.when(
      success: (items) => setState(() {
        _items = items;
        _loading = false;
      }),
      failure: (e) => setState(() {
        _error = e.message;
        _loading = false;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Withdrawal history')),
      body: RefreshIndicator(onRefresh: _load, child: _body(context)),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading && _items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _items.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: 120.h),
          Center(child: Text(_error!, textAlign: TextAlign.center)),
          SizedBox(height: 12.h),
          Center(
            child: TextButton(onPressed: _load, child: const Text('Retry')),
          ),
        ],
      );
    }
    if (_items.isEmpty) {
      return ListView(
        children: [
          SizedBox(height: 120.h),
          const Center(child: Text('No withdrawal requests yet')),
        ],
      );
    }
    return ListView.separated(
      padding: EdgeInsets.all(16.r),
      itemCount: _items.length,
      separatorBuilder: (_, _) => SizedBox(height: 12.h),
      itemBuilder: (context, i) =>
          _WithdrawalTile(key: ObjectKey(_items[i]), item: _items[i]),
    );
  }
}

class _WithdrawalTile extends StatelessWidget {
  const _WithdrawalTile({super.key, required this.item});

  final WithdrawalRecord item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final statusColor = item.isCompleted
        ? StatusColors.success
        : item.isRejected
        ? StatusColors.error
        : StatusColors.isSuccess(item.status) ||
              StatusColors.isFailure(item.status)
        ? StatusColors.of(item.status)
        : StatusColors.pending;
    final statusLabel = item.isCompleted ? 'Approved' : item.status;
    final date = item.date;
    final processed = item.processedAt;

    return Container(
      padding: EdgeInsets.all(14.r),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '₹${item.amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (date != null) ...[
                  SizedBox(height: 4.h),
                  Text(
                    'Requested ${_dateLabel(date)}',
                    style: TextStyle(fontSize: 12.sp, color: theme.hintColor),
                  ),
                ],
                if (processed != null && !item.isPending) ...[
                  SizedBox(height: 2.h),
                  Text(
                    '${item.isRejected ? 'Rejected' : 'Approved'} ${_dateLabel(processed)}',
                    style: TextStyle(fontSize: 12.sp, color: theme.hintColor),
                  ),
                ],
                if (item.isRejected && item.rejectionReason.isNotEmpty) ...[
                  SizedBox(height: 6.h),
                  Text(
                    'Reason: ${item.rejectionReason}',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: StatusColors.error,
                    ),
                  ),
                ],
                SizedBox(height: 8.h),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 10.w,
                    vertical: 3.h,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: Text(
                    statusLabel.isEmpty ? 'Unknown' : statusLabel,
                    style: TextStyle(
                      fontSize: 11.sp,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (item.hasPaymentProof) ...[
            SizedBox(width: 12.w),
            _ProofThumbnail(
              url: AppConstants.resolveMediaUrl(item.paymentProof),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProofThumbnail extends StatelessWidget {
  const _ProofThumbnail({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showDialog<void>(
        context: context,
        builder: (_) => _ProofViewer(url: url),
      ),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8.r),
            child: CachedNetworkImage(
              imageUrl: url,
              width: 64.r,
              height: 64.r,
              fit: BoxFit.cover,
              memCacheWidth: 200,
              placeholder: (_, _) => SizedBox(
                width: 64.r,
                height: 64.r,
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
              errorWidget: (_, _, _) => SizedBox(
                width: 64.r,
                height: 64.r,
                child: const Icon(Icons.broken_image_outlined),
              ),
            ),
          ),
          SizedBox(height: 4.h),
          Text('Payment proof', style: TextStyle(fontSize: 10.sp)),
        ],
      ),
    );
  }
}

class _ProofViewer extends StatelessWidget {
  const _ProofViewer({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    return Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: Stack(
        children: [
          InteractiveViewer(
            minScale: 1,
            maxScale: 4,
            child: Center(
              child: CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.contain,
                placeholder: (_, _) =>
                    const CircularProgressIndicator(color: Colors.white),
                errorWidget: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: Colors.white54,
                  size: 48,
                ),
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
