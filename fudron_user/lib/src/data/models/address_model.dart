class AddressModel {
  final String id;
  final String title;
  final String fullAddress;
  final String type; // 'Home', 'Office', 'Other'
  final bool isDefault;
  final String? contactName;
  final String? contactPhone;

  final String street;

  /// Building / floor / flat and area — the parts the server keeps separately
  /// from the street.
  final String additionalDetails;
  final String city;
  final String state;
  final String zipCode;
  final double? latitude;
  final double? longitude;

  const AddressModel({
    required this.id,
    required this.title,
    required this.fullAddress,
    required this.type,
    this.isDefault = false,
    this.contactName,
    this.contactPhone,
    this.street = '',
    this.additionalDetails = '',
    this.city = '',
    this.state = '',
    this.zipCode = '',
    this.latitude,
    this.longitude,
  });

  /// Maps `GET/POST /food/user/addresses`.
  factory AddressModel.fromApi(Map<String, dynamic> json) {
    final parts = [
      json['street'],
      json['additionalDetails'],
      json['city'],
      json['state'],
      json['zipCode'],
    ].whereType<String>().where((e) => e.trim().isNotEmpty).toList();

    return AddressModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: _firstNonEmpty([json['name'], json['label']], 'Home'),
      fullAddress: parts.join(', '),
      type: (json['label'] ?? 'Home').toString(),
      isDefault: json['isDefault'] as bool? ?? false,
      contactPhone: json['phone']?.toString(),
      street: (json['street'] ?? '').toString(),
      additionalDetails: (json['additionalDetails'] ?? '').toString(),
      city: (json['city'] ?? '').toString(),
      state: (json['state'] ?? '').toString(),
      zipCode: (json['zipCode'] ?? '').toString(),
      latitude: _coord(json, 1) ?? (json['latitude'] as num?)?.toDouble(),
      longitude: _coord(json, 0) ?? (json['longitude'] as num?)?.toDouble(),
    );
  }

  static double? _coord(Map<String, dynamic> json, int index) {
    final location = json['location'];
    if (location is! Map) return null;
    final coords = location['coordinates'];
    if (coords is! List || coords.length < 2) return null;
    final v = coords[index];
    return v is num ? v.toDouble() : null;
  }

  /// Body for POST/PATCH /food/user/addresses (flat coordinates).
  Map<String, dynamic> toApiPayload() => {
    'label': type,
    // The name typed in "Save address as"; empty when it is just the type.
    'name': title.trim() == type ? '' : title.trim(),
    'street': street,
    'additionalDetails': additionalDetails,
    'city': city,
    'state': state,
    'zipCode': zipCode,
    'phone': ?contactPhone,
    'latitude': ?latitude,
    'longitude': ?longitude,
  };

  static String _orderLabel(String type) {
    switch (type.trim().toLowerCase()) {
      case 'home':
        return 'Home';
      case 'office':
      case 'work':
        return 'Office';
      case 'current location':
        return 'Current Location';
      default:
        return 'Other';
    }
  }

  static String _firstNonEmpty(List<Object?> values, String fallback) {
    for (final v in values) {
      final s = v?.toString().trim() ?? '';
      if (s.isNotEmpty) return s;
    }
    return fallback;
  }

  /// Body for the order payload's `address` (GeoJSON `[lng, lat]`).
  Map<String, dynamic> toOrderPayload({String? customerName}) => {
    if (id.isNotEmpty && !id.startsWith('local:')) '_id': id,
    'label': _orderLabel(type),
    'name': ?customerName,
    'street': street.trim().isNotEmpty
        ? street
        : (additionalDetails.trim().isNotEmpty
              ? additionalDetails
              : fullAddress),
    if (additionalDetails.trim().isNotEmpty)
      'additionalDetails': additionalDetails,
    'city': city,
    'state': state,
    'zipCode': zipCode,
    'phone': ?contactPhone,
    if (latitude != null && longitude != null)
      'location': {
        'type': 'Point',
        'coordinates': [longitude, latitude],
      },
  };

  AddressModel copyWith({
    String? id,
    String? title,
    String? fullAddress,
    String? type,
    bool? isDefault,
    String? contactName,
    String? contactPhone,
    String? additionalDetails,
  }) {
    // Every field is carried over.
    return AddressModel(
      id: id ?? this.id,
      title: title ?? this.title,
      fullAddress: fullAddress ?? this.fullAddress,
      type: type ?? this.type,
      isDefault: isDefault ?? this.isDefault,
      contactName: contactName ?? this.contactName,
      contactPhone: contactPhone ?? this.contactPhone,
      street: street,
      additionalDetails: additionalDetails ?? this.additionalDetails,
      city: city,
      state: state,
      zipCode: zipCode,
      latitude: latitude,
      longitude: longitude,
    );
  }
}
