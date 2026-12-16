import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/core/widgets/network_image_viewer.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';
import 'package:food_user_application/features/advertisements/presentation/controllers/advertisement_controller.dart';
import 'package:food_user_application/features/advertisements/presentation/widgets/ad_widgets.dart';

/// One ad (web AdDetailsPage): details, billing, pause/resume, edit, delete and
/// this ad's charges.
class AdvertisementDetailsScreen extends ConsumerStatefulWidget {
  const AdvertisementDetailsScreen({super.key, required this.id, this.initial});

  final String id;

  /// The list's copy, shown while the ad is re-read from the server.
  final AdvertisementModel? initial;

  @override
  ConsumerState<AdvertisementDetailsScreen> createState() =>
      _AdvertisementDetailsScreenState();
}

class _AdvertisementDetailsScreenState
    extends ConsumerState<AdvertisementDetailsScreen> {
  bool _busy = false;

  void _snack(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppColors.error : null,
      ),
    );
  }

  void _reload() {
    ref.invalidate(advertisementDetailProvider(widget.id));
    ref.invalidate(adBillingProvider(widget.id));
  }

  Future<void> _togglePause(AdvertisementModel ad) async {
    setState(() => _busy = true);
    try {
      final updated = await ref
          .read(advertisementControllerProvider.notifier)
          .togglePause(ad.id);
      _reload();
      if (mounted) {
        _snack(
          updated.isPaused ? 'Advertisement paused' : 'Advertisement resumed',
        );
      }
    } catch (e) {
      if (mounted) {
        _snack(apiErrorMessage(e, 'Could not update the ad.'), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(AdvertisementModel ad) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Delete advertisement?'),
        content: Text(
          'This removes ${ad.adsId} from your ads and stops it running. '
          'Charges already booked stay on your statement.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(advertisementControllerProvider.notifier).delete(ad.id);
      if (!mounted) return;
      _snack('Advertisement deleted');
      context.pop();
    } catch (e) {
      if (mounted) {
        _snack(apiErrorMessage(e, 'Could not delete the ad.'), error: true);
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _edit(AdvertisementModel ad) async {
    final saved = await context.push<bool>(
      '/advertisements/${ad.id}/edit',
      extra: ad,
    );
    if (saved == true && mounted) {
      _reload();
      ref.read(advertisementControllerProvider.notifier).refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(advertisementDetailProvider(widget.id));
    final ad = async.value ?? widget.initial;
    final hPad =
        ((MediaQuery.sizeOf(context).width - Breakpoints.formMaxWidth) / 2)
            .clamp(16.0, double.infinity);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        title: Text(
          ad?.adsId ?? 'Advertisement',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: ad == null
          ? (async.hasError
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            apiErrorMessage(
                              async.error!,
                              'Failed to load the advertisement.',
                            ),
                            textAlign: TextAlign.center,
                          ),
                          TextButton(
                            onPressed: _reload,
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  )
                : const Center(child: CircularProgressIndicator()))
          : RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView(
                padding: EdgeInsets.symmetric(
                  horizontal: hPad,
                ).copyWith(top: 8, bottom: 32),
                children: [
                  _image(context, ad),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          ad.title,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      AdStatusChip(ad.status),
                    ],
                  ),
                  if (ad.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(ad.description),
                  ],
                  const SizedBox(height: 12),
                  if (ad.isPending)
                    _note(
                      'Waiting for admin approval. The ad starts running '
                      'once it is approved.',
                      StatusColors.pending,
                    ),
                  if (ad.isRejected)
                    _note(
                      'The admin rejected this ad. Edit it to send it for '
                      'approval again.',
                      StatusColors.failed,
                    ),
                  if (ad.isPaused)
                    _note(
                      'Paused by you — not shown to customers and not '
                      'charged while paused.',
                      Colors.blueGrey,
                    ),
                  _infoCard(context, ad),
                  const SizedBox(height: 16),
                  _actions(ad),
                  const SizedBox(height: 16),
                  AdChargesCard(adId: ad.id, title: 'Charges for this ad'),
                ],
              ),
            ),
    );
  }

  Widget _image(BuildContext context, AdvertisementModel ad) {
    if (ad.imageUrl.isEmpty) return const SizedBox.shrink();
    return GestureDetector(
      onTap: () =>
          showNetworkImageViewer(context, ad.imageUrl, title: ad.title),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: CachedNetworkImage(
            imageUrl: ad.imageUrl,
            fit: BoxFit.cover,
            errorWidget: (_, _, _) => Container(
              color: Colors.grey.withValues(alpha: 0.15),
              child: const Icon(Icons.broken_image_outlined),
            ),
          ),
        ),
      ),
    );
  }

  Widget _note(String text, Color color) {
    final bg = color == StatusColors.pending
        ? StatusColors.pendingBg
        : color.withValues(alpha: 0.08);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _infoCard(BuildContext context, AdvertisementModel ad) {
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label, style: TextStyle(color: secondary)),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    final pct = ad.adCommissionPercentage;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        children: [
          row('Ad type', ad.adsType),
          row('Runs', '${ad.durationStart} → ${ad.durationEnd}'),
          row('Created', ad.adsPlaced),
          row(
            'Ad rate',
            !ad.billable
                ? 'Free'
                : '${pct == pct.roundToDouble() ? pct.toStringAsFixed(0) : pct.toStringAsFixed(2)}% '
                      'of each live day\'s earning',
          ),
          row('Billing', ad.paymentStatus.isEmpty ? '—' : ad.paymentStatus),
          row(
            'Charged',
            '${adMoney(ad.chargedTotal)} over ${ad.chargedDays} '
                'day${ad.chargedDays == 1 ? '' : 's'}',
          ),
          if (ad.chargedOutstanding != 0)
            row('Not yet withdrawn', adMoney(ad.chargedOutstanding)),
          row('Views / clicks', '${ad.impressions} / ${ad.clicks}'),
        ],
      ),
    );
  }

  Widget _actions(AdvertisementModel ad) {
    const compact = EdgeInsets.symmetric(horizontal: 8, vertical: 14);
    return Row(
      children: [
        if (ad.canTogglePause) ...[
          Expanded(
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(padding: compact),
              onPressed: _busy ? null : () => _togglePause(ad),
              icon: Icon(
                ad.lifecycleStatus == 'Paused'
                    ? Icons.play_arrow_rounded
                    : Icons.pause_rounded,
              ),
              label: Text(ad.lifecycleStatus == 'Paused' ? 'Resume' : 'Pause'),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(padding: compact),
            onPressed: _busy ? null : () => _edit(ad),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Edit'),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _busy ? null : () => _delete(ad),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              padding: compact,
            ),
            icon: const Icon(Icons.delete_outline),
            label: const Text('Delete'),
          ),
        ),
      ],
    );
  }
}
