/// One optional subcategory of a menu category (`GET
/// /food/restaurant/categories` → `subCategories[]`).
class SubCategoryModel {
  const SubCategoryModel({
    required this.id,
    required this.name,
    required this.approvalStatus,
  });

  factory SubCategoryModel.fromJson(Map<String, dynamic> json) =>
      SubCategoryModel(
        id: (json['id'] ?? json['_id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        approvalStatus: (json['approvalStatus'] ?? 'approved').toString(),
      );

  static List<SubCategoryModel> listFrom(dynamic raw) => raw is List
      ? raw
            .whereType<Map>()
            .map((e) => SubCategoryModel.fromJson(Map<String, dynamic>.from(e)))
            .where((s) => s.id.isNotEmpty)
            .toList()
      : const [];

  /// Trimmed, non-empty and unique ignoring case.
  static List<String> cleanNames(Iterable<String> names) {
    final seen = <String>{};
    return [
      for (final n in names.map((e) => e.trim()))
        if (n.isNotEmpty && seen.add(n.toLowerCase())) n,
    ];
  }

  final String id;
  final String name;
  final String approvalStatus;

  bool get isApproved => approvalStatus == 'approved';
}
