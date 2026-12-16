import 'package:food_user_application/config/constants/app_constants.dart';

class RegularCustomer {
  const RegularCustomer({
    required this.userId,
    required this.name,
    required this.phone,
    required this.email,
    required this.profileImage,
    required this.monthlyOrderCount,
    required this.lastOrderAt,
  });

  factory RegularCustomer.fromJson(Map<String, dynamic> json) {
    // The server fills a missing user with "N/A".
    String clean(Object? v) {
      final s = (v ?? '').toString().trim();
      return s.toUpperCase() == 'N/A' ? '' : s;
    }

    return RegularCustomer(
      userId: (json['userId'] ?? '').toString(),
      name: clean(json['name']),
      phone: clean(json['phone']),
      email: (json['email'] ?? '').toString().trim(),
      // May be a relative /uploads/... path.
      profileImage: AppConstants.resolveMediaUrl(
        (json['profileImage'] ?? '').toString(),
      ),
      monthlyOrderCount: json['monthlyOrderCount'] is num
          ? (json['monthlyOrderCount'] as num).toInt()
          : 0,
      lastOrderAt: DateTime.tryParse(
        (json['lastOrderAt'] ?? '').toString(),
      )?.toLocal(),
    );
  }

  final String userId;
  final String name;
  final String phone;
  final String email;
  final String profileImage;
  final int monthlyOrderCount;
  final DateTime? lastOrderAt;
}

class RegularCustomersPage {
  const RegularCustomersPage({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  final List<RegularCustomer> items;
  final int page;
  final int totalPages;

  bool get hasNextPage => page < totalPages;
}
