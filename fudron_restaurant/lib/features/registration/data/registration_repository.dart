import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/config/constants/app_constants.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/zones/domain/zone_model.dart';

class OnboardingApiException implements Exception {
  OnboardingApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ZoneDetection {
  const ZoneDetection({
    required this.inService,
    this.zoneId = '',
    this.zoneName = '',
  });
  final bool inService;
  final String zoneId;
  final String zoneName;
}

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.description,
    this.placeId,
    this.resolved,
  });

  final String description;

  /// Google Places prediction id (needs a details call).
  final String? placeId;

  /// Already-resolved result (Nominatim fallback returns full data).
  final PlaceResult? resolved;
}

class PlaceResult {
  const PlaceResult({
    required this.formattedAddress,
    required this.latitude,
    required this.longitude,
    this.area = '',
    this.city = '',
    this.state = '',
    this.pincode = '',
  });

  final String formattedAddress;
  final double latitude;
  final double longitude;
  final String area;
  final String city;
  final String state;
  final String pincode;
}

/// Calls used by the onboarding wizard.
class RegistrationRepository {
  RegistrationRepository()
    : _dio = Dio(
        BaseOptions(
          baseUrl: AppConstants.baseUrl,
          connectTimeout: const Duration(seconds: 20),
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 60),
        ),
      ),
      _external = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

  final Dio _dio;
  final Dio _external;

  /// Unwraps the server's `{success, data, message}` envelope.
  dynamic _data(Response response) {
    final body = response.data;
    if (body is Map && body.containsKey('success')) {
      if (body['success'] == true) return body['data'];
      throw OnboardingApiException(
        body['message']?.toString() ?? 'Something went wrong',
      );
    }
    return body;
  }

  String _messageOf(Object e, String fallback) {
    if (e is OnboardingApiException) return e.message;
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map) {
        final m = data['message'] ?? data['error'];
        if (m != null && m.toString().trim().isNotEmpty) return m.toString();
      }
      switch (e.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return 'Connection timed out. Please check your internet and try again.';
        case DioExceptionType.connectionError:
          return 'No internet connection. Please try again.';
        default:
          break;
      }
    }
    return fallback;
  }

  /// The live server authorises onboarding calls with the registration token it
  /// issued at verify-otp (web: sessionStorage `restaurant_registrationToken`).
  Options _auth(String? token) => Options(
    headers: {
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      'x-context-module': 'restaurant',
    },
  );

  /// web: saveOnboardingStep → POST /food/restaurant/onboarding/step/{step}
  /// (multipart; carries that step's fields and picked images).
  Future<void> saveOnboardingStep(
    int step,
    FormData data,
    String? token,
  ) async {
    try {
      final response = await _dio.post(
        '/food/restaurant/onboarding/step/$step',
        data: data,
        options: _auth(token),
      );
      _data(response);
    } catch (e) {
      throw OnboardingApiException(
        _messageOf(e, 'Could not save your details. Please try again.'),
      );
    }
  }

  Future<Map<String, dynamic>?> getOnboardingDraft(
    String phone,
    String? token, {
    bool allowRejected = false,
  }) async {
    try {
      final response = await _dio.get(
        '/food/restaurant/onboarding/draft',
        queryParameters: {'phone': phone.replaceAll(RegExp(r'\D'), '')},
        options: _auth(token),
      );
      final data = _data(response);
      final r = data is Map ? (data['restaurant'] ?? data) : null;
      if (r is Map &&
          (r['status'] == 'onboarding' ||
              (allowRejected && r['status'] == 'rejected'))) {
        return Map<String, dynamic>.from(r);
      }
    } catch (_) {}
    return null;
  }

  /// web: GET /food/zones/detect?lat=&lng=
  Future<ZoneDetection> detectZone(double lat, double lng) async {
    final response = await _dio.get(
      '/food/zones/detect',
      queryParameters: {'lat': lat, 'lng': lng},
    );
    final data = _data(response);
    if (data is Map &&
        data['status'] == 'IN_SERVICE' &&
        (data['zoneId'] ?? '').toString().isNotEmpty) {
      final zone = data['zone'];
      final name = zone is Map
          ? (zone['name'] ?? zone['zoneName'] ?? zone['serviceLocation'] ?? '')
          : '';
      return ZoneDetection(
        inService: true,
        zoneId: data['zoneId'].toString(),
        zoneName: name.toString(),
      );
    }
    return const ZoneDetection(inService: false);
  }

  /// Optional sub-areas of a zone (public).
  Future<List<ZoneModel>> fetchServiceAreas(String zoneId) async {
    final response = await _dio.get('/food/zones/$zoneId/service-areas/public');
    final data = _data(response);
    final list = data is Map ? data['serviceAreas'] : null;
    return (list is List ? list : const [])
        .whereType<Map>()
        .map((e) => ZoneModel.fromJson(Map<String, dynamic>.from(e)))
        .where((a) => a.id.isNotEmpty)
        .toList();
  }

  /// web: `onboardingFeeAPI.getPublicFees()` → GET
  /// /common/onboarding-fees/public → `{ RESTAURANT: { price, isActive }, ...
  /// }`.
  Future<SubscriptionSettings> fetchSubscriptionSettings() async {
    final response = await _dio.get('/common/onboarding-fees/public');
    final data = _data(response);
    if (data is Map && data['RESTAURANT'] is Map) {
      return SubscriptionSettings.fromOnboardingFee(
        Map<String, dynamic>.from(data['RESTAURANT'] as Map),
      );
    }
    throw OnboardingApiException('Could not load the onboarding fee.');
  }

  Future<Map<String, dynamic>> createOnboardingFeeOrder({
    required String name,
    required String phone,
    String email = '',
  }) async {
    try {
      final response = await _dio.post(
        '/common/onboarding-fees/public/create-order',
        data: {
          'role': 'RESTAURANT',
          'name': name,
          'phone': phone,
          'email': email,
        },
      );
      final data = _data(response);
      if (data is Map && (data['orderId'] ?? '').toString().isNotEmpty) {
        return Map<String, dynamic>.from(data);
      }
      throw OnboardingApiException('Failed to create onboarding payment order');
    } catch (e) {
      throw OnboardingApiException(
        _messageOf(e, 'Could not start payment. Please try again.'),
      );
    }
  }

  /// web: POST /food/restaurant/register (multipart, Bearer registration token;
  /// the token's phone must match `ownerPhone`).
  Future<void> register(FormData formData, String? token) async {
    try {
      final response = await _dio.post(
        '/food/restaurant/register',
        data: formData,
        options: _auth(token),
      );
      _data(response);
    } catch (e) {
      throw OnboardingApiException(
        _messageOf(e, 'Registration failed. Please try again.'),
      );
    }
  }

  // Location search: Google Places, falling back to Nominatim (as the web)

  Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    final q = query.trim();
    if (q.length < 3) return const [];
    try {
      final response = await _external.get(
        'https://maps.googleapis.com/maps/api/place/autocomplete/json',
        queryParameters: {
          'input': q,
          'components': 'country:in',
          'key': AppConstants.mapKey,
        },
      );
      final body = response.data;
      if (body is Map &&
          body['status'] == 'OK' &&
          body['predictions'] is List) {
        final list = (body['predictions'] as List)
            .whereType<Map>()
            .take(6)
            .map(
              (p) => PlaceSuggestion(
                description: p['description']?.toString() ?? '',
                placeId: p['place_id']?.toString(),
              ),
            )
            .where((s) => s.description.isNotEmpty)
            .toList();
        if (list.isNotEmpty) return list;
      }
    } catch (_) {}
    return _searchNominatim(q);
  }

  Future<List<PlaceSuggestion>> _searchNominatim(String q) async {
    try {
      final response = await _external.get(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'format': 'json',
          'addressdetails': 1,
          'limit': 6,
          'countrycodes': 'in',
          'q': q,
        },
        options: Options(headers: {'User-Agent': 'FudronVendorApp/1.0'}),
      );
      final body = response.data;
      if (body is! List) return const [];
      return body
          .whereType<Map>()
          .map((r) {
            final a = r['address'] is Map ? r['address'] as Map : const {};
            String pick(List<String> keys) {
              for (final k in keys) {
                final v = a[k]?.toString() ?? '';
                if (v.isNotEmpty) return v;
              }
              return '';
            }

            final display = r['display_name']?.toString() ?? '';
            return PlaceSuggestion(
              description: display,
              resolved: PlaceResult(
                formattedAddress: display,
                latitude: double.tryParse('${r['lat']}') ?? 0,
                longitude: double.tryParse('${r['lon']}') ?? 0,
                area: pick([
                  'suburb',
                  'neighbourhood',
                  'quarter',
                  'city_district',
                  'village',
                  'town',
                ]),
                city: pick([
                  'city',
                  'town',
                  'village',
                  'county',
                  'state_district',
                ]),
                state: pick(['state']),
                pincode: pick(['postcode']),
              ),
            );
          })
          .where((s) => s.description.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<PlaceResult?> resolvePlace(PlaceSuggestion suggestion) async {
    if (suggestion.resolved != null) return suggestion.resolved;
    final placeId = suggestion.placeId;
    if (placeId == null) return null;
    try {
      final response = await _external.get(
        'https://maps.googleapis.com/maps/api/place/details/json',
        queryParameters: {
          'place_id': placeId,
          'fields': 'formatted_address,geometry,address_component',
          'key': AppConstants.mapKey,
        },
      );
      final body = response.data;
      final result = body is Map ? body['result'] : null;
      if (result is! Map) return null;
      final loc = (result['geometry'] is Map
          ? result['geometry']['location']
          : null);
      if (loc is! Map) return null;
      final components = result['address_components'] is List
          ? (result['address_components'] as List).whereType<Map>().toList()
          : <Map>[];
      String comp(List<String> types) {
        for (final t in types) {
          for (final c in components) {
            final ct = c['types'];
            if (ct is List && ct.contains(t)) {
              return c['long_name']?.toString() ?? '';
            }
          }
        }
        return '';
      }

      return PlaceResult(
        formattedAddress:
            result['formatted_address']?.toString() ?? suggestion.description,
        latitude: double.tryParse('${loc['lat']}') ?? 0,
        longitude: double.tryParse('${loc['lng']}') ?? 0,
        // Same mapping as the web's applyPlaceToLocation.
        area: comp([
          'sublocality_level_1',
          'sublocality',
          'neighborhood',
          'locality',
        ]),
        city: comp(['locality', 'administrative_area_level_2']),
        state: comp(['administrative_area_level_1']),
        pincode: comp(['postal_code']),
      );
    } catch (_) {
      return null;
    }
  }
}

final registrationRepositoryProvider = Provider<RegistrationRepository>(
  (ref) => RegistrationRepository(),
);
