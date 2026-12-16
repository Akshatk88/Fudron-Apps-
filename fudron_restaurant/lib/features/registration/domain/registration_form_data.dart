import 'dart:io';

import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:food_user_application/features/zones/domain/zone_model.dart';

// Same rules as the web onboarding (Frontend/src/modules/Food/pages/restaurant/
// Onboarding.jsx).
final panNumberRegex = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
final gstNumberRegex = RegExp(
  r'^[0-9]{2}[A-Z]{5}[0-9]{4}[A-Z][1-9A-Z]Z[0-9A-Z]$',
);
final fssaiNumberRegex = RegExp(r'^\d{14}$');

/// PAN / FSSAI / GST check for editing compliance details after onboarding
/// (Outlet info).
String? complianceError({
  required String pan,
  required String fssai,
  required bool gstRegistered,
  required String gst,
}) {
  final p = pan.trim().toUpperCase();
  if (p.isNotEmpty && !panNumberRegex.hasMatch(p)) {
    return 'PAN number must be valid (e.g., ABCDE1234F)';
  }
  final f = fssai.trim();
  if (f.isEmpty) return 'FSSAI number is required';
  if (!fssaiNumberRegex.hasMatch(f)) {
    return 'FSSAI number must contain exactly 14 digits';
  }
  if (gstRegistered) {
    final g = gst.trim().toUpperCase();
    if (g.isEmpty) return 'GST number is required when GST registered';
    if (!gstNumberRegex.hasMatch(g)) {
      return 'GST number must be a valid 15-character GSTIN';
    }
  }
  return null;
}

String? complianceEditError({
  String? pan,
  String? fssai,
  String? gst,
  String? gstLegalName,
  bool gstSwitchedOn = false,
  bool gstDetailsComplete = true,
}) {
  if (pan != null && !panNumberRegex.hasMatch(pan.trim().toUpperCase())) {
    return 'PAN number must be valid (e.g., ABCDE1234F)';
  }
  if (gstSwitchedOn && !gstDetailsComplete) {
    return 'GST number, legal name, address and certificate are required';
  }
  if (gst != null && !gstNumberRegex.hasMatch(gst.trim().toUpperCase())) {
    return 'GST number must be a valid 15-character GSTIN';
  }
  if (gstLegalName != null && !lettersOnlyRegex.hasMatch(gstLegalName.trim())) {
    return 'GST legal name must contain only letters';
  }
  if (fssai != null && !fssaiNumberRegex.hasMatch(fssai.trim())) {
    return 'FSSAI number must contain exactly 14 digits';
  }
  return null;
}

final upiIdRegex = RegExp(r'^[A-Za-z0-9._-]{2,}@[A-Za-z][A-Za-z0-9]+$');
final bankAccountNumberRegex = RegExp(r'^\d{9,18}$');
final ifscCodeRegex = RegExp(r'^[A-Z0-9]{11}$');
final lettersOnlyRegex = RegExp(r'^[A-Za-z ]+$');
final indianPhoneRegex = RegExp(r'^[6-9]\d{9}$');

/// The web's EMAIL_REGEX, rewritten without its nested quantifier.
final _emailRegex = RegExp(
  r'^[A-Za-z0-9]+(?:[._%+-][A-Za-z0-9]+)*@[A-Za-z0-9-]+\.[A-Za-z]{2,}$',
);

bool isValidOnboardingEmail(String raw) {
  final email = raw.trim();
  if (!_emailRegex.hasMatch(email) || email.contains('..')) return false;
  final domain = email.toLowerCase().split('@').last;
  final parts = domain.split('.');
  final tld = parts.last;
  if (tld.isEmpty) return false;
  // Typo endings like ".comm" and fake ones like ".innnn" (web:
  // hasSuspiciousEmailTld).
  if (RegExp(r'^com+$').hasMatch(tld) && tld != 'com') return false;
  if (RegExp(r'(.)\1{2,}').hasMatch(tld)) return false;
  // Repeated domain parts like ".com.com".
  if (parts.length >= 2 && parts[parts.length - 1] == parts[parts.length - 2]) {
    return false;
  }
  return true;
}

