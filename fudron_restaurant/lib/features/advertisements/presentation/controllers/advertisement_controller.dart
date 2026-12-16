import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/features/advertisements/data/advertisement_repository.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';

class AdvertisementController extends AsyncNotifier<List<AdvertisementModel>> {
  @override
  Future<List<AdvertisementModel>> build() {
    return ref.read(advertisementRepositoryProvider).list();
  }

  Future<void> refresh() async {
    state = await AsyncValue.guard(
      () => ref.read(advertisementRepositoryProvider).list(),
    );
    ref.invalidate(adBillingProvider);
  }

  /// Throws on failure (the caller shows the server's message).
  Future<AdvertisementModel> togglePause(String id) async {
    final updated = await ref
        .read(advertisementRepositoryProvider)
        .togglePause(id);
    await refresh();
    return updated;
  }

  Future<void> delete(String id) async {
    await ref.read(advertisementRepositoryProvider).delete(id);
    await refresh();
  }
}

final advertisementControllerProvider =
    AsyncNotifierProvider<AdvertisementController, List<AdvertisementModel>>(
      AdvertisementController.new,
    );

/// Ad charges: all ads (null) or one ad (its id).
final adBillingProvider = FutureProvider.autoDispose.family<AdBilling, String?>(
  (ref, adId) {
    return ref
        .read(advertisementRepositoryProvider)
        .billing(adId: adId, limit: adId == null ? 30 : 60);
  },
);

/// One ad, re-read from the server (details screen).
final advertisementDetailProvider = FutureProvider.autoDispose
    .family<AdvertisementModel, String>((ref, id) {
      return ref.read(advertisementRepositoryProvider).get(id);
    });
