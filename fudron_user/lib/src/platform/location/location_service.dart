import 'dart:async';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/localizations.dart';

/// Result wrapper for GPS location detection and reverse geocoding.
class PlaceSuggestion {
  const PlaceSuggestion({
    required this.description,
    required this.latitude,
    required this.longitude,
  });

  final String description;
  final double latitude;
  final double longitude;
}

class UserLocationResult {
  final double? latitude;
  final double? longitude;
  final String building;
  final String street;
  final String area;
  final String landmark;
  final String city;
  final String state;
  final String pincode;
  final String fullAddress;
  final String? error;

  final bool isPermissionDenied;
  final bool isPermanentlyDenied;
  final bool isServiceDisabled;

  const UserLocationResult({
    this.latitude,
    this.longitude,
    this.building = '',
    this.street = '',
    this.area = '',
    this.landmark = '',
    this.city = '',
    this.state = '',
    this.pincode = '',
    this.fullAddress = '',
    this.error,
    this.isPermissionDenied = false,
    this.isPermanentlyDenied = false,
    this.isServiceDisabled = false,
  });

  bool get isSuccess => latitude != null && longitude != null && error == null;
}

/// Service for requesting location permissions, fetching GPS coordinates, and
/// reverse geocoding coordinates into structured address fields.
class LocationService {
  final Dio _dio;

  LocationService([Dio? dio]) : _dio = dio ?? Dio();

  /// Gets current GPS position and reverse geocodes it to a full address.
  Future<UserLocationResult> getCurrentLocationAndAddress() async {
    // 1.
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return UserLocationResult(
        isServiceDisabled: true,
        error: appL10n.locationServicesOff,
      );
    }

    // 2.
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return UserLocationResult(
          isPermissionDenied: true,
          error: appL10n.locationPermissionDenied,
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return UserLocationResult(
        isPermanentlyDenied: true,
        error: appL10n.locationPermissionPermanentlyDenied,
      );
    }

    // 3.
    Position position;
    try {
      position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
    } catch (_) {
      // Fallback to last known position if current fix times out
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null) {
        position = lastKnown;
      } else {
        return UserLocationResult(error: appL10n.locationCouldNotObtain);
      }
    }

    // 4.
    return reverseGeocode(position.latitude, position.longitude);
  }

  /// Coordinates already on hand, without prompting or waiting for a fix.
  Future<({double lat, double lng})?> lastKnownLatLng() async {
    try {
      final p = await Geolocator.getLastKnownPosition();
      return p == null ? null : (lat: p.latitude, lng: p.longitude);
    } catch (_) {
      return null;
    }
  }

  /// Free-text place search for the address picker.
  Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    final text = query.trim();
    final key = AppConstants.mapKey;
    if (text.length < 3 || key.isEmpty) return const [];

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {
          'address': text,
          'key': key,
          // Bias toward India so a bare locality name resolves somewhere
          // sensible.
          'region': 'in',
        },
      );
      final data = response.data;
      if (data == null || data['status'] != 'OK') return const [];

      final results = (data['results'] as List?) ?? const [];
      return results
          .take(5)
          .map((raw) {
            final item = raw as Map;
            final loc = (item['geometry'] as Map?)?['location'] as Map?;
            return PlaceSuggestion(
              description: (item['formatted_address'] ?? '').toString(),
              latitude: (loc?['lat'] as num?)?.toDouble() ?? 0,
              longitude: (loc?['lng'] as num?)?.toDouble() ?? 0,
            );
          })
          .where((p) => p.description.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Forward-geocodes a typed address into coordinates.
  Future<({double latitude, double longitude})?> geocodeAddress(
    String address,
  ) async {
    final query = address.trim();
    final key = AppConstants.mapKey;
    if (query.isEmpty || key.isEmpty) return null;

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {'address': query, 'key': key},
      );
      final data = response.data;
      if (data == null || data['status'] != 'OK') return null;

      final results = (data['results'] as List?) ?? const [];
      if (results.isEmpty) return null;

      final location =
          ((results.first as Map)['geometry'] as Map?)?['location'] as Map?;
      final lat = (location?['lat'] as num?)?.toDouble();
      final lng = (location?['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) return null;
      return (latitude: lat, longitude: lng);
    } catch (_) {
      return null;
    }
  }

  /// Reverse geocodes [lat], [lng] into structured address components using
  /// Google Geocoding API.
  Future<UserLocationResult> reverseGeocode(double lat, double lng) async {
    final key = AppConstants.mapKey;
    if (key.isEmpty) {
      return UserLocationResult(
        latitude: lat,
        longitude: lng,
        fullAddress:
            'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}',
      );
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        'https://maps.googleapis.com/maps/api/geocode/json',
        queryParameters: {'latlng': '$lat,$lng', 'key': key},
      );

      final data = response.data;
      if (data == null ||
          data['status'] != 'OK' ||
          (data['results'] as List?).isNullOrEmpty) {
        return UserLocationResult(
          latitude: lat,
          longitude: lng,
          fullAddress:
              'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}',
        );
      }

      final results = data['results'] as List;
      final firstResult = results.first as Map<String, dynamic>;
      final formattedAddress = (firstResult['formatted_address'] ?? '')
          .toString();
      final components = (firstResult['address_components'] as List?) ?? [];

      String buildingNumber = '';
      String route = '';
      String sublocality = '';
      String locality = '';
      String stateName = '';
      String postalCode = '';
      String landmarkName = '';

      for (final item in components) {
        if (item is Map) {
          final types = (item['types'] as List?)?.cast<String>() ?? [];
          final longName = (item['long_name'] ?? '').toString();

          if (types.contains('street_number') ||
              types.contains('premise') ||
              types.contains('subpremise')) {
            buildingNumber = longName;
          } else if (types.contains('route')) {
            route = longName;
          } else if (types.contains('sublocality') ||
              types.contains('sublocality_level_1') ||
              types.contains('neighborhood')) {
            if (sublocality.isEmpty) sublocality = longName;
          } else if (types.contains('locality') ||
              types.contains('administrative_area_level_2')) {
            if (locality.isEmpty) locality = longName;
          } else if (types.contains('administrative_area_level_1')) {
            stateName = longName;
          } else if (types.contains('postal_code')) {
            postalCode = longName;
          } else if (types.contains('point_of_interest') ||
              types.contains('establishment')) {
            landmarkName = longName;
          }
        }
      }

      final streetCombined = [
        buildingNumber,
        route,
      ].where((s) => s.isNotEmpty).join(' ');
      final areaCombined = [
        sublocality,
        locality,
        stateName,
      ].where((s) => s.isNotEmpty).join(', ');

      return UserLocationResult(
        latitude: lat,
        longitude: lng,
        building: buildingNumber.isNotEmpty ? buildingNumber : route,
        street: route.isNotEmpty ? route : streetCombined,
        area: areaCombined.isNotEmpty ? areaCombined : formattedAddress,
        landmark: landmarkName,
        city: locality,
        state: stateName,
        pincode: postalCode,
        fullAddress: formattedAddress,
      );
    } catch (_) {
      return UserLocationResult(
        latitude: lat,
        longitude: lng,
        fullAddress:
            'Lat: ${lat.toStringAsFixed(4)}, Lng: ${lng.toStringAsFixed(4)}',
      );
    }
  }
}

extension _ListExt on List? {
  bool get isNullOrEmpty => this == null || this!.isEmpty;
}