String todayYmd() {
  final now = DateTime.now();
  return '${now.year.toString().padLeft(4, '0')}-'
      '${now.month.toString().padLeft(2, '0')}-'
      '${now.day.toString().padLeft(2, '0')}';
}

/// web `@food/constants/cuisines` CUISINE_OPTIONS / MAX_CUISINES (the server
/// only normalises the list, shared/cuisines.js; the limits are the web's).
const cuisineOptions = [
  'North Indian',
  'South Indian',
  'Chinese',
  'Italian',
  'Bakery',
  'Cafe',
];
const maxCuisines = 3;

/// Keeps the known cuisines of a saved list, folding the retired Pizza / Burger
/// into Italian as the server does (normalizeCuisines).
List<String> sanitizeCuisines(Iterable<dynamic> raw) {
  final out = <String>[];
  for (final v in raw) {
    var c = v.toString().trim();
    if (const [
      'pizza',
      'pizzas',
      'burger',
      'burgers',
    ].contains(c.toLowerCase())) {
      c = 'Italian';
    }
    final known = cuisineOptions.where(
      (o) => o.toLowerCase() == c.toLowerCase(),
    );
    if (known.isEmpty || out.contains(known.first)) continue;
    out.add(known.first);
    if (out.length == maxCuisines) break;
  }
  return out;
}

int? timeToMinutes(String hhmm) {
  final parts = hhmm.split(':');
  if (parts.length != 2) return null;
  final h = int.tryParse(parts[0]);
  final m = int.tryParse(parts[1]);
  if (h == null || m == null) return null;
  return h * 60 + m;
}

/// One image slot: a local pick ([file]) and/or the copy the server already
/// holds ([url], from a saved onboarding draft).
class OnboardingImage {
  OnboardingImage({this.file, this.url});

  final XFile? file;
  String? url;

  // Kept for the tile widgets' overlay; nothing uploads in the background now.
  bool uploading = false;
  String? error;

  bool get hasFile => file != null;
  bool get hasUrl => (url ?? '').isNotEmpty;
  bool get isReady => hasFile || hasUrl;
}

DioMediaType _imageType(String name) {
  final ext = name.split('.').last.toLowerCase();
  return switch (ext) {
    'png' => DioMediaType('image', 'png'),
    'webp' => DioMediaType('image', 'webp'),
    'heic' => DioMediaType('image', 'heic'),
    'heif' => DioMediaType('image', 'heif'),
    _ => DioMediaType('image', 'jpeg'),
  };
}

Future<MultipartFile> _part(XFile file, String fallbackName) async {
  final name = file.name.contains('.') ? file.name : '$fallbackName.jpg';
  return MultipartFile.fromBytes(
    await file.readAsBytes(),
    filename: name,
    contentType: _imageType(name),
  );
}

/// A plan from `/food/admin/restaurant-subscription-settings/public`.
class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.label,
    required this.basePrice,
    this.gmvMin,
    this.gmvMax,
  });

  final String id;
  final String label;
  final double basePrice;
  final double? gmvMin;
  final double? gmvMax;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    double? n(dynamic v) => v == null ? null : double.tryParse(v.toString());
    return SubscriptionPlan(
      id: json['id']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      basePrice: n(json['basePrice']) ?? 0,
      gmvMin: n(json['gmvMin']),
      gmvMax: n(json['gmvMax']),
    );
  }
}

class SubscriptionSettings {
  const SubscriptionSettings({
    this.plans = const [],
    this.gstRate = 0,
    this.onboardingFee = 0,
  });

  final List<SubscriptionPlan> plans;
  final double gstRate;
  final double onboardingFee;

  double get onboardingFeeAmount => onboardingFee < 0 ? 0 : onboardingFee;
  double get onboardingFeeGst =>
      (onboardingFeeAmount * gstRate * 100).round() / 100;
  double get onboardingFeeTotal => onboardingFeeAmount + onboardingFeeGst;
  bool get requiresOnboardingFee => onboardingFeeAmount > 0;

