import 'package:food_user_application/config/constants/app_constants.dart';

/// Ad types a restaurant can create or save today (advertisement.model.js
/// ADS_TYPE_OPTIONS — "Video Promotion" is discontinued and refused).
const adsTypeOptions = [
  'Image Promotion',
  'Banner Promotion',
  'Restaurant Promotion',
];

double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;

int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;

String _str(dynamic v) => v == null ? '' : v.toString();

final _dayPattern = RegExp(r'\d{4}-\d{2}-\d{2}');

/// One ad, as `toRestaurantView` (restaurant/services/advertisement.service.js)
/// returns it from `GET /food/restaurant/advertisements[/:id]`, create, update
/// and pause.
class AdvertisementModel {
  const AdvertisementModel({
    required this.id,
    required this.adsId,
    required this.title,
    required this.description,
    required this.adsType,
    required this.imageUrl,
    required this.validity,
    required this.status,
    required this.lifecycleStatus,
    required this.adsPlaced,
    required this.durationStart,
    required this.durationEnd,
    required this.billable,
    required this.adCommissionPercentage,
    required this.chargedTotal,
    required this.chargedOutstanding,
    required this.chargedPaidOut,
    required this.chargedDays,
    required this.paymentStatus,
    required this.impressions,
    required this.clicks,
    this.startDate,
    this.endDate,
  });

  final String id;

  /// Human id, e.g. "AD-LX3K9QABC".
  final String adsId;
  final String title;
  final String description;
  final String adsType;

  /// Resolved to an absolute URL (Cloudinary URLs pass through unchanged).
  final String imageUrl;

  /// "YYYY-MM-DD to YYYY-MM-DD" (or a single day) as sent; IST calendar days.
  final String validity;

  /// Display status: Pending / Approved / Rejected / Paused / Expired (Expired
  /// = Approved past its end date).
  final String status;

  /// The stored status: Pending / Approved / Rejected / Paused.
  final String lifecycleStatus;

  /// Created date, already formatted by the server ("05 Dec 2026").
  final String adsPlaced;
  final String durationStart;
  final String durationEnd;
  final DateTime? startDate;
  final DateTime? endDate;

  // Billing (buildBillingView)
  final bool billable;
  final double adCommissionPercentage;
  final double chargedTotal;
  final double chargedOutstanding;
  final double chargedPaidOut;
  final int chargedDays;

  /// Free / Starts after approval / Accruing / Charged / Not charged / Paused -
  /// not charged / Charged (paused).
  final String paymentStatus;

  final int impressions;
  final int clicks;

  bool get isPending => status == 'Pending';
  bool get isApproved => status == 'Approved';
  bool get isRejected => status == 'Rejected';
  bool get isPaused => status == 'Paused';
  bool get isExpired => status == 'Expired';

  /// PATCH /:id/pause toggles Approved <-> Paused only; anything else is
  /// refused with "Only approved advertisements can be paused".
  bool get canTogglePause =>
      !isExpired &&
      (lifecycleStatus == 'Approved' || lifecycleStatus == 'Paused');

  /// The validity's first / last day ("YYYY-MM-DD"), for editing.
  String get validityStartDay {
    final days = _dayPattern.allMatches(validity).toList();
    return days.isEmpty ? '' : days.first.group(0)!;
  }

  String get validityEndDay {
    final days = _dayPattern.allMatches(validity).toList();
    return days.isEmpty ? '' : days[days.length > 1 ? 1 : 0].group(0)!;
  }

