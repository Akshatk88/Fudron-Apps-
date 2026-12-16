import 'package:food_user_application/config/constants/app_constants.dart';

/// Reads latitude/longitude out of a `location`-shaped map.
double? _latLngFrom(Map<String, dynamic> loc, {required bool isLat}) {
  final direct = isLat ? loc['latitude'] : loc['longitude'];
  if (direct != null) return double.tryParse(direct.toString());
  final coordinates = loc['coordinates'];
  if (coordinates is List && coordinates.length > 1) {
    final value = isLat ? coordinates[1] : coordinates[0];
    return double.tryParse(value.toString());
  }
  return null;
}

/// The restaurant's extra packaging charge, from the profile's `extraPackaging:
/// { enabled, amount, required }`.
class ExtraPackagingSettings {
  const ExtraPackagingSettings({
    required this.enabled,
    required this.amount,
    required this.required,
  });

  static const off = ExtraPackagingSettings(
    enabled: false,
    amount: 0,
    required: false,
  );

  factory ExtraPackagingSettings.fromJson(Map<String, dynamic> json) {
    final amount = json['amount'];
    return ExtraPackagingSettings(
      enabled: json['enabled'] == true,
      amount: amount is num
          ? amount.toDouble()
          : double.tryParse('${amount ?? ''}') ?? 0,
      required: json['required'] == true,
    );
  }

  final bool enabled;

  /// Rupees, 0–500.
  final double amount;

  /// Charged on every order; otherwise only when the customer asks for it.
  final bool required;
}

/// The outlet's customer rating (average + number of ratings).
class RestaurantRating {
  const RestaurantRating({required this.rating, required this.totalRatings});

  static const none = RestaurantRating(rating: 0, totalRatings: 0);

  static RestaurantRating? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    final rating = double.tryParse('${raw['rating'] ?? ''}');
    final total = raw['totalRatings'];
    final totalRatings = total is num
        ? total.toInt()
        : int.tryParse('${total ?? ''}');
    if (rating == null && totalRatings == null) return null;
    return RestaurantRating(
      rating: (rating ?? 0).clamp(0, 5).toDouble(),
      totalRatings: (totalRatings ?? 0) < 0 ? 0 : (totalRatings ?? 0),
    );
  }

  final double rating;
  final int totalRatings;

  bool get hasRatings => totalRatings > 0 || rating > 0;
}

class PendingLocationChange {
  const PendingLocationChange({required this.location, required this.address});

  /// Proposed keys that make up the outlet's location.
  static const locationKeys = {
    'location',
    'zoneId',
    'addressLine1',
    'addressLine2',
    'area',
    'city',
    'state',
    'pincode',
    'landmark',
  };

  /// Null when no location change is staged.
  static PendingLocationChange? fromPendingProfileChanges(dynamic raw) {
    if (raw is! Map || raw['hasPendingUpdate'] != true) return null;
    final proposed = raw['proposed'] is Map
        ? Map<String, dynamic>.from(raw['proposed'] as Map)
        : const <String, dynamic>{};
    final changeTypes = raw['changeTypes'] is List
        ? (raw['changeTypes'] as List).map((e) => e.toString()).toSet()
        : const <String>{};
    final staged =
        changeTypes.contains('location') ||
        proposed.keys.any(locationKeys.contains);
    if (!staged) return null;

    final location = proposed['location'] is Map
        ? Map<String, dynamic>.from(proposed['location'] as Map)
        : <String, dynamic>{};
    String part(String key) =>
        (proposed[key] ?? location[key] ?? '').toString().trim();
    final parts = [
      part('addressLine1'),
      part('area'),
      part('city'),
      part('state'),
      part('pincode'),
    ].where((p) => p.isNotEmpty).toList();
    final formatted =
        (location['formattedAddress'] ?? location['address'] ?? '')
            .toString()
            .trim();
    return PendingLocationChange(
      location: location,
      address: parts.isNotEmpty ? parts.join(', ') : formatted,
    );
  }

  /// The proposed `location` object (may be empty for an address-only edit).
  final Map<String, dynamic> location;

  /// Human-readable proposed address; empty when none could be built.
  final String address;
}

