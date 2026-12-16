import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/core/widgets/app_refresh_indicator.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';
import 'package:food_user_application/features/advertisements/presentation/controllers/advertisement_controller.dart';
import 'package:food_user_application/features/advertisements/presentation/widgets/ad_widgets.dart';

const _filters = ['All', 'Running', 'Pending', 'Paused', 'Rejected', 'Expired'];

/// The restaurant's ads (web AdvertisementsPage): status filter, per-ad
/// billing, pause/resume, edit, delete, plus the ad charges ledger.
class AdvertisementsScreen extends ConsumerStatefulWidget {
  const AdvertisementsScreen({super.key});

  @override
  ConsumerState<AdvertisementsScreen> createState() =>
      _AdvertisementsScreenState();
}

class _AdvertisementsScreenState extends ConsumerState<AdvertisementsScreen> {
  String _filter = 'All';

  static bool _matches(String filter, AdvertisementModel ad) =>
      switch (filter) {
        'Running' => ad.isApproved,
        'Pending' => ad.isPending,
        'Paused' => ad.isPaused,
        'Rejected' => ad.isRejected,
        'Expired' => ad.isExpired,
        _ => true,
      };

  Future<void> _openNew() async {
    await context.push('/advertisements/new');
    if (!mounted) return;
    ref.read(advertisementControllerProvider.notifier).refresh();
  }

  Future<void> _openDetails(AdvertisementModel ad) async {
    await context.push('/advertisements/${ad.id}', extra: ad);
    if (!mounted) return;
    ref.read(advertisementControllerProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final adsAsync = ref.watch(advertisementControllerProvider);
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Advertisements',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              'Promote your restaurant in the app',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: secondary, fontSize: 13),
            ),
          ],
        ),
        centerTitle: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openNew,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text(
          'New ad',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: AppRefreshIndicator(
        onRefresh: () =>
            ref.read(advertisementControllerProvider.notifier).refresh(),
        child: adsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => ListView(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  apiErrorMessage(error, 'Failed to load advertisements.'),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
          data: (ads) {
            final shown = ads.where((a) => _matches(_filter, a)).toList();
            return ListView(
              padding: EdgeInsets.symmetric(
                horizontal: hPad,
              ).copyWith(top: 8, bottom: 96),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in _filters)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              '$f (${ads.where((a) => _matches(f, a)).length})',
                            ),
                            selected: _filter == f,
                            selectedColor: AppColors.primary.withValues(
                              alpha: 0.15,
                            ),
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48),
                    child: Text(
                      ads.isEmpty
                          ? 'No advertisements yet. Tap "New ad" to promote '
                                'your restaurant.'
                          : 'No advertisements with this status.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: secondary),
                    ),
                  )
                else
                  for (final ad in shown) ...[
                    _AdCard(ad: ad, onTap: () => _openDetails(ad)),
                    const SizedBox(height: 12),
                  ],
                const SizedBox(height: 8),
                const AdChargesCard(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AdCard extends StatelessWidget {
  const _AdCard({required this.ad, required this.onTap});

  final AdvertisementModel ad;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Theme.of(context).dividerColor.withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 72,
                  height: 72,
                  child: ad.imageUrl.isEmpty
                      ? Container(
                          color: Colors.grey.withValues(alpha: 0.15),
                          child: const Icon(Icons.campaign_outlined),
                        )
                      : CachedNetworkImage(
                          imageUrl: ad.imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) => Container(
                            color: Colors.grey.withValues(alpha: 0.15),
                            child: const Icon(Icons.broken_image_outlined),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            ad.title.isNotEmpty ? ad.title : ad.adsId,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        AdStatusChip(ad.status),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${ad.adsId} • ${ad.adsType}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${ad.durationStart} → ${ad.durationEnd}',
                      style: TextStyle(fontSize: 12, color: secondary),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        Text(
                          ad.paymentStatus.isEmpty
                              ? 'Billing: —'
                              : ad.paymentStatus,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: statusTone(ad.paymentStatus) == null
                                ? null
                                : statusColor(ad.paymentStatus),
                          ),
                        ),
                        if (ad.chargedTotal > 0)
                          Text(
                            'Charged ${adMoney(ad.chargedTotal)}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        Text(
                          '${ad.impressions} views • ${ad.clicks} clicks',
                          style: TextStyle(fontSize: 11.5, color: secondary),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
