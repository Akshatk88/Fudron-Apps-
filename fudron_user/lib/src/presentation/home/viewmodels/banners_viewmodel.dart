import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/advertisement_model.dart';
import '../../../data/models/promo_banner_model.dart';
import '../../../di/catalog_providers.dart';
import 'zone_viewmodel.dart';

/// Hero banner image URLs from `GET /food/hero-banners/public`.
final heroBannersProvider = FutureProvider<List<String>>((ref) async {
  try {
    return await ref
        .watch(catalogRemoteDataSourceProvider)
        .getHeroBannerImages(zoneId: ref.watch(currentZoneIdProvider));
  } catch (_) {
    return const [];
  }
});

/// Admin-uploaded promo banners for the home carousel.
final promoBannersProvider = FutureProvider<List<PromoBannerModel>>((
  ref,
) async {
  try {
    return await ref
        .watch(catalogRemoteDataSourceProvider)
        .getPromoBanners(zoneId: ref.watch(currentZoneIdProvider));
  } catch (_) {
    return const [];
  }
});

/// Restaurant ad banners for the user's zone, in server (priority) order.
final advertisementsProvider = FutureProvider<List<AdvertisementModel>>((
  ref,
) async {
  try {
    final remote = ref.watch(catalogRemoteDataSourceProvider);
    final zone = await ref.watch(zoneViewModelProvider.future);
    return await remote.getAdvertisements(zoneId: zone.zoneId);
  } catch (_) {
    return const [];
  }
});