  /// From `GET /common/onboarding-fees/public` → `RESTAURANT: { price, isActive
  /// }`.
  factory SubscriptionSettings.fromOnboardingFee(Map<String, dynamic> json) {
    final price = double.tryParse('${json['price']}') ?? 0;
    return SubscriptionSettings(
      gstRate: 0,
      onboardingFee: json['isActive'] == true && price > 0 ? price : 0,
    );
  }

  factory SubscriptionSettings.fromJson(Map<String, dynamic> json) {
    final catalog = json['planCatalog'];
    final rawPlans = catalog is Map ? catalog['plans'] : null;
    return SubscriptionSettings(
      plans: rawPlans is List
          ? rawPlans
                .whereType<Map>()
                .map(
                  (p) =>
                      SubscriptionPlan.fromJson(Map<String, dynamic>.from(p)),
                )
                .toList()
          : const [],
      gstRate: double.tryParse('${json['gstRate']}') ?? 0,
      onboardingFee: double.tryParse('${json['onboardingFee']}') ?? 0,
    );
  }
}

/// Everything collected across the 4-step wizard, in the same steps as the web:
/// 1 Restaurant Info, 2 Menu & Hours, 3 Legal Documents, 4 Subscription.
class RegistrationFormData {
  // Step 1 — restaurant, owner, location
  String restaurantName = '';
  bool? pureVegRestaurant;
  String ownerName = '';
  String ownerEmail = '';
  String ownerPhone = '';
  String primaryContactNumber = '';
  String addressLine1 = '';
  String addressLine2 = '';
  String area = '';
  String city = '';
  String state = '';
  String pincode = '';
  String landmark = '';
  String formattedAddress = '';
  double? latitude;
  double? longitude;
  String zoneId = '';
  String zoneName = '';

  /// Optional data tag inside the zone; empty when none is chosen.
  String serviceAreaId = '';

  /// The zone's areas, reloaded with the zone (not part of the draft).
  List<ZoneModel> serviceAreas = const [];

  /// 'idle' | 'loading' | 'loaded' | 'error'
  String serviceAreasStatus = 'idle';

  ZoneModel? get selectedServiceArea {
    for (final a in serviceAreas) {
      if (a.id == serviceAreaId) return a;
    }
    return null;
  }

  /// True once a searched place / current location filled the address; the
  /// autofilled fields are then read-only, as on the web.
  bool addressLocked = false;

  /// 'idle' | 'detecting' | 'in_zone' | 'out_of_zone' | 'error'
  String zoneStatus = 'idle';

  // Step 2 — menu & hours
  List<OnboardingImage> menuImages = [];
  List<String> cuisines = [];
  OnboardingImage? profileImage;
  String openingTime = '';
  String closingTime = '';
  String estimatedDeliveryTime = '';

  /// Minimum estimated delivery time, in minutes.
  static const minDeliveryMinutes = 10;

  /// Null when [value] is a valid estimate ("25-30 mins", "30 mins", "45").
  static String? estimatedDeliveryTimeError(String value) {
    final v = value.trim();
    if (v.isEmpty) return 'Estimated delivery time is required';
    final nums = RegExp(
      r'\d+',
    ).allMatches(v).map((m) => int.parse(m.group(0)!)).toList();
    if (nums.isEmpty) {
      return 'Enter the delivery time in minutes, e.g. 25-30 mins';
    }
    if (nums.any((n) => n < minDeliveryMinutes)) {
      return 'Estimated delivery time must be at least $minDeliveryMinutes mins';
    }
    if (nums.length >= 2 && nums[1] < nums[0]) {
      return 'In a range the second time must be more than the first (e.g. 25-30 mins)';
    }
    return null;
  }

  List<String> openDays = [];

  // Step 3 — legal documents & bank
  String panNumber = '';
  String nameOnPan = '';
  OnboardingImage? panImage;
  bool gstRegistered = false;
  String gstNumber = '';
  String gstLegalName = '';
  String gstAddress = '';
  OnboardingImage? gstImage;
  String fssaiNumber = '';
  String fssaiExpiry = '';
  OnboardingImage? fssaiImage;
  String accountNumber = '';
  String confirmAccountNumber = '';
  String ifscCode = '';
  String accountType = ''; // 'Saving' | 'Current'
  String accountHolderName = '';

