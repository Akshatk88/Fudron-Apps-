import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/address_model.dart';

/// Whether [a] and [b] are the same saved place: same type, and either the same
/// spot (within ~20 m) or, when either has no coordinates, the same street and
/// city.
bool isSameSavedPlace(AddressModel a, AddressModel b) {
  if (a.type != b.type) return false;

  final aHas = a.latitude != null && a.longitude != null;
  final bHas = b.latitude != null && b.longitude != null;
  if (aHas && bHas) {
    const eps = 0.0002;
    return (a.latitude! - b.latitude!).abs() < eps &&
        (a.longitude! - b.longitude!).abs() < eps;
  }

  String norm(String s) => s.trim().toLowerCase();
  return norm(a.street).isNotEmpty &&
      norm(a.street) == norm(b.street) &&
      norm(a.city) == norm(b.city);
}

/// Every address this user has saved from this device, kept in full.
class AddressBookLocalDataSource {
  const AddressBookLocalDataSource();

  static const _key = 'address_book_v1';

  Future<List<AddressModel>> readAll() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return [
        for (final e in decoded)
          if (e is Map) _fromMap(e.cast<String, dynamic>()),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> writeAll(List<AddressModel> addresses) async {
    try {
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode([for (final a in addresses) _toMap(a)]),
      );
    } catch (_) {
      // The book only adds recall; failing to write it must never surface.
    }
  }

  Map<String, dynamic> _toMap(AddressModel a) => {
    'id': a.id,
    'title': a.title,
    'type': a.type,
    'fullAddress': a.fullAddress,
    'street': a.street,
    'additionalDetails': a.additionalDetails,
    'city': a.city,
    'state': a.state,
    'zipCode': a.zipCode,
    'latitude': a.latitude,
    'longitude': a.longitude,
    'phone': a.contactPhone,
    'contactName': a.contactName,
  };

  AddressModel _fromMap(Map<String, dynamic> m) => AddressModel(
    id: (m['id'] ?? '').toString(),
    title: (m['title'] ?? '').toString(),
    type: (m['type'] ?? 'Home').toString(),
    fullAddress: (m['fullAddress'] ?? '').toString(),
    street: (m['street'] ?? '').toString(),
    additionalDetails: (m['additionalDetails'] ?? '').toString(),
    city: (m['city'] ?? '').toString(),
    state: (m['state'] ?? '').toString(),
    zipCode: (m['zipCode'] ?? '').toString(),
    latitude: (m['latitude'] as num?)?.toDouble(),
    longitude: (m['longitude'] as num?)?.toDouble(),
    contactPhone: m['phone']?.toString(),
    contactName: m['contactName']?.toString(),
  );
}