  factory AdvertisementModel.fromJson(Map<String, dynamic> json) {
    final duration = json['duration'] is Map
        ? json['duration'] as Map
        : const {};
    return AdvertisementModel(
      id: _str(json['id'] ?? json['_id']),
      adsId: _str(json['adsId']),
      title: _str(json['title']),
      description: _str(json['description']),
      adsType: _str(json['adsType'] ?? json['type']),
      imageUrl: AppConstants.resolveMediaUrl(_str(json['imageUrl'])),
      validity: _str(json['validity']),
      status: _str(json['status']).isEmpty ? 'Pending' : _str(json['status']),
      lifecycleStatus: _str(json['lifecycleStatus'] ?? json['status']),
      adsPlaced: _str(json['adsPlaced'] ?? json['adsCreated']),
      durationStart: _str(duration['start']),
      durationEnd: _str(duration['end']),
      startDate: DateTime.tryParse(_str(json['startDate']))?.toLocal(),
      endDate: DateTime.tryParse(_str(json['endDate']))?.toLocal(),
      billable: json['billable'] != false,
      adCommissionPercentage: _num(json['adCommissionPercentage']),
      chargedTotal: _num(json['chargedTotal']),
      chargedOutstanding: _num(json['chargedOutstanding']),
      chargedPaidOut: _num(json['chargedPaidOut']),
      chargedDays: _int(json['chargedDays']),
      paymentStatus: _str(json['paymentStatus']),
      impressions: _int(json['impressions']),
      clicks: _int(json['clicks']),
    );
  }
}

class AdCharge {
  const AdCharge({
    required this.id,
    required this.advertisementId,
    required this.adsId,
    required this.adsTitle,
    required this.day,
    required this.dayEarnings,
    required this.ordersCount,
    required this.percentage,
    required this.amount,
    required this.isSettled,
    required this.isAdjustment,
    required this.note,
    required this.isEstimate,
  });

  final String id;
  final String advertisementId;
  final String adsId;
  final String adsTitle;

  /// IST day, "YYYY-MM-DD".
  final String day;
  final double dayEarnings;
  final int ordersCount;
  final double percentage;

  /// Negative for an adjustment that gives money back.
  final double amount;

  /// Already taken out in a withdrawal.
  final bool isSettled;
  final bool isAdjustment;
  final String note;
  final bool isEstimate;

  factory AdCharge.fromJson(Map<String, dynamic> json) {
    return AdCharge(
      id: _str(json['id']),
      advertisementId: _str(json['advertisementId']),
      adsId: _str(json['adsId']),
      adsTitle: _str(json['adsTitle']),
      day: _str(json['day']),
      dayEarnings: _num(json['dayEarnings']),
      ordersCount: _int(json['ordersCount']),
      percentage: _num(json['percentage']),
      amount: _num(json['amount']),
      isSettled: json['isSettled'] == true,
      isAdjustment: json['isAdjustment'] == true,
      note: _str(json['note']),
      isEstimate: json['isEstimate'] == true,
    );
  }
}

class AdChargeTotals {
  const AdChargeTotals({
    this.totalCharged = 0,
    this.outstanding = 0,
    this.paidOut = 0,
    this.chargedDays = 0,
  });

  final double totalCharged;

  /// Deducted from the wallet, not yet taken out in a withdrawal.
  final double outstanding;
  final double paidOut;
  final int chargedDays;

  factory AdChargeTotals.fromJson(dynamic json) {
    if (json is! Map) return const AdChargeTotals();
    return AdChargeTotals(
      totalCharged: _num(json['totalCharged']),
      outstanding: _num(json['outstanding']),
      paidOut: _num(json['paidOut']),
      chargedDays: _int(json['chargedDays']),
    );
  }
}

/// `GET /food/restaurant/advertisements/billing` (getRestaurantAdBilling).
class AdBilling {
  const AdBilling({
    required this.percentage,
    required this.totals,
    required this.allTimeTotals,
    required this.todayAccrual,
    required this.todayAds,
    required this.charges,
  });

  /// The restaurant's ad rate: % of each live ad day's earning.
  final double percentage;

  /// For the requested filter (adId / from / to).
  final AdChargeTotals totals;
  final AdChargeTotals allTimeTotals;
  final double todayAccrual;
  final List<AdCharge> todayAds;
  final List<AdCharge> charges;

  factory AdBilling.fromJson(Map<String, dynamic> json) {
    List<AdCharge> list(dynamic v) => v is List
        ? v
              .whereType<Map>()
              .map((e) => AdCharge.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : const [];
    return AdBilling(
      percentage: _num(json['percentage']),
      totals: AdChargeTotals.fromJson(json['totals']),
      allTimeTotals: AdChargeTotals.fromJson(json['allTimeTotals']),
      todayAccrual: _num(json['todayAccrual']),
      todayAds: list(json['todayAds']),
      charges: list(json['charges']),
    );
  }
}