  // Step 4 — subscription / onboarding fee
  bool onboardingFeePaid = false;
  String razorpayOrderId = '';
  String razorpayPaymentId = '';
  String razorpaySignature = '';

  /// Same messages and order as the web's validateStep1..3.
  List<String> errorsForStep(int step) {
    switch (step) {
      case 0:
        return [
          if (restaurantName.trim().isEmpty) 'Restaurant name is required',
          if (pureVegRestaurant == null)
            'Please select whether your restaurant is pure veg',
          if (ownerName.trim().isEmpty)
            'Owner name is required'
          else if (!lettersOnlyRegex.hasMatch(ownerName.trim()))
            'Owner name must contain only letters',
          if (ownerEmail.trim().isEmpty)
            'Owner email is required'
          else if (!isValidOnboardingEmail(ownerEmail))
            'Please enter a valid email address',
          if (ownerPhone.trim().isEmpty)
            'Primary contact number is required'
          else if (!indianPhoneRegex.hasMatch(ownerPhone.trim()))
            'Please enter a valid 10-digit primary contact number',
          if (primaryContactNumber.trim().isEmpty)
            'Secondary contact number is required'
          else if (!indianPhoneRegex.hasMatch(primaryContactNumber.trim()))
            'Please enter a valid 10-digit secondary contact number',
          // Server requires latitude/longitude inside the zone polygon.
          if (latitude == null || longitude == null)
            'Please pin your restaurant location on the map',
          if (zoneId.trim().isEmpty) 'Service zone is required',
          if (zoneStatus == 'out_of_zone')
            'No active zone found at this location',
          if (area.trim().isEmpty) 'Area/Sector/Locality is required',
          if (city.trim().isEmpty) 'City is required',
        ];
      case 1:
        final open = timeToMinutes(openingTime);
        final close = timeToMinutes(closingTime);
        return [
          if (!menuImages.any((i) => i.isReady))
            'At least one menu image is required',
          if (profileImage?.isReady != true)
            'Restaurant profile image is required',
          if (cuisines.isEmpty) 'Please select at least one cuisine',
          if (openingTime.trim().isEmpty) 'Opening time is required',
          if (closingTime.trim().isEmpty) 'Closing time is required',
          if (open != null && close != null && open == close)
            'Opening time and closing time cannot be same',
          if (open != null && close != null && close < open)
            'Closing time cannot be less than opening time',
          if (openDays.isEmpty) 'Please select at least one open day',
          ?estimatedDeliveryTimeError(estimatedDeliveryTime),
        ];
      case 2:
        final pan = panNumber.trim().toUpperCase();
        final gst = gstNumber.trim().toUpperCase();
        final ifsc = ifscCode.trim().toUpperCase();
        return [
          if (pan.isEmpty)
            'PAN number is required'
          else if (!panNumberRegex.hasMatch(pan))
            'PAN number must be valid (e.g., ABCDE1234F)',
          if (nameOnPan.trim().isEmpty) 'Name on PAN is required',
          if (panImage?.isReady != true) 'PAN image is required',
          if (fssaiNumber.trim().isEmpty)
            'FSSAI number is required'
          else if (!fssaiNumberRegex.hasMatch(fssaiNumber.trim()))
            'FSSAI number must contain exactly 14 digits',
          if (fssaiExpiry.trim().isEmpty)
            'FSSAI expiry date is required'
          else if (fssaiExpiry.compareTo(todayYmd()) < 0)
            'FSSAI expiry date cannot be in the past',
          if (fssaiImage?.isReady != true) 'FSSAI image is required',
          if (gstRegistered) ...[
            if (gst.isEmpty)
              'GST number is required when GST registered'
            else if (!gstNumberRegex.hasMatch(gst))
              'GST number must be a valid 15-character GSTIN',
            if (gstLegalName.trim().isEmpty)
              'GST legal name is required when GST registered'
            else if (!lettersOnlyRegex.hasMatch(gstLegalName.trim()))
              'GST legal name must contain only letters',
            if (gstAddress.trim().isEmpty)
              'GST registered address is required when GST registered',
            if (gstImage?.isReady != true)
              'GST image is required when GST registered',
          ],
          if (accountNumber.trim().isEmpty)
            'Account number is required'
          else if (!bankAccountNumberRegex.hasMatch(accountNumber.trim()))
            'Account number must contain 9 to 18 digits only',
          if (confirmAccountNumber.trim().isEmpty)
            'Please confirm your account number'
          else if (!bankAccountNumberRegex.hasMatch(
            confirmAccountNumber.trim(),
          ))
            'Confirm account number must contain 9 to 18 digits only',
          if (accountNumber.isNotEmpty &&
              confirmAccountNumber.isNotEmpty &&
              accountNumber != confirmAccountNumber)
            'Account number and confirmation do not match',
          if (ifsc.isEmpty)
            'IFSC code is required'
          else if (!ifscCodeRegex.hasMatch(ifsc))
            'IFSC code must contain exactly 11 alphanumeric characters',
          if (accountHolderName.trim().isEmpty)
            'Account holder name is required'
          else if (!lettersOnlyRegex.hasMatch(accountHolderName.trim()))
            'Account holder name must contain only letters',
          if (accountType.trim().isEmpty)
            'Account type is required'
          else if (!['Saving', 'Current'].contains(accountType.trim()))
            'Account type must be either Saving or Current',
        ];
      default:
        return const [];
    }
  }

