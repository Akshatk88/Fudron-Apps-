import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:food_user_application/features/restaurant_profile/data/restaurant_repository.dart';
import 'package:food_user_application/features/restaurant_profile/domain/restaurant_media_model.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/controllers/restaurant_profile_controller.dart';

class RestaurantMediaController extends AsyncNotifier<RestaurantMediaModel> {
  @override
  Future<RestaurantMediaModel> build() async {
    final data = await ref.read(restaurantRepositoryProvider).getMedia();
    return RestaurantMediaModel.fromJson(data);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final data = await ref.read(restaurantRepositoryProvider).getMedia();
      return RestaurantMediaModel.fromJson(data);
    });
  }

  /// Each write returns the admin-review message when the server staged the
  /// change instead of applying it, else null.
  Future<String?> uploadCoverImage(XFile file) async {
    final data = await ref
        .read(restaurantRepositoryProvider)
        .uploadCoverImage(file);
    return _apply(data);
  }

  Future<String?> uploadGalleryImages(List<XFile> files) async {
    final data = await ref
        .read(restaurantRepositoryProvider)
        .uploadGalleryImages(files);
    return _apply(data);
  }

  /// Removes the photo from the screen at once, then saves; if the save fails
  /// the previous gallery comes back and the error is rethrown.
  Future<String?> deleteGalleryImage(String imageUrl) async {
    final before = state.value;
    if (before != null) {
      state = AsyncValue.data(
        RestaurantMediaModel(
          coverImage: before.coverImage,
          galleryImages: before.galleryImages
              .where((u) => u != imageUrl)
              .toList(),
          maxGalleryImages: before.maxGalleryImages,
          pendingReviewMessage: before.pendingReviewMessage,
        ),
      );
    }
    try {
      final data = await ref
          .read(restaurantRepositoryProvider)
          .deleteGalleryImage(imageUrl);
      return _apply(data);
    } catch (_) {
      if (before != null) state = AsyncValue.data(before);
      rethrow;
    }
  }

  String? _apply(Map<String, dynamic> data) {
    final media = RestaurantMediaModel.fromJson(data);
    state = AsyncValue.data(media);
    // Other screens (logo, outlet info, status) read the profile provider;
    // refresh it so every place shows the same photos.
    ref.invalidate(restaurantProfileControllerProvider);
    return media.pendingReviewMessage;
  }
}

final restaurantMediaControllerProvider =
    AsyncNotifierProvider<RestaurantMediaController, RestaurantMediaModel>(
      RestaurantMediaController.new,
    );
