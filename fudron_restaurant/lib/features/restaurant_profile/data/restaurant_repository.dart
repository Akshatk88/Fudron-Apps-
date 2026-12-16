import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/core/utils/multipart_utils.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';

class ProfileUpdateResult {
  const ProfileUpdateResult(this.restaurant, {this.pendingReviewMessage});

  final RestaurantModel restaurant;

  /// Non-null when the change waits for admin approval; the live profile keeps
  /// its previous values until then.
  final String? pendingReviewMessage;
}

/// Gallery limit shown in the app.
const int kMaxGalleryImages = 10;

const _pendingReviewDefaultMessage =
    'Changes submitted for admin approval. Your outlet stays live with the previous details until approved.';

/// All Explore-section screens that read/write the restaurant's own profile go
/// through this repository — see restaurant_profile_controller.dart for the
/// caching layer on top.
class RestaurantRepository {
  RestaurantRepository(this._dio);

  final Dio _dio;

  Future<RestaurantModel> getCurrent() async {
    final response = await _dio.get('/food/restaurant/current');
    final data = Map<String, dynamic>.from(response.data as Map);
    return RestaurantModel.fromJson(
      Map<String, dynamic>.from(data['restaurant'] as Map),
    );
  }

  /// The outlet's rating from the public detail route `GET
  /// /food/restaurant/restaurants/:id` → `{ restaurant }`, because `/current`
  /// never includes it.
  Future<RestaurantRating?> getPublicRating(String id) async {
    final response = await _dio.get('/food/restaurant/restaurants/$id');
    final data = response.data;
    if (data is! Map) return null;
    return RestaurantRating.tryParse(data['restaurant']);
  }

  /// `PATCH /food/restaurant/profile` → `{ restaurant }`.
  Future<ProfileUpdateResult> updateProfileWithResult(
    Map<String, dynamic> patch,
  ) async {
    final response = await _dio.patch('/food/restaurant/profile', data: patch);
    final data = Map<String, dynamic>.from(response.data as Map);
    final raw = Map<String, dynamic>.from(data['restaurant'] as Map);
    return ProfileUpdateResult(
      RestaurantModel.fromJson(raw),
      pendingReviewMessage: _pendingMessage(raw),
    );
  }

  Future<RestaurantModel> updateProfile(Map<String, dynamic> patch) async {
    return (await updateProfileWithResult(patch)).restaurant;
  }

  Future<RestaurantModel> updateAvailability(bool isAcceptingOrders) async {
    final Response response;
    try {
      response = await _dio.patch(
        '/food/restaurant/availability',
        data: {'isAcceptingOrders': isAcceptingOrders},
      );
    } on DioException catch (e) {
      debugPrint(
        '[AVAILABILITY] FAILED status=${e.response?.statusCode} body=${e.response?.data} error=${e.error}',
      );
      rethrow;
    }
    final data = Map<String, dynamic>.from(response.data as Map);
    return RestaurantModel.fromJson(
      Map<String, dynamic>.from(data['restaurant'] as Map),
    );
  }

  /// The server has no takeaway orders (no takeaway settings route, no takeaway
  /// order type).
  Future<RestaurantModel> updateTakeawaySettings(bool takeawayEnabled) async {
    throw ApiException('Takeaway orders are not available yet.');
  }

  /// The server has no per-restaurant extra packaging charge setting.
  Future<RestaurantModel> updatePackagingSettings({
    bool? enabled,
    double? amount,
    bool? required,
  }) async {
    throw ApiException('Packaging charge settings are not available yet.');
  }

  /// `{ "Monday": { "isOpen": true, "openingTime": "09:00", "closingTime":
  /// "22:00" }, ... }`
  Future<Map<String, dynamic>> getOutletTimings() async {
    final response = await _dio.get('/food/restaurant/outlet-timings');
    final data = Map<String, dynamic>.from(response.data as Map);
    return Map<String, dynamic>.from(data['outletTimings'] as Map);
  }