  // Request bodies, exactly as the live web onboarding builds them

  Map<String, String> _step1Fields() => {
    'restaurantName': restaurantName.trim(),
    'pureVegRestaurant': pureVegRestaurant == true ? 'true' : 'false',
    'ownerName': ownerName.trim(),
    'ownerEmail': ownerEmail.trim(),
    'primaryContactNumber': primaryContactNumber.trim(),
    'zoneId': zoneId.trim(),
    'serviceAreaId': serviceAreaId.trim(),
    'addressLine1': addressLine1.trim(),
    'addressLine2': addressLine2.trim(),
    'area': area.trim(),
    'city': city.trim(),
    'state': state.trim(),
    'pincode': pincode.trim(),
    'landmark': landmark.trim(),
    'formattedAddress': formattedAddress.trim(),
    'latitude': latitude?.toStringAsFixed(6) ?? '',
    'longitude': longitude?.toStringAsFixed(6) ?? '',
    'ref': '',
  };

  Map<String, String> _step2Fields() => {
    'cuisines': cuisines.join(','),
    'openingTime': openingTime,
    'closingTime': closingTime,
    'openDays': openDays.join(','),
  };

  Map<String, String> _step3Fields() => {
    'panNumber': panNumber.trim().toUpperCase(),
    'nameOnPan': nameOnPan.trim(),
    'gstRegistered': gstRegistered ? 'true' : 'false',
    if (gstRegistered) ...{
      'gstNumber': gstNumber.trim().toUpperCase(),
      'gstLegalName': gstLegalName.trim(),
      'gstAddress': gstAddress.trim(),
    },
    'fssaiNumber': fssaiNumber.trim(),
    'fssaiExpiry': fssaiExpiry,
    'accountNumber': accountNumber.trim(),
    'ifscCode': ifscCode.trim().toUpperCase(),
    'accountHolderName': accountHolderName.trim(),
    'accountType': accountType,
  };

  /// Adds the picked files of [step] (1-based) as multipart parts.
  Future<void> _addStepFiles(FormData data, int step) async {
    Future<void> add(String key, OnboardingImage? img) async {
      if (img?.file != null) {
        data.files.add(MapEntry(key, await _part(img!.file!, key)));
      }
    }

    if (step == 2) {
      for (final img in menuImages) {
        await add('menuImages', img);
      }
      await add('profileImage', profileImage);
    } else if (step == 3) {
      await add('panImage', panImage);
      if (gstRegistered) await add('gstImage', gstImage);
      await add('fssaiImage', fssaiImage);
    }
  }