class FssaiStatus {
  const FssaiStatus({
    required this.status,
    required this.isBlocked,
    required this.isExpired,
    required this.message,
    this.expiryDate,
    this.daysLeft,
    this.daysExpired = 0,
    this.graceDaysRemaining,
  });

  static FssaiStatus? tryParse(dynamic raw) {
    if (raw is! Map) return null;
    int? asInt(dynamic v) =>
        v is num ? v.toInt() : int.tryParse((v ?? '').toString());
    return FssaiStatus(
      status: (raw['status'] ?? 'unknown').toString(),
      isBlocked: raw['isBlocked'] == true,
      isExpired: raw['isExpired'] == true,
      message: (raw['message'] ?? '').toString().trim(),
      expiryDate: DateTime.tryParse((raw['expiryDate'] ?? '').toString()),
      daysLeft: asInt(raw['daysLeft']),
      daysExpired: asInt(raw['daysExpired']) ?? 0,
      graceDaysRemaining: asInt(raw['graceDaysRemaining']),
    );
  }

  /// valid | expiring_soon | grace | blocked | unknown
  final String status;

  /// Expired beyond the grace window: forced offline, cannot go online until a
  /// renewed FSSAI is approved by admin.
  final bool isBlocked;
  final bool isExpired;

  /// Server-built text for the banner ("expires in 3 days …"); empty for valid
  /// / unknown.
  final String message;
  final DateTime? expiryDate;

  /// Negative once expired.
  final int? daysLeft;
  final int daysExpired;

  /// Days of service left in the grace window (0 = last day).
  final int? graceDaysRemaining;

  bool get isExpiringSoon => status == 'expiring_soon';
  bool get isInGrace => status == 'grace';

  /// Show a banner: reminder window, grace window, or blocked.
  bool get needsAttention =>
      isBlocked || status == 'blocked' || isExpiringSoon || isInGrace;
}

/// The restaurant partner document, as returned by `GET
/// /food/restaurant/current` and (in a lighter shape) inside the OTP verify
/// response's `user` field.
class RestaurantModel {
  RestaurantModel({
    required this.id,
    required this.restaurantName,
    required this.ownerName,
    required this.ownerEmail,
    required this.ownerPhone,
    required this.primaryContactNumber,
    required this.pureVegRestaurant,
    required this.status,
    required this.rejectionReason,
    required this.isAcceptingOrders,
    required this.profileImage,
    required this.addressLine1,
    required this.addressLine2,
    required this.area,
    required this.city,
    required this.state,
    required this.pincode,
    required this.landmark,
    required this.formattedAddress,
    required this.cuisines,
    required this.openDays,
    required this.openingTime,
    required this.closingTime,
    required this.estimatedDeliveryTime,
    required this.panNumber,
    required this.nameOnPan,
    required this.panImage,
    required this.gstRegistered,
    required this.gstNumber,
    required this.gstLegalName,
    required this.gstAddress,
    required this.gstImage,
    required this.fssaiNumber,
    required this.fssaiExpiry,
    required this.fssaiImage,
    required this.accountHolderName,
    required this.accountNumber,
    required this.ifscCode,
    required this.accountType,
    required this.upiId,
    required this.upiQrImage,
    required this.latitude,
    required this.longitude,
    required this.pendingLatitude,
    required this.pendingLongitude,
    required this.locationUpdateStatus,
    required this.locationRejectionReason,
    this.pendingAddress = '',
    required this.zoneId,
    this.zoneName = '',
    this.serviceAreaName = '',
    required this.rating,
    required this.totalRatings,
    required this.restaurantId,
    this.takeawayEnabled = false,
    this.extraPackaging = ExtraPackagingSettings.off,
    this.wasEverApproved = false,
    this.isActive = true,
    this.coverImages = const [],
    this.menuImages = const [],
    this.mediaPendingApproval = false,
    this.fssai,
    this.fssaiPendingApproval = false,
    this.pendingFields = const {},
  });

