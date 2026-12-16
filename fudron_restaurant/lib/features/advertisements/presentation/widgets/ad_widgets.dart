import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';
import 'package:food_user_application/features/advertisements/presentation/controllers/advertisement_controller.dart';

final _money = NumberFormat('#,##,##0.00', 'en_IN');

/// "₹1,234.50" / "-₹12.00" (web AdChargesLedger money()).
String adMoney(num value) =>
    '${value < 0 ? '-' : ''}₹${_money.format(value.abs())}';

Color _secondary(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
    ? AppColors.textSecondaryDark
    : AppColors.textSecondaryLight;

/// Status pill with the web's colours (AdvertisementsPage getStatusColor).
class AdStatusChip extends StatelessWidget {
  const AdStatusChip(this.status, {super.key});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'Paused' => Colors.blueGrey,
      _ => statusColor(status),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: statusTone(status) != null
            ? statusBgColor(status)
            : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status == 'Approved' ? 'Running' : status,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Totals, today's live estimate and the day-wise charges of `GET
/// /advertisements/billing` — all ads, or one ad with [adId].
class AdChargesCard extends ConsumerWidget {
  const AdChargesCard({super.key, this.adId, this.title = 'Ad charges'});

  final String? adId;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final billingAsync = ref.watch(adBillingProvider(adId));
    final secondary = _secondary(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
        ),
      ),
      child: billingAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.symmetric(vertical: 24),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => Column(
          children: [
            const Text(
              'Could not load ad charges',
              style: TextStyle(color: AppColors.error),
            ),
            TextButton(
              onPressed: () => ref.invalidate(adBillingProvider(adId)),
              child: const Text('Retry'),
            ),
          ],
        ),
        data: (billing) {
          final hasAnything =
              billing.charges.isNotEmpty || billing.todayAds.isNotEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Your ad rate: ${_pct(billing.percentage)}% of that day\'s '
                'earning, per active ad day',
                style: TextStyle(fontSize: 12, color: secondary),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _tile(
                    context,
                    'Total charged',
                    billing.totals.totalCharged,
                    Colors.grey,
                  ),
                  const SizedBox(width: 8),
                  _tile(
                    context,
                    'Deducted, pending',
                    billing.totals.outstanding,
                    StatusColors.pending,
                  ),
                  const SizedBox(width: 8),
                  _tile(
                    context,
                    'Today (live)',
                    billing.todayAccrual,
                    Colors.blue,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (!hasAnything)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    billing.percentage > 0
                        ? 'No ad charges yet. Charges are booked after each '
                              'active ad day ends.'
                        : 'Your ads are currently free of charge.',
                    style: TextStyle(fontSize: 12.5, color: secondary),
                  ),
                )
              else ...[
                for (final a in billing.todayAds) _estimateRow(context, a),
                for (final c in billing.charges) _chargeRow(context, c),
              ],
            ],
          );
        },
      ),
    );
  }

  static String _pct(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  Widget _tile(BuildContext context, String label, double value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              label.toUpperCase(),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                adMoney(value),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rowShell(
    BuildContext context, {
    required String heading,
    required Widget trailing,
    required String detail,
    String? note,
    Color? tint,
  }) {
    final secondary = _secondary(context);
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tint?.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: (tint ?? Theme.of(context).dividerColor).withValues(
            alpha: 0.3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  heading,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
              trailing,
            ],
          ),
          const SizedBox(height: 4),
          Text(detail, style: TextStyle(fontSize: 12, color: secondary)),
          if (note != null) ...[
            const SizedBox(height: 2),
            Text(
              note,
              style: TextStyle(
                fontSize: 11,
                color: secondary.withValues(alpha: 0.8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _estimateRow(BuildContext context, AdCharge a) {
    return _rowShell(
      context,
      heading: '${a.adsId} • Today',
      tint: Colors.blue,
      trailing: const Text(
        'LIVE ESTIMATE',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: Colors.blue,
        ),
      ),
      detail:
          '${adMoney(a.dayEarnings)} × ${_pct(a.percentage)}% = '
          '${adMoney(a.amount)} (final after day ends)',
    );
  }

  Widget _chargeRow(BuildContext context, AdCharge c) {
    final refund = c.amount < 0;
    if (c.isAdjustment) {
      return _rowShell(
        context,
        heading: '${c.day} • ${c.adsId} • Adjustment',
        tint: Colors.green,
        trailing: Text(
          '${refund ? '+ ' : '− '}${adMoney(c.amount.abs())}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: refund ? Colors.green : AppColors.error,
          ),
        ),
        detail:
            '${c.note.isNotEmpty ? c.note : 'Earning changed after billing'}: '
            'earning ${adMoney(c.dayEarnings)} × ${_pct(c.percentage)}% = '
            '${adMoney(c.amount)}',
        note: refund
            ? (c.isSettled
                  ? 'Credited back to you'
                  : 'Added back to your wallet balance')
            : (c.isSettled
                  ? 'Adjusted in a withdrawal'
                  : 'Deducted from your wallet balance'),
      );
    }
    return _rowShell(
      context,
      heading: '${c.day} • ${c.adsId}',
      trailing: Text(
        '− ${adMoney(c.amount)}',
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppColors.error,
        ),
      ),
      detail:
          'Earning ${adMoney(c.dayEarnings)} (${c.ordersCount} orders) × '
          '${_pct(c.percentage)}% = ${adMoney(c.amount)}',
      note: c.amount <= 0
          ? 'No earnings that day — nothing charged'
          : c.isSettled
          ? 'Adjusted in a withdrawal'
          : 'Deducted from your wallet balance',
    );
  }
}
