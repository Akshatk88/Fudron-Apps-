import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/advertisement_model.dart';
import '../../common_widgets/smart_image.dart';
import '../../navigation/route_names.dart';
import '../viewmodels/ad_tracker.dart';
import 'mockup_scale.dart';

/// Restaurant ad banners, stacked like the web home page.
class AdvertisementSection extends StatelessWidget {
  const AdvertisementSection({super.key, required this.ads});

  final List<AdvertisementModel> ads;

  @override
  Widget build(BuildContext context) {
    if (ads.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 17.mk),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final ad in ads)
            Padding(
              padding: EdgeInsets.only(bottom: 12.mk),
              child: AdvertisementCard(key: ValueKey(ad.id), ad: ad),
            ),
        ],
      ),
    );
  }
}

class AdvertisementCard extends ConsumerStatefulWidget {
  const AdvertisementCard({super.key, required this.ad});

  final AdvertisementModel ad;

  @override
  ConsumerState<AdvertisementCard> createState() => _AdvertisementCardState();
}

class _AdvertisementCardState extends ConsumerState<AdvertisementCard> {
  ScrollPosition? _position;

  @override
  void initState() {
    super.initState();
    _scheduleCheck();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (!identical(position, _position)) {
      _position?.removeListener(_checkVisibility);
      _position = position;
      if (!ref.read(adTrackerProvider).hasImpression(widget.ad.id)) {
        _position?.addListener(_checkVisibility);
      }
    }
  }

  @override
  void didUpdateWidget(AdvertisementCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ad.id != widget.ad.id) _scheduleCheck();
  }

  @override
  void dispose() {
    _position?.removeListener(_checkVisibility);
    super.dispose();
  }

  /// Layout is only known after a frame — e.g. the card may already be fully on
  /// screen when Home first paints, with no scroll to trigger a check.
  void _scheduleCheck() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkVisibility());
  }

  void _checkVisibility() {
    if (!mounted) return;
    final tracker = ref.read(adTrackerProvider);
    final id = widget.ad.id;
    if (tracker.hasImpression(id)) {
      _position?.removeListener(_checkVisibility);
      return;
    }
    // Hidden behind another route or in an inactive tab: not seen.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    if (!TickerMode.valuesOf(context).enabled) return;

    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;

    var viewTop = 0.0;
    var viewBottom = MediaQuery.sizeOf(context).height;
    final scrollBox = Scrollable.maybeOf(context)?.context.findRenderObject();
    if (scrollBox is RenderBox && scrollBox.attached && scrollBox.hasSize) {
      final scrollTop = scrollBox.localToGlobal(Offset.zero).dy;
      viewTop = math.max(viewTop, scrollTop);
      viewBottom = math.min(viewBottom, scrollTop + scrollBox.size.height);
    }

    final fraction = visibleFraction(
      top: box.localToGlobal(Offset.zero).dy,
      height: box.size.height,
      viewTop: viewTop,
      viewBottom: viewBottom,
    );
    if (fraction >= 0.5 && tracker.impression(id)) {
      _position?.removeListener(_checkVisibility);
    }
  }

  void _open() {
    final ad = widget.ad;
    Haptics.light();
    ref.read(adTrackerProvider).click(ad.id);
    // The restaurant details endpoint accepts the Mongo id; the loader route
    // fetches the restaurant by it.
    context.push(
      '${RouteNames.restaurantDetail}/${Uri.encodeComponent(ad.restaurantId)}',
    );
  }

  @override
  Widget build(BuildContext context) {
    final ad = widget.ad;
    final hasText = ad.title.isNotEmpty || ad.restaurantName.isNotEmpty;
    return Semantics(
      button: true,
      label: context.l10n.homeAdOpenSemantics(
        ad.restaurantName.isNotEmpty
            ? ad.restaurantName
            : (ad.title.isNotEmpty
                  ? ad.title
                  : context.l10n.homeAdRestaurantFallback),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _open,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14.mk),
          child: AspectRatio(
            aspectRatio: 21 / 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SmartImage(
                  url: ad.imageUrl,
                  category: ImageCategory.restaurant,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                ),
                if (hasText)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(14.mk, 28.mk, 14.mk, 12.mk),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Color(0xCC000000), Color(0x00000000)],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (ad.title.isNotEmpty)
                            Text(
                              ad.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 20.mkSp,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (ad.restaurantName.isNotEmpty)
                            Text(
                              ad.restaurantName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.85),
                                fontSize: 15.mkSp,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                Positioned(
                  top: 10.mk,
                  right: 10.mk,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.mk,
                      vertical: 3.mk,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x99000000),
                      borderRadius: BorderRadius.circular(5.mk),
                    ),
                    child: Text(
                      context.l10n.homeAdBadge,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12.mkSp,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