  factory RestaurantModel.fromJson(Map<String, dynamic> raw) {
    final rawPending = raw['pendingProfileChanges'];
    final json = <String, dynamic>{
      ...raw,
      if (rawPending is Map &&
          rawPending['hasPendingUpdate'] == true &&
          rawPending['proposed'] is Map)
        ...Map<String, dynamic>.from(rawPending['proposed'] as Map),
    };
    double? asDouble(dynamic v) =>
        v == null ? null : double.tryParse(v.toString());
    List<String> asStringList(dynamic v) =>
        v is List ? v.map((e) => e.toString()).toList() : <String>[];
    String fromLocation(Map<String, dynamic> loc, String key) =>
        (loc[key] ?? '').toString();
    String extractImageUrl(dynamic value) {
      if (value == null) return '';
      if (value is Map) return (value['url'] ?? '').toString();
      return value.toString();
    }

    // `coverImages` / `menuImages` are `[{ url, publicId }]` on the profile.
    List<String> imageUrls(dynamic v) => v is List
        ? v.map(extractImageUrl).where((u) => u.isNotEmpty).toList()
        : <String>[];

    final pendingChanges = json['pendingProfileChanges'] is Map
        ? json['pendingProfileChanges'] as Map
        : const {};
    final proposed =
        pendingChanges['hasPendingUpdate'] == true &&
            pendingChanges['proposed'] is Map
        ? Map<String, dynamic>.from(pendingChanges['proposed'] as Map)
        : const <String, dynamic>{};

    final location = json['location'] is Map
        ? Map<String, dynamic>.from(json['location'] as Map)
        : <String, dynamic>{};
    final pendingLocationChange =
        PendingLocationChange.fromPendingProfileChanges(
          raw['pendingProfileChanges'],
        );
    final pendingLocation = json['pendingLocation'] is Map
        ? Map<String, dynamic>.from(json['pendingLocation'] as Map)
        : (pendingLocationChange?.location ?? <String, dynamic>{});
    final legacyLocationStatus = (json['locationUpdateStatus'] ?? '')
        .toString();

    return RestaurantModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      restaurantId: (json['restaurantId'] ?? '').toString(),
      restaurantName: (json['restaurantName'] ?? '').toString(),
      ownerName: (json['ownerName'] ?? '').toString(),
      ownerEmail: (json['ownerEmail'] ?? '').toString(),
      ownerPhone: (json['ownerPhone'] ?? '').toString(),
      primaryContactNumber: (json['primaryContactNumber'] ?? '').toString(),
      pureVegRestaurant: json['pureVegRestaurant'] == true,
      status: (json['status'] ?? 'pending').toString(),
      rejectionReason: (json['rejectionReason'] ?? '').toString(),
      // Backend default is true (schema `default: true`); only an explicit
      // false means offline.
      isAcceptingOrders: json['isAcceptingOrders'] != false,
      // Resolved here once so every logo display gets an absolute URL (a
      // relative /uploads/... path rendered as a blank circle).
      profileImage: AppConstants.resolveMediaUrl(
        extractImageUrl(json['profileImage']),
      ),
      addressLine1: fromLocation(location, 'addressLine1'),
      addressLine2: fromLocation(location, 'addressLine2'),
      area: fromLocation(location, 'area'),
      city: fromLocation(location, 'city'),
      state: fromLocation(location, 'state'),
      pincode: fromLocation(location, 'pincode'),
      landmark: fromLocation(location, 'landmark'),
      formattedAddress:
          location['formattedAddress']?.toString() ??
          location['address']?.toString() ??
          '',
      cuisines: asStringList(json['cuisines']),
      openDays: asStringList(json['openDays']),
      openingTime: (json['openingTime'] ?? '').toString(),
      closingTime: (json['closingTime'] ?? '').toString(),
      estimatedDeliveryTime: (json['estimatedDeliveryTime'] ?? '').toString(),
      panNumber: (json['panNumber'] ?? '').toString(),
      nameOnPan: (json['nameOnPan'] ?? '').toString(),
      panImage: extractImageUrl(json['panImage']),
      gstRegistered: json['gstRegistered'] == true,
      gstNumber: (json['gstNumber'] ?? '').toString(),
      gstLegalName: (json['gstLegalName'] ?? '').toString(),
      gstAddress: (json['gstAddress'] ?? '').toString(),
      gstImage: extractImageUrl(json['gstImage']),
      fssaiNumber: (json['fssaiNumber'] ?? '').toString(),
      fssaiExpiry: (json['fssaiExpiry'] ?? '').toString(),
      fssaiImage: extractImageUrl(json['fssaiImage']),
      accountHolderName: (json['accountHolderName'] ?? '').toString(),
      accountNumber: (json['accountNumber'] ?? '').toString(),
      ifscCode: (json['ifscCode'] ?? '').toString(),
      accountType: (json['accountType'] ?? '').toString(),
      upiId: (json['upiId'] ?? '').toString(),
      upiQrImage: extractImageUrl(json['upiQrImage']),
      latitude: _latLngFrom(location, isLat: true),
      longitude: _latLngFrom(location, isLat: false),
      pendingLatitude: _latLngFrom(pendingLocation, isLat: true),
      pendingLongitude: _latLngFrom(pendingLocation, isLat: false),
      locationUpdateStatus: legacyLocationStatus.isNotEmpty
          ? legacyLocationStatus
          : (pendingLocationChange != null ? 'pending' : ''),
      pendingAddress: pendingLocationChange?.address ?? '',
      // Only a field the profile could carry.
      locationRejectionReason: (json['locationRejectionReason'] ?? '')
          .toString(),
      zoneId: (json['zoneId'] ?? '').toString(),
      zoneName: (json['zoneName'] ?? '').toString(),
      serviceAreaName: (json['serviceAreaName'] ?? '').toString(),
      rating: asDouble(json['rating']) ?? 0,
      totalRatings: (json['totalRatings'] is num)
          ? (json['totalRatings'] as num).toInt()
          : 0,
      takeawayEnabled: json['takeawayEnabled'] == true,
      extraPackaging: json['extraPackaging'] is Map
          ? ExtraPackagingSettings.fromJson(
              Map<String, dynamic>.from(json['extraPackaging'] as Map),
            )
          : ExtraPackagingSettings.off,
      wasEverApproved: json['wasEverApproved'] == true,
      isActive: json['isActive'] != false,
      // For an approved outlet, photo changes are staged in
      // pendingProfileChanges.proposed until admin approval.
      coverImages: proposed.containsKey('coverImages')
          ? imageUrls(proposed['coverImages'])
          : imageUrls(json['coverImages']),
      menuImages: proposed.containsKey('menuImages')
          ? imageUrls(proposed['menuImages'])
          : imageUrls(json['menuImages']),
      mediaPendingApproval:
          proposed.containsKey('coverImages') ||
          proposed.containsKey('menuImages') ||
          proposed.containsKey('profileImage'),
      fssai: FssaiStatus.tryParse(raw['fssai']),
      fssaiPendingApproval:
          proposed.containsKey('fssaiNumber') ||
          proposed.containsKey('fssaiExpiry') ||
          proposed.containsKey('fssaiImage'),
      pendingFields: proposed.keys.toSet(),
    );
  }

  /// The same restaurant with [fssai] replaced.
  RestaurantModel withFssai(FssaiStatus? value) => RestaurantModel(
    id: id,
    restaurantName: restaurantName,
    ownerName: ownerName,
    ownerEmail: ownerEmail,
    ownerPhone: ownerPhone,
    primaryContactNumber: primaryContactNumber,
    pureVegRestaurant: pureVegRestaurant,
    status: status,
    rejectionReason: rejectionReason,
    isAcceptingOrders: isAcceptingOrders,
    profileImage: profileImage,
    addressLine1: addressLine1,
    addressLine2: addressLine2,
    area: area,
    city: city,
    state: state,
    pincode: pincode,
    landmark: landmark,
    formattedAddress: formattedAddress,
    cuisines: cuisines,
    openDays: openDays,
    openingTime: openingTime,
    closingTime: closingTime,
    estimatedDeliveryTime: estimatedDeliveryTime,
    panNumber: panNumber,
    nameOnPan: nameOnPan,
    panImage: panImage,
    gstRegistered: gstRegistered,
    gstNumber: gstNumber,
    gstLegalName: gstLegalName,
    gstAddress: gstAddress,
    gstImage: gstImage,
    fssaiNumber: fssaiNumber,
    fssaiExpiry: fssaiExpiry,
    fssaiImage: fssaiImage,
    accountHolderName: accountHolderName,
    accountNumber: accountNumber,
    ifscCode: ifscCode,
    accountType: accountType,
    upiId: upiId,
    upiQrImage: upiQrImage,
    latitude: latitude,
    longitude: longitude,
    pendingLatitude: pendingLatitude,
    pendingLongitude: pendingLongitude,
    locationUpdateStatus: locationUpdateStatus,
    locationRejectionReason: locationRejectionReason,
    pendingAddress: pendingAddress,
    zoneId: zoneId,
    zoneName: zoneName,
    serviceAreaName: serviceAreaName,
    rating: rating,
    totalRatings: totalRatings,
    restaurantId: restaurantId,
    takeawayEnabled: takeawayEnabled,
    extraPackaging: extraPackaging,
    wasEverApproved: wasEverApproved,
    isActive: isActive,
    coverImages: coverImages,
    menuImages: menuImages,
    mediaPendingApproval: mediaPendingApproval,
    fssai: value,
    fssaiPendingApproval: fssaiPendingApproval,
    pendingFields: pendingFields,
  );

  final String id;
  final String restaurantId;
  final String restaurantName;
  final String ownerName;
  final String ownerEmail;
  final String ownerPhone;
  final String primaryContactNumber;
  final bool pureVegRestaurant;
  final String status;
  final String rejectionReason;
  final bool isAcceptingOrders;
  final String profileImage;

  final String addressLine1;
  final String addressLine2;
  final String area;
  final String city;
  final String state;
  final String pincode;
  final String landmark;
  final String formattedAddress;

  final List<String> cuisines;
  final List<String> openDays;
  final String openingTime;
  final String closingTime;
  final String estimatedDeliveryTime;

  final String panNumber;
  final String nameOnPan;
  final String panImage;
  final bool gstRegistered;
  final String gstNumber;
  final String gstLegalName;
  final String gstAddress;
  final String gstImage;
  final String fssaiNumber;
  final String fssaiExpiry;
  final String fssaiImage;

  final String accountHolderName;
  final String accountNumber;
  final String ifscCode;
  final String accountType;
  final String upiId;
  final String upiQrImage;

  final double? latitude;
  final double? longitude;
  final double? pendingLatitude;
  final double? pendingLongitude;
  final String locationUpdateStatus;
  final String locationRejectionReason;

  /// The address of a location change waiting for admin approval; empty when
  /// none is staged or it carries only coordinates.
  final String pendingAddress;
  final String zoneId;
  final String zoneName;

  /// Optional area inside the zone; empty when none was chosen.
  final String serviceAreaName;

  final double rating;
  final int totalRatings;

  /// This outlet accepts takeaway orders (customer collects at the counter).
  final bool takeawayEnabled;

  /// The outlet's own extra packaging charge (`extraPackaging`).
  final ExtraPackagingSettings extraPackaging;

  /// `wasEverApproved` — the outlet was approved at least once.
  final bool wasEverApproved;
  final bool isActive;

  /// Restaurant photos (`coverImages`) and menu photos (`menuImages`) as URLs.
  final List<String> coverImages;
  final List<String> menuImages;

  /// Photo changes are waiting for admin approval (the lists above are the
  /// proposed ones; customers still see the previous photos until then).
  final bool mediaPendingApproval;

  /// `restaurant.fssai` from `GET /current`; null when the response had none.
  final FssaiStatus? fssai;

  /// An FSSAI update (number / expiry / image) is waiting for admin approval.
  final bool fssaiPendingApproval;

  /// Profile fields whose new value is waiting for admin approval.
  final Set<String> pendingFields;

  /// FSSAI expired beyond the grace window: the server refuses going online.
  bool get isFssaiBlocked => fssai?.isBlocked == true;

  bool get isApproved => status == 'approved';

  bool get hasPanelAccess =>
      isActive && (isApproved || (isPending && wasEverApproved));
  bool get isPending => status == 'pending';
  bool get isRejected => status == 'rejected';
  bool get hasPendingLocationUpdate => locationUpdateStatus == 'pending';

  String get fullAddress {
    final parts = [
      addressLine1,
      area,
      city,
      state,
      pincode,
    ].where((p) => p.trim().isNotEmpty).toList();
    return parts.isEmpty ? formattedAddress : parts.join(', ');
  }
}