  /// web `xt(step)`: body for `POST /food/restaurant/onboarding/step/{step}`,
  /// sent when Continue is pressed on steps 1-3.
  Future<FormData> stepFormData(int step) async {
    final data = FormData();
    final fields = <String, String>{
      'ownerPhone': ownerPhone.trim(),
      if (step == 1) ..._step1Fields(),
      if (step == 2) ..._step2Fields(),
      if (step == 3) ..._step3Fields(),
    };
    data.fields.addAll(fields.entries);
    await _addStepFiles(data, step);
    return data;
  }

  /// web final submit: `POST /food/restaurant/register` with every field and
  /// every picked file.
  Future<FormData> registerFormData() async {
    final data = FormData();
    final images = [
      ...menuImages,
      profileImage,
      panImage,
      if (gstRegistered) gstImage,
      fssaiImage,
    ].whereType<OnboardingImage>();
    final usesServerCopies = images.any((i) => !i.hasFile && i.hasUrl);

    final map = <String, String>{
      ..._step1Fields(),
      'ownerPhone': ownerPhone.trim(),
      ..._step2Fields(),
      ..._step3Fields(),
      'estimatedDeliveryTime': estimatedDeliveryTime.trim(),
      if (usesServerCopies) 'finalizeOnboarding': 'true',
    };

    if (onboardingFeePaid) {
      map.addAll({
        if (razorpayOrderId.isNotEmpty) 'razorpayOrderId': razorpayOrderId,
        if (razorpayPaymentId.isNotEmpty)
          'razorpayPaymentId': razorpayPaymentId,
        if (razorpaySignature.isNotEmpty)
          'razorpaySignature': razorpaySignature,
      });
    }

    data.fields.addAll(map.entries);
    await _addStepFiles(data, 2);
    await _addStepFiles(data, 3);
    return data;
  }

