import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:food_user_application/config/constants/app_constants.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';
import 'package:food_user_application/features/restaurant_profile/data/restaurant_repository.dart';

class RestaurantProfileController extends AsyncNotifier<RestaurantModel> {
  @override
  Future<RestaurantModel> build() {
    return ref.read(restaurantRepositoryProvider).getCurrent();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(
      () => ref.read(restaurantRepositoryProvider).getCurrent(),
    );
  }

  /// Re-reads the profile without passing through `loading` (no spinner), e.g.
  /// on app resume or an FSSAI push, so the FSSAI status and the online state
  /// stay current.
  Future<void> reloadSilently() async {
    try {
      final fresh = await ref.read(restaurantRepositoryProvider).getCurrent();
      state = AsyncValue.data(fresh);
    } catch (_) {}
  }

  /// Throws on failure — callers should catch and surface the message, rather
  /// than have it silently swallowed into an error state.
  Future<String?> updateProfile(Map<String, dynamic> patch) async {
    final repo = ref.read(restaurantRepositoryProvider);
    final result = await repo.updateProfileWithResult(patch);
    state = AsyncValue.data(_keepFssai(result.restaurant));
    if (patch.keys.any((k) => k.startsWith('fssai'))) {
      try {
        state = AsyncValue.data(await repo.getCurrent());
      } catch (_) {
        // The save itself succeeded; the next refresh brings the status.
      }
    }
    return result.pendingReviewMessage;
  }

  /// Write endpoints answer with a profile that has no `fssai` block; keep the
  /// last known one so banners and the blocked switch stay in place.
  RestaurantModel _keepFssai(RestaurantModel next) =>
      next.fssai != null ? next : next.withFssai(state.value?.fssai);

  bool _availabilityBusy = false;

  Future<void> updateAvailability(bool isAcceptingOrders) async {
    if (_availabilityBusy) return;
    _availabilityBusy = true;
    final override = ref.read(availabilityOverrideProvider.notifier);
    override.set(isAcceptingOrders);
    try {
      await _updateAvailability(isAcceptingOrders);
    } finally {
      // Success: the reloaded profile now carries the value.
      override.set(null);
      _availabilityBusy = false;
    }
  }

  Future<void> _updateAvailability(bool isAcceptingOrders) async {
    final repo = ref.read(restaurantRepositoryProvider);
    // PATCH /availability answers with a trimmed projection of the restaurant
    // (no isActive / approval fields, …).
    final patched = await repo.updateAvailability(isAcceptingOrders);
    try {
      final full = await repo.getCurrent();
      state = AsyncValue.data(full);
    } catch (_) {
      // The toggle itself succeeded; fall back to the server's own answer.
      state = AsyncValue.data(_keepFssai(patched));
    }
  }

  Future<void> updateTakeawayEnabled(bool takeawayEnabled) async {
    final updated = await ref
        .read(restaurantRepositoryProvider)
        .updateTakeawaySettings(takeawayEnabled);
    state = AsyncValue.data(_keepFssai(updated));
  }

  Future<void> updatePackagingSettings({
    bool? enabled,
    double? amount,
    bool? required,
  }) async {
    final updated = await ref
        .read(restaurantRepositoryProvider)
        .updatePackagingSettings(
          enabled: enabled,
          amount: amount,
          required: required,
        );
    state = AsyncValue.data(_keepFssai(updated));
  }

  /// Uploads a new logo and shows it straight away.
  Future<String?> uploadProfileImage(XFile file) async {
    final repo = ref.read(restaurantRepositoryProvider);
    final oldUrl = state.value?.profileImage ?? '';
    final rawUrl = await repo.uploadProfileImage(file);
    if (rawUrl.isEmpty) {
      state = AsyncValue.data(await repo.getCurrent());
      return 'Profile image submitted for admin approval. Customers still see your current image until approved.';
    }
    final uploadedUrl = AppConstants.resolveMediaUrl(rawUrl);

    for (final url in {oldUrl, uploadedUrl}) {
      if (url.isEmpty) continue;
      try {
        await CachedNetworkImage.evictFromCache(url);
      } catch (_) {
        // Worst case the old picture lingers until the cache entry expires.
      }
    }

    state = AsyncValue.data(await repo.getCurrent());
    return null;
  }
}

final restaurantProfileControllerProvider =
    AsyncNotifierProvider<RestaurantProfileController, RestaurantModel>(
      RestaurantProfileController.new,
    );

/// The value the restaurant just chose on an online/offline switch, shown
/// immediately while the request is in flight (null = use the profile).
class AvailabilityOverride extends Notifier<bool?> {
  @override
  bool? build() => null;

  void set(bool? value) => state = value;
}

final availabilityOverrideProvider =
    NotifierProvider<AvailabilityOverride, bool?>(AvailabilityOverride.new);

/// Online/offline as every switch and banner should show it: the pending choice
/// first, else the server's profile.
final isAcceptingOrdersProvider = Provider<bool?>((ref) {
  final pending = ref.watch(availabilityOverrideProvider);
  if (pending != null) return pending;
  final restaurant = ref.watch(restaurantProfileControllerProvider).value;
  if (restaurant != null && restaurant.isFssaiBlocked) return false;
  return restaurant?.isAcceptingOrders;
});

/// The rating from the public restaurant route, fetched once per outlet id.
final publicRestaurantRatingProvider = FutureProvider<RestaurantRating?>((
  ref,
) async {
  final id = ref.watch(
    restaurantProfileControllerProvider.select((s) => s.value?.id ?? ''),
  );
  if (id.isEmpty) return null;
  try {
    return await ref.read(restaurantRepositoryProvider).getPublicRating(id);
  } catch (_) {
    return null;
  }
});

/// The rating every screen should show.
final restaurantRatingProvider = Provider<RestaurantRating>((ref) {
  final profile = ref.watch(restaurantProfileControllerProvider).value;
  if (profile == null) return RestaurantRating.none;
  final own = RestaurantRating(
    rating: profile.rating,
    totalRatings: profile.totalRatings,
  );
  if (own.hasRatings) return own;
  return ref.watch(publicRestaurantRatingProvider).value ?? own;
});

/// The restaurant's FSSAI state (`restaurant.fssai`), null until known.
final fssaiStatusProvider = Provider<FssaiStatus?>((ref) {
  return ref.watch(restaurantProfileControllerProvider).value?.fssai;
});