  /// Returns true when the change went to admin review instead of going live
  /// (an approved outlet changing its open days).
  Future<bool> updateOutletTimings(Map<String, dynamic> outletTimings) async {
    final response = await _dio.put(
      '/food/restaurant/outlet-timings',
      data: {'outletTimings': outletTimings},
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    return data['pendingApproval'] == true;
  }

  /// Pre-uploads a document image (PAN/GST/FSSAI/UPI-QR/etc.) and returns its
  /// URL — the caller then folds that URL into an `updateProfile` patch.
  Future<String> uploadAttachment(
    XFile file, {
    String folder = 'others',
  }) async {
    final formData = FormData.fromMap({
      'folder': folder,
      'file': await xFileToMultipart(file),
    });
    // The live server's shared image upload (web: uploadMedia).
    final response = await _dio.post('/uploads/image', data: formData);
    final data = Map<String, dynamic>.from(response.data as Map);
    final url = (data['url'] ?? '').toString();
    if (url.isEmpty) {
      throw ApiException('Image upload failed. Please try again.');
    }
    return url;
  }

  /// Uploads a new logo.
  Future<String> uploadProfileImage(XFile file) async {
    final formData = FormData.fromMap({'file': await xFileToMultipart(file)});
    final response = await _dio.post(
      '/food/restaurant/profile/profile-image',
      data: formData,
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final profileImage = data['profileImage'];
    if (profileImage is Map) return (profileImage['url'] ?? '').toString();
    return '';
  }

  // Restaurant media There is no `/food/restaurant/media` API on the server.

  Map<String, dynamic> _mediaOf(
    RestaurantModel restaurant, {
    String? pendingReviewMessage,
  }) => {
    'coverImage': restaurant.coverImages.isNotEmpty
        ? restaurant.coverImages.first
        : '',
    'galleryImages': restaurant.menuImages,
    'maxGalleryImages': kMaxGalleryImages,
    // Keep telling the owner while photo changes wait for approval, not just
    // right after the change.
    'pendingReviewMessage':
        ?(pendingReviewMessage ??
        (restaurant.mediaPendingApproval
            ? 'Photo changes are waiting for admin approval. Customers see '
                  'your previous photos until then.'
            : null)),
  };

  Future<Map<String, dynamic>> getMedia() async {
    return _mediaOf(await getCurrent());
  }

  Future<Map<String, dynamic>> uploadCoverImage(XFile file) async {
    final formData = FormData.fromMap({'file': await xFileToMultipart(file)});
    final response = await _dio.post(
      '/food/restaurant/profile/menu-image',
      data: formData,
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final uploaded = data['menuImage'] is Map
        ? ((data['menuImage'] as Map)['url'] ?? '').toString()
        : '';
    if (uploaded.isEmpty) {
      throw ApiException('Image upload failed. Please try again.');
    }
    final current = await getCurrent();
    final covers = [
      uploaded,
      ...current.coverImages.skip(1).where((u) => u != uploaded),
    ];
    final result = await updateProfileWithResult({'coverImages': covers});
    return _mediaOf(
      result.restaurant,
      pendingReviewMessage: result.pendingReviewMessage,
    );
  }

  /// `POST /food/restaurant/profile/menu-images` (multipart `files`) appends
  /// the photos to `menuImages`.
  Future<Map<String, dynamic>> uploadGalleryImages(List<XFile> files) async {
    final formData = FormData();
    for (final file in files) {
      formData.files.add(MapEntry('files', await xFileToMultipart(file)));
    }
    final response = await _dio.post(
      '/food/restaurant/profile/menu-images',
      data: formData,
    );
    final data = Map<String, dynamic>.from(response.data as Map);
    final staged = data['pendingReviewSubmitted'] == true;
    return _mediaOf(
      await getCurrent(),
      pendingReviewMessage: staged
          ? (data['message'] ?? _pendingReviewDefaultMessage).toString()
          : null,
    );
  }

  /// Removes one gallery photo: `PATCH /profile` with the remaining
  /// `menuImages` (the web deletes the same way).
  Future<Map<String, dynamic>> deleteGalleryImage(String imageUrl) async {
    final current = await getCurrent();
    final remaining = current.menuImages.where((u) => u != imageUrl).toList();
    final result = await updateProfileWithResult({'menuImages': remaining});
    return _mediaOf(
      result.restaurant,
      pendingReviewMessage: result.pendingReviewMessage,
    );
  }

  String? _pendingMessage(Map<String, dynamic> raw) {
    if (raw['pendingReviewSubmitted'] != true) return null;
    final message = (raw['message'] ?? '').toString().trim();
    return message.isNotEmpty ? message : _pendingReviewDefaultMessage;
  }
}

final restaurantRepositoryProvider = Provider<RestaurantRepository>((ref) {
  return RestaurantRepository(ref.watch(dioProvider));
});
