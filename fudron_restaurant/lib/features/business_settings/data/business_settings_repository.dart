import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/dio_client.dart';
import 'package:food_user_application/features/business_settings/domain/restaurant_business_settings.dart';

class BusinessSettingsRepository {
  BusinessSettingsRepository(this._dio);

  final Dio _dio;

  Future<RestaurantBusinessSettings> getRestaurantSettings() async {
    final response = await _dio.get('/common/settings/public');
    final data = Map<String, dynamic>.from(response.data as Map);
    return RestaurantBusinessSettings.fromJson(data);
  }
}

final businessSettingsRepositoryProvider = Provider<BusinessSettingsRepository>(
  (ref) {
    return BusinessSettingsRepository(ref.watch(dioProvider));
  },
);

/// Kept for the app's lifetime and re-fetched on pull-to-refresh of the orders
/// screens.
final restaurantBusinessSettingsProvider =
    FutureProvider<RestaurantBusinessSettings>((ref) {
      return ref
          .read(businessSettingsRepositoryProvider)
          .getRestaurantSettings();
    });