  /// Fills empty fields from the server's saved onboarding draft (`GET
  /// /food/restaurant/onboarding/draft`), as the web does on resume.
  void applyServerDraft(Map<String, dynamic> r) {
    String s(dynamic v) => v == null ? '' : v.toString();
    String pick(String current, dynamic v) =>
        current.isNotEmpty ? current : s(v).trim();
    String? urlOf(dynamic v) {
      if (v is String && v.isNotEmpty) return v;
      if (v is Map) {
        return s(v['url'] ?? v['secure_url']).isEmpty
            ? null
            : s(v['url'] ?? v['secure_url']);
      }
      return null;
    }

    final loc = r['location'] is Map ? r['location'] as Map : const {};
    restaurantName = pick(restaurantName, r['restaurantName']);
    if (pureVegRestaurant == null && r['pureVegRestaurant'] is bool) {
      pureVegRestaurant = r['pureVegRestaurant'] as bool;
    }
    ownerName = pick(ownerName, r['ownerName']);
    ownerEmail = pick(ownerEmail, r['ownerEmail']);
    primaryContactNumber = pick(
      primaryContactNumber,
      r['primaryContactNumber'],
    );
    if (zoneId.isEmpty) {
      final z = r['zoneId'];
      zoneId = z is Map ? s(z['_id'] ?? z['id']) : s(z);
      if (z is Map) zoneName = s(z['name'] ?? z['zoneName']);
      if (zoneId.isNotEmpty) zoneStatus = 'in_zone';
      final a = r['serviceAreaId'];
      serviceAreaId = a is Map ? s(a['_id'] ?? a['id']) : s(a);
    }
    if (latitude == null) {
      latitude = double.tryParse(s(loc['latitude'] ?? r['latitude']));
      longitude = double.tryParse(s(loc['longitude'] ?? r['longitude']));
      final coords = loc['coordinates'];
      if (latitude == null && coords is List && coords.length >= 2) {
        longitude = double.tryParse(s(coords[0]));
        latitude = double.tryParse(s(coords[1]));
      }
    }
    addressLine1 = pick(addressLine1, loc['addressLine1'] ?? r['addressLine1']);
    addressLine2 = pick(addressLine2, loc['addressLine2'] ?? r['addressLine2']);
    area = pick(area, loc['area'] ?? r['area']);
    city = pick(city, loc['city'] ?? r['city']);
    state = pick(state, loc['state'] ?? r['state']);
    pincode = pick(pincode, loc['pincode'] ?? r['pincode']);
    landmark = pick(landmark, loc['landmark'] ?? r['landmark']);
    formattedAddress = pick(
      formattedAddress,
      loc['formattedAddress'] ?? r['formattedAddress'],
    );
    if (latitude != null && area.isNotEmpty) addressLocked = true;

    openingTime = pick(openingTime, r['openingTime']);
    closingTime = pick(closingTime, r['closingTime']);
    estimatedDeliveryTime = pick(
      estimatedDeliveryTime,
      r['estimatedDeliveryTime'],
    );
    if (cuisines.isEmpty && r['cuisines'] is List) {
      cuisines = sanitizeCuisines(r['cuisines'] as List);
    }
    if (openDays.isEmpty && r['openDays'] is List) {
      openDays = (r['openDays'] as List).map((e) => e.toString()).toList();
    }
    if (menuImages.isEmpty && r['menuImages'] is List) {
      menuImages = (r['menuImages'] as List)
          .map(urlOf)
          .whereType<String>()
          .map((u) => OnboardingImage(url: u))
          .toList();
    }
    OnboardingImage? img(OnboardingImage? current, dynamic v) {
      if (current != null) return current;
      final u = urlOf(v);
      return u == null ? null : OnboardingImage(url: u);
    }

    profileImage = img(profileImage, r['profileImage']);
    panNumber = pick(panNumber, r['panNumber']);
    nameOnPan = pick(nameOnPan, r['nameOnPan']);
    panImage = img(panImage, r['panImage']);
    if (r['gstRegistered'] == true) gstRegistered = true;
    gstNumber = pick(gstNumber, r['gstNumber']);
    gstLegalName = pick(gstLegalName, r['gstLegalName']);
    gstAddress = pick(gstAddress, r['gstAddress']);
    gstImage = img(gstImage, r['gstImage']);
    fssaiNumber = pick(fssaiNumber, r['fssaiNumber']);
    if (fssaiExpiry.isEmpty && s(r['fssaiExpiry']).isNotEmpty) {
      fssaiExpiry = s(r['fssaiExpiry']).split('T').first;
    }
    fssaiImage = img(fssaiImage, r['fssaiImage']);
    accountNumber = pick(accountNumber, r['accountNumber']);
    ifscCode = pick(ifscCode, r['ifscCode']);
    accountHolderName = pick(accountHolderName, r['accountHolderName']);
    if (accountType.isEmpty) {
      final t = s(r['accountType']).toLowerCase();
      accountType = t.startsWith('sav')
          ? 'Saving'
          : t.startsWith('cur')
          ? 'Current'
          : '';
    }
  }

  Map<String, dynamic> toDraftJson(int currentStep) {
    Map<String, String?>? u(OnboardingImage? i) =>
        i == null || !i.isReady ? null : {'path': i.file?.path, 'url': i.url};
    return {
      'currentStep': currentStep,
      'timestamp': DateTime.now().millisecondsSinceEpoch,
      'restaurantName': restaurantName,
      'pureVegRestaurant': pureVegRestaurant,
      'ownerName': ownerName,
      'ownerEmail': ownerEmail,
      'ownerPhone': ownerPhone,
      'primaryContactNumber': primaryContactNumber,
      'addressLine1': addressLine1,
      'addressLine2': addressLine2,
      'area': area,
      'city': city,
      'state': state,
      'pincode': pincode,
      'landmark': landmark,
      'formattedAddress': formattedAddress,
      'latitude': latitude,
      'longitude': longitude,
      'zoneId': zoneId,
      'zoneName': zoneName,
      'serviceAreaId': serviceAreaId,
      'zoneStatus': zoneStatus == 'detecting' ? 'idle' : zoneStatus,
      'addressLocked': addressLocked,
      'menuImages': menuImages.where((i) => i.isReady).map(u).toList(),
      'profileImage': u(profileImage),
      'openingTime': openingTime,
      'closingTime': closingTime,
      'estimatedDeliveryTime': estimatedDeliveryTime,
      'openDays': openDays,
      'cuisines': cuisines,
      'panNumber': panNumber,
      'nameOnPan': nameOnPan,
      'panImage': u(panImage),
      'gstRegistered': gstRegistered,
      'gstNumber': gstNumber,
      'gstLegalName': gstLegalName,
      'gstAddress': gstAddress,
      'gstImage': u(gstImage),
      'fssaiNumber': fssaiNumber,
      'fssaiExpiry': fssaiExpiry,
      'fssaiImage': u(fssaiImage),
      'accountNumber': accountNumber,
      'confirmAccountNumber': confirmAccountNumber,
      'ifscCode': ifscCode,
      'accountType': accountType,
      'accountHolderName': accountHolderName,
      'onboardingFeePaid': onboardingFeePaid,
      'razorpayOrderId': razorpayOrderId,
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
    };
  }

