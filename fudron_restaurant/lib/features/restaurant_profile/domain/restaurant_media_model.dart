/// The outlet's photos as the Media card shows them.
class RestaurantMediaModel {
  const RestaurantMediaModel({
    required this.coverImage,
    required this.galleryImages,
    required this.maxGalleryImages,
    this.pendingReviewMessage,
  });

  final String coverImage;
  final List<String> galleryImages;
  final int maxGalleryImages;

  /// Set when the last change was submitted for admin approval instead of being
  /// applied straight away.
  final String? pendingReviewMessage;

  factory RestaurantMediaModel.fromJson(Map<String, dynamic> json) {
    final pending = (json['pendingReviewMessage'] ?? '').toString().trim();
    return RestaurantMediaModel(
      coverImage: (json['coverImage'] ?? '').toString(),
      galleryImages: json['galleryImages'] is List
          ? (json['galleryImages'] as List)
                .where((e) => e != null)
                .map((e) => e.toString())
                .toList()
          : const [],
      maxGalleryImages: json['maxGalleryImages'] is num
          ? (json['maxGalleryImages'] as num).toInt()
          : 10,
      pendingReviewMessage: pending.isEmpty ? null : pending,
    );
  }
}