  /// Restores a draft into this form.
  int applyDraft(Map<String, dynamic> d) {
    String s(String k) => d[k]?.toString() ?? '';
    double? n(String k) => d[k] == null ? null : double.tryParse('${d[k]}');
    OnboardingImage? fromJson(dynamic v) {
      if (v is String) return v.isEmpty ? null : OnboardingImage(url: v);
      if (v is! Map) return null;
      final path = v['path']?.toString() ?? '';
      final url = v['url']?.toString() ?? '';
      final file = path.isNotEmpty && File(path).existsSync()
          ? XFile(path)
          : null;
      if (file == null && url.isEmpty) return null;
      return OnboardingImage(file: file, url: url.isEmpty ? null : url);
    }

    OnboardingImage? img(String k) => fromJson(d[k]);

    restaurantName = s('restaurantName');
    pureVegRestaurant = d['pureVegRestaurant'] is bool
        ? d['pureVegRestaurant'] as bool
        : null;
    ownerName = s('ownerName');
    ownerEmail = s('ownerEmail');
    primaryContactNumber = s('primaryContactNumber');
    addressLine1 = s('addressLine1');
    addressLine2 = s('addressLine2');
    area = s('area');
    city = s('city');
    state = s('state');
    pincode = s('pincode');
    landmark = s('landmark');
    formattedAddress = s('formattedAddress');
    latitude = n('latitude');
    longitude = n('longitude');
    zoneId = s('zoneId');
    zoneName = s('zoneName');
    serviceAreaId = s('serviceAreaId');
    zoneStatus = s('zoneStatus').isEmpty ? 'idle' : s('zoneStatus');
    addressLocked = d['addressLocked'] == true;
    menuImages = (d['menuImages'] is List ? d['menuImages'] as List : const [])
        .map(fromJson)
        .whereType<OnboardingImage>()
        .toList();
    profileImage = img('profileImage');
    openingTime = s('openingTime');
    closingTime = s('closingTime');
    estimatedDeliveryTime = s('estimatedDeliveryTime');
    openDays = (d['openDays'] is List ? d['openDays'] as List : const [])
        .map((e) => e.toString())
        .toList();
    cuisines = sanitizeCuisines(
      d['cuisines'] is List ? d['cuisines'] as List : const [],
    );
    panNumber = s('panNumber');
    nameOnPan = s('nameOnPan');
    panImage = img('panImage');
    gstRegistered = d['gstRegistered'] == true;
    gstNumber = s('gstNumber');
    gstLegalName = s('gstLegalName');
    gstAddress = s('gstAddress');
    gstImage = img('gstImage');
    fssaiNumber = s('fssaiNumber');
    fssaiExpiry = s('fssaiExpiry');
    fssaiImage = img('fssaiImage');
    accountNumber = s('accountNumber');
    confirmAccountNumber = s('confirmAccountNumber');
    ifscCode = s('ifscCode');
    accountType = s('accountType');
    accountHolderName = s('accountHolderName');
    onboardingFeePaid = d['onboardingFeePaid'] == true;
    razorpayOrderId = s('razorpayOrderId');
    razorpayPaymentId = s('razorpayPaymentId');
    razorpaySignature = s('razorpaySignature');
    final step = int.tryParse('${d['currentStep']}') ?? 0;
    return step.clamp(0, 3);
  }
}
