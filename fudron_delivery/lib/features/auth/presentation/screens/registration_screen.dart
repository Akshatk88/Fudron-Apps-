import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/app_messenger.dart';
import '../../../../core/services/referral_tracking_service.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/theme/app_theme.dart';
import '../../application/auth_controller.dart';
import '../../application/auth_state.dart';
import '../../data/auth_repository.dart';
import '../widgets/auth_widgets.dart';

// Rules copied from the live web signup (fudron.com/food/delivery/signup)
final _nameRegex = RegExp(r'^[A-Za-z][A-Za-z\s]*[A-Za-z]$');
final _placeRegex = RegExp(r'^[A-Za-z][A-Za-z\s.-]*[A-Za-z.]$');
final _emailRegex = RegExp(
  r'^[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9\-]+(?:\.[a-zA-Z0-9\-]+)*\.[a-zA-Z]{2,10}$',
);
final _vehicleRegex = RegExp(r'^[A-Z]{2}[0-9]{1,2}[A-Z]{1,2}[0-9]{4}$');
final _dlRegex = RegExp(r'^[A-Z]{2}[0-9]{2}[0-9]{4}[0-9]{7}$');
final _panRegex = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]{1}$');
final _aadharRegex = RegExp(r'^\d{12}$');

/// web: sessionStorage "deliverySignupDetails".
const _draftKey = 'deliverySignupDetails';
const _feePaymentKey = 'deliverySignupFeePayment';

/// Same client cap as the web signup; the server accepts larger files and
/// compresses them itself.
const _maxImageBytes = 25 * 1024 * 1024;

/// Multipart file-name prefixes of a vehicle's documents (`{prefix}_{id}`), and
/// the snapshot field holding each one's previous URL.
const _vehicleDocFields = {
  'vehiclePhoto': 'vehiclePhoto',
  'rc': 'rcPhoto',
  'insurance': 'insurancePhoto',
  'fitness': 'fitnessPhoto',
  'pollution': 'pollutionPhoto',
  'permit': 'permitPhoto',
};

bool _isValidEmail(String email) {
  if (!_emailRegex.hasMatch(email) || email.contains('..')) return false;
  final domain = email.split('@').last.toLowerCase();
  if (domain.startsWith('gmail.') && domain != 'gmail.com') return false;
  final parts = domain.split('.');
  if (parts.length >= 2 && parts[parts.length - 1] == parts[parts.length - 2]) {
    return false;
  }
  return true;
}

/// Bicycles and electric bikes need no registration number or licence.
bool _isUnlicensed(String category) {
  final c = category.toLowerCase();
  return c == 'bicycle' || c == 'electric bike' || c == 'electric_bike';
}

class _Formatter extends TextInputFormatter {
  _Formatter(this.transform);
  final String Function(String) transform;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = transform(newValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

final _nameFormatter = _Formatter(
  (v) => v
      .replaceAll(RegExp(r'[^A-Za-z\s]'), '')
      .replaceAll(RegExp(r'\s{2,}'), ' '),
);
final _placeFormatter = _Formatter(
  (v) => v
      .replaceAll(RegExp(r'[^A-Za-z\s.\-]'), '')
      .replaceAll(RegExp(r'\s{2,}'), ' '),
);
final _emailFormatter = _Formatter(
  (v) => v.replaceAll(RegExp(r'\s'), '').toLowerCase(),
);
_Formatter _upperAlnum(int max) => _Formatter((v) {
  final s = v.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  return s.length > max ? s.substring(0, max) : s;
});

/// A vehicle category offered by `GET /food/delivery/signup/vehicles`.
class _VehicleType {
  const _VehicleType({
    required this.id,
    required this.name,
    required this.category,
    this.requiredDocuments = const [],
  });

  final String id;
  final String name;
  final String category;
  final List<String> requiredDocuments;

  factory _VehicleType.fromJson(Map<String, dynamic> j) => _VehicleType(
    id: j['id']?.toString() ?? '',
    name: (j['name'] ?? j['category'] ?? 'Vehicle').toString(),
    category: (j['category'] ?? '').toString(),
    requiredDocuments: j['requiredDocuments'] is List
        ? (j['requiredDocuments'] as List).map((e) => e.toString()).toList()
        : const [],
  );
}

/// A vehicle the rider added — sent as the `vehicles` JSON array, same shape as
/// the web: {id, vehicleId, name, category, iconUrl, registrationNumber, model,
/// status}.
class _Vehicle {
  _Vehicle({
    required this.id,
    required this.vehicleId,
    required this.name,
    required this.category,
    this.registrationNumber = '',
    this.model = '',
    this.requiredDocuments = const [],
  });

  final String id;
  final String vehicleId;
  final String name;
  final String category;
  final String registrationNumber;
  final String model;
  final List<String> requiredDocuments;

  Map<String, dynamic> toJson() => {
    'id': id,
    'vehicleId': vehicleId,
    'name': name,
    'category': category,
    'iconUrl': '',
    'registrationNumber': registrationNumber,
    'model': model,
    'status': 'Draft',
    if (requiredDocuments.isNotEmpty) 'requiredDocuments': requiredDocuments,
  };

  factory _Vehicle.fromJson(Map<String, dynamic> j) => _Vehicle(
    id: j['id']?.toString() ?? '',
    vehicleId: j['vehicleId']?.toString() ?? '',
    name: j['name']?.toString() ?? 'Vehicle',
    category: j['category']?.toString() ?? '',
    registrationNumber: j['registrationNumber']?.toString() ?? '',
    model: j['model']?.toString() ?? '',
    requiredDocuments: j['requiredDocuments'] is List
        ? (j['requiredDocuments'] as List).map((e) => e.toString()).toList()
        : const [],
  );
}

/// Two steps, as on the live web: "Complete Your Profile" (details, vehicles,
/// then a duplicate-document check) and "Upload Documents".
class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({super.key, this.phone = ''});

  final String phone;

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  late final String _phone;
  int _step = 0;

  final _name = TextEditingController();
  final _email = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _state = TextEditingController();
  final _license = TextEditingController();
  final _pan = TextEditingController();
  final _aadhar = TextEditingController();
  String _ref = '';

  /// One of [SubmissionType]; anything but initial is a rejected rider applying
  /// again.
  String _submissionType = SubmissionType.initial;
  String? _partnerId;
  bool get _isReapply => _submissionType != SubmissionType.initial;
  bool get _isEditExisting => _submissionType == SubmissionType.editExisting;

  /// Edit existing only: document URLs from the rejected application, keyed
  /// like [_docs].
  final Map<String, String> _existingDocs = {};

  List<_VehicleType> _vehicleTypes = const [];
  bool _loadingVehicleTypes = true;
  final List<_Vehicle> _vehicles = [];

  List<({String id, String name})> _zones = const [];
  List<({String id, String name})> _serviceAreas = const [];
  bool _loadingZones = true;
  bool _serviceAreasFailed = false;
  String _zoneId = '';
  String _serviceAreaId = '';

  final Map<String, String> _errors = {};

  /// Step 2 files, keyed by the multipart field name the server expects.
  final Map<String, File> _docs = {};

  bool _saving = false;
  bool _submitting = false;

  static const _fieldLabels = {
    'name': 'Full name',
    'email': 'Email',
    'address': 'Address',
    'city': 'City',
    'state': 'State',
    'zoneId': 'Zone',
    'vehicles': 'Vehicle',
    'drivingLicenseNumber': 'Driving licence number',
    'panNumber': 'PAN number',
    'aadharNumber': 'Aadhaar number',
  };

  String _missingSummary(Iterable<String> labels) {
    final list = labels.toList();
    if (list.isEmpty) return '';
    if (list.length <= 3) return list.join(', ');
    return '${list.take(3).join(', ')} and ${list.length - 3} more';
  }

  @override
  void initState() {
    super.initState();
    var phone = widget.phone.trim();
    final authState = ref.read(authControllerProvider);
    Map<String, dynamic>? prefill;
    if (authState is AuthNeedsRegistration) {
      if (phone.isEmpty) phone = authState.phone.trim();
      _submissionType = authState.submissionType;
      _partnerId = authState.partnerId;
      prefill = authState.prefill;
    }
    phone = phone.replaceAll(RegExp(r'\D'), '');
    if (phone.length > 10) phone = phone.substring(phone.length - 10);
    _phone = phone;
    if (_isReapply) {
      // web: Edit existing starts from the rejected application, Create new
      // from a blank form — never from an older local draft.
      if (_isEditExisting && prefill != null) _applyPrefill(prefill);
      Future.microtask(_loadZones);
    } else {
      _restoreDraft().whenComplete(_loadZones);
    }
    _loadVehicleTypes();
    _restoreFeePayment();
    // Only to show the amount up front; checked again on submit.
    if (!_isReapply) _fetchFee().then<void>((_) {}, onError: (_) {});
    ReferralTrackingService.getReferralCode().then((code) {
      if (code != null && code.isNotEmpty && _ref.isEmpty) _ref = code;
    });
  }

  @override
  void dispose() {
    for (final c in [
      _name,
      _email,
      _address,
      _city,
      _state,
      _license,
      _pan,
      _aadhar,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Dio get _dio => ref.read(dioProvider);

  dynamic _data(Response res) {
    final body = res.data;
    return body is Map && body.containsKey('data') ? body['data'] : body;
  }

  Future<void> _loadVehicleTypes() async {
    try {
      final res = await _dio.get(ApiEndpoints.signupVehicles);
      final data = _data(res);
      final list = data is Map ? data['vehicles'] : data;
      if (list is List && mounted) {
        setState(() {
          _vehicleTypes = list
              .whereType<Map>()
              .map((m) => _VehicleType.fromJson(Map<String, dynamic>.from(m)))
              .where((v) => v.id.isNotEmpty)
              .toList();
          _resolvePrefilledVehicles();
        });
      }
    } catch (_) {
      // Empty list: the rider sees "Vehicle list unavailable" and can retry.
    } finally {
      if (mounted) setState(() => _loadingVehicleTypes = false);
    }
  }

  // Edit existing (rejected re-apply)

  /// Fills the form from `rejectedSubmission.snapshot` (web RejectedOnboarding
  /// "Edit Existing").
  void _applyPrefill(Map<String, dynamic> snap) {
    String s(String k) => snap[k]?.toString().trim() ?? '';
    _name.text = s('name');
    _email.text = s('email');
    _address.text = s('address');
    _city.text = s('city');
    _state.text = s('state');
    // Checked against the public zone list once it loads.
    String idOf(String k) {
      final v = snap[k];
      if (v is Map) return (v['_id'] ?? v['id'] ?? '').toString().trim();
      return v?.toString().trim() ?? '';
    }

    _zoneId = idOf('zoneId');
    _serviceAreaId = idOf('serviceAreaId');
    _license.text = s('drivingLicenseNumber').toUpperCase();
    _pan.text = s('panNumber').toUpperCase();
    _aadhar.text = s('aadharNumber');

    for (final key in [
      'profilePhoto',
      'aadharPhoto',
      'panPhoto',
      'drivingLicensePhoto',
    ]) {
      if (s(key).isNotEmpty) _existingDocs[key] = s(key);
    }

    final vehicles = snap['driverVehicles'];
    if (vehicles is! List) return;
    var index = 0;
    for (final raw in vehicles.whereType<Map>()) {
      index++;
      final v = Map<String, dynamic>.from(raw);
      String f(String k) => v[k]?.toString().trim() ?? '';
      final id = f('id').isNotEmpty
          ? f('id')
          : (f('_id').isNotEmpty ? f('_id') : 'veh-$index');
      final number =
          (f('vehicleNumber').isNotEmpty
                  ? f('vehicleNumber')
                  : f('registrationNumber'))
              .toUpperCase();
      _vehicles.add(
        _Vehicle(
          id: id,
          vehicleId: f('vehicleId'),
          name: f('vehicleName').isNotEmpty
              ? f('vehicleName')
              : (f('name').isNotEmpty ? f('name') : 'Vehicle'),
          // Saved vehicles carry no category; recovered from the catalog by
          // name in [_resolvePrefilledVehicles].
          category: f('category'),
          registrationNumber: number,
          model: f('model'),
        ),
      );
      // The server matches previous vehicle documents by vehicle number, so
      // they can only be reused for a vehicle that has one.
      if (number.isEmpty) continue;
      _vehicleDocFields.forEach((prefix, field) {
        if (f(field).isNotEmpty) _existingDocs['${prefix}_$id'] = f(field);
      });
    }
  }

  /// Gives prefilled vehicles their catalog type (id and category), matched by
  /// name or code.
  void _resolvePrefilledVehicles() {
    if (_vehicleTypes.isEmpty) return;
    for (var i = 0; i < _vehicles.length; i++) {
      final v = _vehicles[i];
      if (v.vehicleId.isNotEmpty && v.category.isNotEmpty) continue;
      final name = v.name.toLowerCase();
      final code = v.category.toLowerCase();
      final type = _vehicleTypes.where((t) {
        return t.id == v.vehicleId ||
            t.name.toLowerCase() == name ||
            (code.isNotEmpty &&
                (t.category.toLowerCase() == code || t.id == code));
      }).firstOrNull;
      if (type == null) continue;
      _vehicles[i] = _Vehicle(
        id: v.id,
        vehicleId: type.id,
        name: v.name,
        category: type.category,
        registrationNumber: v.registrationNumber,
        model: v.model,
        requiredDocuments: type.requiredDocuments,
      );
    }
  }

  // Zone & service area

  List<({String id, String name})> _named(dynamic list) => [
    if (list is List)
      for (final m in list.whereType<Map>())
        if ((m['_id'] ?? m['id'] ?? '').toString().isNotEmpty)
          (
            id: (m['_id'] ?? m['id']).toString(),
            name: (m['name'] ?? m['zoneName'] ?? '').toString(),
          ),
  ];

  Future<void> _loadZones() async {
    if (!mounted) return;
    setState(() => _loadingZones = true);
    var zones = const <({String id, String name})>[];
    try {
      final data = _data(await _dio.get(ApiEndpoints.zonesPublic));
      zones = _named(data is Map ? data['zones'] : data);
    } catch (_) {
      // Empty list: the rider sees a Retry button.
    }
    if (!mounted) return;
    setState(() {
      _zones = zones;
      _loadingZones = false;
      if (zones.isNotEmpty && !zones.any((z) => z.id == _zoneId)) {
        _zoneId = '';
        _serviceAreaId = '';
      }
    });
    if (_zoneId.isNotEmpty) await _loadServiceAreas();
  }

  Future<void> _loadServiceAreas() async {
    final zoneId = _zoneId;
    setState(() {
      _serviceAreas = const [];
      _serviceAreasFailed = false;
    });
    if (zoneId.isEmpty) return;
    List<({String id, String name})>? areas;
    try {
      final data = _data(
        await _dio.get(ApiEndpoints.serviceAreasPublic(zoneId)),
      );
      areas = _named(data is Map ? data['serviceAreas'] : data);
    } catch (_) {}
    // Closed, or another zone was chosen while loading.
    if (!mounted || zoneId != _zoneId) return;
    setState(() {
      if (areas == null) {
        _serviceAreasFailed = true;
        return;
      }
      _serviceAreas = areas;
      if (!areas.any((a) => a.id == _serviceAreaId)) _serviceAreaId = '';
    });
  }

  void _onZoneChanged(String? id) {
    if (id == null || id == _zoneId) return;
    setState(() {
      _zoneId = id;
      _serviceAreaId = '';
      _errors.remove('zoneId');
    });
    _saveDraft();
    _loadServiceAreas();
  }

  Widget _zoneSection() {
    DropdownMenuItem<String> item(({String id, String name}) e) =>
        DropdownMenuItem(
          value: e.id,
          child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!_loadingZones && _zones.isEmpty)
          Row(
            children: [
              const Expanded(child: Text('Could not load zones.')),
              TextButton(onPressed: _loadZones, child: const Text('Retry')),
            ],
          )
        else
          DropdownButtonFormField<String>(
            key: ValueKey('zone-$_zoneId-${_zones.length}'),
            isExpanded: true,
            initialValue: _zones.any((z) => z.id == _zoneId) ? _zoneId : null,
            items: _zones.map(item).toList(),
            onChanged: _loadingZones ? null : _onZoneChanged,
            decoration: authInputDecoration(
              context,
              label: 'Zone *',
              hint: _loadingZones ? 'Loading zones...' : 'Select your zone',
            ).copyWith(errorText: _errors['zoneId'], errorMaxLines: 2),
          ),
        if (_serviceAreasFailed)
          Row(
            children: [
              const Expanded(child: Text('Could not load service areas.')),
              TextButton(
                onPressed: _loadServiceAreas,
                child: const Text('Retry'),
              ),
            ],
          )
        else if (_serviceAreas.isNotEmpty) ...[
          SizedBox(height: 14.h),
          DropdownButtonFormField<String>(
            key: ValueKey('area-$_zoneId-$_serviceAreaId'),
            isExpanded: true,
            initialValue: _serviceAreas.any((a) => a.id == _serviceAreaId)
                ? _serviceAreaId
                : '',
            items: [
              const DropdownMenuItem(value: '', child: Text('None')),
              ..._serviceAreas.map(item),
            ],
            onChanged: (v) {
              setState(() => _serviceAreaId = v ?? '');
              _saveDraft();
            },
            decoration: authInputDecoration(
              context,
              label: 'Service area (optional)',
            ),
          ),
        ],
        SizedBox(height: 14.h),
      ],
    );
  }

  // Draft

  Future<void> _restoreDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null) return;
      final d = jsonDecode(raw);
      if (d is! Map) return;
      if ((d['phone']?.toString() ?? '') != _phone) {
        await prefs.remove(_draftKey);
        return;
      }
      if (!mounted) return;
      setState(() {
        _name.text = d['name']?.toString() ?? '';
        _email.text = d['email']?.toString() ?? '';
        _address.text = d['address']?.toString() ?? '';
        _city.text = d['city']?.toString() ?? '';
        _state.text = d['state']?.toString() ?? '';
        _zoneId = d['zoneId']?.toString() ?? '';
        _serviceAreaId = d['serviceAreaId']?.toString() ?? '';
        _license.text = d['drivingLicenseNumber']?.toString() ?? '';
        _pan.text = d['panNumber']?.toString() ?? '';
        _aadhar.text = d['aadharNumber']?.toString() ?? '';
        final r = d['ref']?.toString() ?? '';
        if (r.isNotEmpty) _ref = r;
        if (d['vehicles'] is List) {
          _vehicles
            ..clear()
            ..addAll(
              (d['vehicles'] as List).whereType<Map>().map(
                (m) => _Vehicle.fromJson(Map<String, dynamic>.from(m)),
              ),
            );
        }
      });
    } catch (_) {}
  }

  Map<String, dynamic> _details() => {
    'name': _name.text.trim(),
    'phone': _phone,
    'countryCode': '+91',
    'ref': _ref.trim(),
    'email': _email.text.trim(),
    'address': _address.text.trim(),
    'city': _city.text.trim(),
    'state': _state.text.trim(),
    'zoneId': _zoneId,
    'serviceAreaId': _serviceAreaId,
    'vehicles': _vehicles.map((v) => v.toJson()).toList(),
    'drivingLicenseNumber': _license.text.trim().toUpperCase(),
    'panNumber': _pan.text.trim().toUpperCase(),
    'aadharNumber': _aadhar.text.replaceAll(RegExp(r'\s'), ''),
  };

  Future<void> _saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonEncode(_details()));
    } catch (_) {}
  }

  Future<void> _clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
    } catch (_) {}
  }

  void _toast(String message) =>
      showAppMessage(message, duration: const Duration(seconds: 4));

  // Vehicles

  Future<void> _addVehicle() async {
    final available = _vehicleTypes
        .where((t) => !_vehicles.any((v) => v.vehicleId == t.id))
        .toList();
    if (available.isEmpty) {
      _toast(
        _vehicleTypes.isEmpty
            ? 'Vehicle list unavailable. Please try again.'
            : 'All vehicle types are already added',
      );
      if (_vehicleTypes.isEmpty) _loadVehicleTypes();
      return;
    }
    final added = await showModalBottomSheet<_Vehicle>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (_) => _AddVehicleSheet(types: available, existing: _vehicles),
    );
    if (added == null) return;
    setState(() {
      _vehicles.add(added);
      _errors.remove('vehicles');
    });
    _saveDraft();
    _toast('Vehicle added successfully');
  }

  // Step 1

  Map<String, String> _validateStep1() {
    final e = <String, String>{};
    final name = _name.text.trim();
    if (name.isEmpty) {
      e['name'] = 'Name is required';
    } else if (!_nameRegex.hasMatch(name)) {
      e['name'] = 'Name can contain letters only';
    }
    final email = _email.text.trim();
    if (email.isNotEmpty && !_isValidEmail(email)) {
      e['email'] = 'Enter a valid email address. Gmail must be gmail.com';
    }
    if (_address.text.trim().isEmpty) e['address'] = 'Address is required';
    final city = _city.text.trim();
    if (city.isEmpty) {
      e['city'] = 'City is required';
    } else if (!_placeRegex.hasMatch(city)) {
      e['city'] = 'City can contain letters only';
    }
    final st = _state.text.trim();
    if (st.isEmpty) {
      e['state'] = 'State is required';
    } else if (!_placeRegex.hasMatch(st)) {
      e['state'] = 'State can contain letters only';
    }
    if (_zoneId.isEmpty) e['zoneId'] = 'Zone is required';
    if (_vehicles.isEmpty) e['vehicles'] = 'Please add at least one vehicle';
    final dl = _license.text.trim().toUpperCase();
    if (dl.isEmpty) {
      if (_needsLicence) {
        e['drivingLicenseNumber'] = 'Driving license number is required';
      }
    } else if (!_dlRegex.hasMatch(dl)) {
      e['drivingLicenseNumber'] = 'Invalid DL format (e.g., MH1220110012345)';
    }
    final pan = _pan.text.replaceAll(RegExp(r'\s'), '').toUpperCase();
    if (pan.isEmpty) {
      e['panNumber'] = 'PAN number is required';
    } else if (!_panRegex.hasMatch(pan)) {
      e['panNumber'] = 'Invalid PAN format (e.g., ABCDE1234F)';
    }
    final aadhar = _aadhar.text.replaceAll(RegExp(r'\s'), '');
    if (aadhar.isEmpty) {
      e['aadharNumber'] = 'Aadhaar number is required';
    } else if (!_aadharRegex.hasMatch(aadhar)) {
      e['aadharNumber'] = 'Aadhaar number must be 12 digits';
    }
    return e;
  }

  /// web: Continue → POST /food/delivery/validate-documents-public, which
  /// answers 409 with per-field errors when a DL/PAN/Aadhar is already used.
  Future<void> _onContinue() async {
    FocusScope.of(context).unfocus();
    final errors = _validateStep1();
    setState(() {
      _errors
        ..clear()
        ..addAll(errors);
    });
    if (errors.isNotEmpty) {
      final names = errors.keys.map((k) => _fieldLabels[k] ?? k);
      _toast('Please complete: ${_missingSummary(names)}');
      return;
    }
    setState(() => _saving = true);
    try {
      final d = _details();
      await _dio.post(
        ApiEndpoints.validateDocumentsPublic,
        data: {
          'drivingLicenseNumber': d['drivingLicenseNumber'],
          'panNumber': d['panNumber'],
          'aadharNumber': d['aadharNumber'],
          if (_phone.isNotEmpty) 'phone': _phone,
          // Re-applying: the rider's own previous PAN/Aadhaar/DL are not
          // duplicates.
          if (_isReapply && (_partnerId ?? '').isNotEmpty)
            'partnerId': _partnerId,
        },
      );
      await _saveDraft();
      _toast('Details saved');
      if (mounted) setState(() => _step = 1);
    } on DioException catch (e) {
      final body = e.response?.data;
      if (e.response?.statusCode == 409 && body is Map) {
        final fieldErrors = body['errors'];
        if (fieldErrors is Map && mounted) {
          setState(() {
            fieldErrors.forEach((k, v) => _errors[k.toString()] = v.toString());
          });
        }
        _toast(body['message']?.toString() ?? 'Duplicate documents found');
      } else {
        _toast('Failed to save. Please try again.');
      }
    } catch (_) {
      _toast('Failed to save. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Same rule as the backend: a driving licence (number + photo) is needed
  /// unless every vehicle is a bicycle / electric bike.
  bool get _needsLicence =>
      _vehicles.isEmpty || _vehicles.any((v) => !_isUnlicensed(v.category));

  // Step 2

  /// (field, label) pairs the web requires, in display order.
  List<(String, String)> get _requiredDocs => [
    ('profilePhoto', 'Profile Photo'),
    ('aadharPhoto', 'Aadhaar Card Photo'),
    ('panPhoto', 'PAN Card Photo'),
    if (_needsLicence) ('drivingLicensePhoto', 'Driving License Photo'),
  ];

  List<(String, String)> _vehicleDocs(_Vehicle v) {
    final type = _vehicleTypes.where((t) => t.id == v.vehicleId).firstOrNull;
    final extra = {...?type?.requiredDocuments, ...v.requiredDocuments};
    return [
      ('vehiclePhoto_${v.id}', '${v.name} Photo'),
      // Bicycles / e-bikes have no RC or insurance (backend does not ask).
      if (!_isUnlicensed(v.category)) ...[
        ('rc_${v.id}', 'RC (Registration Certificate)'),
        ('insurance_${v.id}', 'Vehicle Insurance'),
      ],
      if (extra.contains('fitness')) ('fitness_${v.id}', 'Fitness Certificate'),
      if (extra.contains('pollution'))
        ('pollution_${v.id}', 'Pollution Certificate'),
      if (extra.contains('permit')) ('permit_${v.id}', 'Vehicle Permit'),
    ];
  }

  List<String> get _allDocKeys => [
    ..._requiredDocs.map((d) => d.$1),
    for (final v in _vehicles) ..._vehicleDocs(v).map((d) => d.$1),
  ];

  bool _hasDoc(String key) =>
      _docs.containsKey(key) || _existingDocs.containsKey(key);

  bool get _allDocs => _allDocKeys.every(_hasDoc);

  Future<void> _pickDoc(String key, String label, ImageSource source) async {
    try {
      // Same processing as the web: longest edge ≤1600px, JPEG quality 0.82.
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 82,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      if (picked == null) return;
      final file = File(picked.path);
      if (await file.length() > _maxImageBytes) {
        _toast('Image size should be less than 25MB');
        return;
      }
      if (!mounted) return;
      setState(() => _docs[key] = file);
      _toast('$label selected');
    } catch (_) {
      _toast('Failed to process image');
    }
  }

  /// web: `{label} is already registered` for Mongo duplicate-key errors.
  String _friendlyError(String message) {
    final m = message.toLowerCase();
    if (!m.contains('e11000') && !m.contains('duplicate')) return message;
    if (m.contains('vehicle')) {
      return 'This vehicle number is already registered. Please use a different vehicle number.';
    }
    if (m.contains('pan')) return 'This PAN number is already registered.';
    if (m.contains('aadhar')) {
      return 'This Aadhaar number is already registered.';
    }
    if (m.contains('license') || m.contains('licence')) {
      return 'This driving license number is already registered.';
    }
    return 'This account detail is already registered. Please check your information.';
  }

  /// Razorpay result of an onboarding fee already paid, reused when the
  /// register call fails and the rider retries.
  Map<String, String>? _feePayment;

  /// Current fee for riders; null while unknown.
  double? _feeAmount;

  Future<void> _rememberFeePayment(Map<String, String> payment) async {
    _feePayment = payment;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _feePaymentKey,
        jsonEncode({'phone': _phone, ...payment}),
      );
    } catch (_) {}
  }

  Future<void> _restoreFeePayment() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final d = jsonDecode(prefs.getString(_feePaymentKey) ?? 'null');
      if (d is! Map || d['phone'] != _phone) return;
      if ((d['razorpayPaymentId'] ?? '').toString().isEmpty) return;
      _feePayment = {
        for (final k in [
          'razorpayOrderId',
          'razorpayPaymentId',
          'razorpaySignature',
        ])
          k: (d[k] ?? '').toString(),
      };
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _forgetFeePayment() async {
    _feePayment = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_feePaymentKey);
    } catch (_) {}
  }

  /// The fee riders must pay now (0 = none).
  Future<double> _fetchFee() async {
    final fees = _data(await _dio.get(ApiEndpoints.onboardingFeesPublic));
    final fee = fees is Map ? fees['DELIVERY_PARTNER'] : null;
    if (fee is! Map) throw const FormatException('onboarding fee');
    final price = double.tryParse('${fee['price']}') ?? 0;
    final amount = fee['isActive'] == true && price > 0 ? price : 0.0;
    if (mounted) setState(() => _feeAmount = amount);
    return amount;
  }

  static String _rupees(double v) =>
      '₹${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

  /// `GET /common/onboarding-fees/public` → `{ DELIVERY_PARTNER: { price,
  /// isActive } }`.
  Future<Map<String, String>?> _payOnboardingFeeIfRequired(
    Map<String, dynamic> d,
  ) async {
    // A rejected rider applying again is not charged by the server.
    if (_isReapply) return const {};
    final cached = _feePayment;
    if (cached != null) return cached;

    double price;
    try {
      price = await _fetchFee();
    } catch (_) {
      _toast('Could not load the onboarding fee. Please try again.');
      return null;
    }
    if (price <= 0) return const {};

    Map? order;
    try {
      final res = await _dio.post(
        ApiEndpoints.onboardingFeeCreateOrder,
        data: {
          'role': 'DELIVERY_PARTNER',
          'name': d['name']?.toString() ?? '',
          'phone': d['phone']?.toString() ?? '',
          'email': d['email']?.toString() ?? '',
        },
      );
      final data = _data(res);
      order = data is Map ? data : null;
    } on DioException catch (e) {
      final body = e.response?.data;
      _toast(
        body is Map && body['message'] != null
            ? body['message'].toString()
            : 'Could not start the onboarding fee payment.',
      );
      return null;
    }
    final orderId = order?['orderId']?.toString() ?? '';
    if (order == null || orderId.isEmpty) {
      _toast('Could not start the onboarding fee payment.');
      return null;
    }
    // Charge what the server's order says, not the price read a moment ago.
    price = double.tryParse('${order['amount']}') ?? price;
    // Paid in an earlier (rejected) application: the server bypasses the fee.
    if (order['alreadyPaid'] == true) return const {};
    if (order['isMock'] == true || orderId.startsWith('mock_ord_')) {
      final ts = DateTime.now().millisecondsSinceEpoch;
      return _feePayment = {
        'razorpayOrderId': orderId,
        'razorpayPaymentId': 'mock_pay_$ts',
        'razorpaySignature': 'mock_sig_$ts',
      };
    }

    final done = Completer<Map<String, String>?>();
    final razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (dynamic r) {
      final res = r as PaymentSuccessResponse;
      if (!done.isCompleted) {
        done.complete({
          'razorpayOrderId': res.orderId ?? orderId,
          'razorpayPaymentId': res.paymentId ?? '',
          'razorpaySignature': res.signature ?? '',
        });
      }
    });
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (dynamic r) {
      final res = r as PaymentFailureResponse;
      _toast(res.message?.isNotEmpty == true ? res.message! : 'Payment failed');
      if (!done.isCompleted) done.complete(null);
    });
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (dynamic _) {
      if (!done.isCompleted) done.complete(null);
    });
    try {
      razorpay.open({
        'key': order['keyId']?.toString() ?? '',
        'order_id': orderId,
        'amount': (price * 100).round(),
        'currency': order['currency']?.toString() ?? 'INR',
        'name': 'Onboarding Fee Payment',
        'description': 'Onboarding fee for ${d['name'] ?? ''}',
        'prefill': {
          'name': d['name']?.toString() ?? '',
          if ((d['email']?.toString() ?? '').isNotEmpty)
            'email': d['email'].toString(),
          'contact': d['phone']?.toString() ?? '',
        },
      });
    } catch (_) {
      razorpay.clear();
      _toast('Unable to open payment gateway');
      return null;
    }
    final paid = await done.future;
    razorpay.clear();
    if (paid != null) await _rememberFeePayment(paid);
    return paid;
  }

  Future<void> _submit() async {
    if (!_allDocs) {
      final labels = <String, String>{
        for (final d in _requiredDocs) d.$1: d.$2,
        for (final v in _vehicles)
          for (final d in _vehicleDocs(v)) d.$1: d.$2,
      };
      final missing = _allDocKeys
          .where((k) => !_hasDoc(k))
          .map((k) => labels[k] ?? k);
      _toast('Please upload: ${_missingSummary(missing)}');
      return;
    }
    if (_phone.length != 10) {
      _toast('Invalid session. Please start from Create Account.');
      setState(() => _step = 0);
      return;
    }
    final step1 = _validateStep1();
    if (step1.isNotEmpty) {
      // Send the rider back to the exact fields still missing.
      setState(() {
        _errors
          ..clear()
          ..addAll(step1);
        _step = 0;
      });
      _toast(
        'Please complete: ${_missingSummary(step1.keys.map((k) => _fieldLabels[k] ?? k))}',
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final d = _details();
      // Onboarding fee (web parity): register refuses without a paid order when
      // the admin charges one.
      final feeFields = await _payOnboardingFeeIfRequired(d);
      if (feeFields == null) return;
      final fcmToken = await ref.read(tokenStorageProvider).getFcmToken();
      String s(String k) => d[k]?.toString() ?? '';
      final data = FormData();
      data.fields.addAll([
        MapEntry('name', s('name')),
        MapEntry('phone', s('phone')),
        if (s('email').isNotEmpty) MapEntry('email', s('email')),
        if (s('ref').isNotEmpty) MapEntry('ref', s('ref')),
        MapEntry('countryCode', s('countryCode')),
        if (s('address').isNotEmpty) MapEntry('address', s('address')),
        if (s('city').isNotEmpty) MapEntry('city', s('city')),
        if (s('state').isNotEmpty) MapEntry('state', s('state')),
        MapEntry('zoneId', s('zoneId')),
        if (s('serviceAreaId').isNotEmpty)
          MapEntry('serviceAreaId', s('serviceAreaId')),
        MapEntry('vehicles', jsonEncode(d['vehicles'])),
        MapEntry('submissionType', _submissionType),
        if (s('drivingLicenseNumber').isNotEmpty) ...[
          MapEntry('drivingLicenseNumber', s('drivingLicenseNumber')),
          MapEntry(
            'documents[drivingLicense][number]',
            s('drivingLicenseNumber'),
          ),
        ],
        if (s('panNumber').isNotEmpty) MapEntry('panNumber', s('panNumber')),
        if (s('aadharNumber').isNotEmpty)
          MapEntry('aadharNumber', s('aadharNumber')),
        if (fcmToken != null && fcmToken.isNotEmpty) ...[
          MapEntry('fcmToken', fcmToken),
          const MapEntry('platform', 'mobile'),
        ],
        ...feeFields.entries,
      ]);
      // Edit existing: photos still on file are not sent; the server reuses
      // them.
      for (final key in _allDocKeys.where(_docs.containsKey)) {
        data.files.add(
          MapEntry(
            key,
            await MultipartFile.fromFile(
              _docs[key]!.path,
              filename: '$key.jpg',
            ),
          ),
        );
      }
      final result = await ref
          .read(authControllerProvider.notifier)
          .register(data);
      if (!mounted) return;
      result.when(
        success: (_) async {
          await _clearDraft();
          await _forgetFeePayment();
          _toast('Registration submitted. Waiting for admin approval.');
          if (mounted) context.go('/account-status');
        },
        failure: (error) {
          if (error is RegistrationError && error.fieldErrors.isNotEmpty) {
            // 409 per-field duplicates: show them under the Step 1 fields.
            setState(() {
              _errors
                ..clear()
                ..addAll(error.fieldErrors);
              _step = 0;
            });
          }
          final msg = error.message.trim();
          _toast(
            msg.isEmpty
                ? 'Failed to register. Please try again.'
                : _friendlyError(msg),
          );
        },
      );
    } catch (_) {
      _toast('Failed to register. Please try again.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  // UI

  Future<void> _onBack() async {
    if (_step == 1) {
      setState(() => _step = 0);
      return;
    }
    // Re-applying: back to the rejected screen with its two choices.
    if (_isReapply &&
        ref.read(authControllerProvider.notifier).backToRejected()) {
      if (mounted) context.go('/account-status');
      return;
    }
    await _saveDraft();
    await ref.read(authControllerProvider.notifier).logout();
    if (mounted) context.go('/phone-login');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_submitting) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _submitting ? null : _onBack,
          ),
          title: Text(
            _step == 0 ? 'Complete Your Profile' : 'Upload Documents',
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 28.h),
                children: _step == 0 ? _step1() : _step2(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field({
    required String key,
    required String label,
    required TextEditingController controller,
    String? hint,
    bool required = true,
    TextInputType? keyboard,
    List<TextInputFormatter>? formatters,
    int maxLines = 1,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: 14.h),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        inputFormatters: formatters,
        maxLines: maxLines,
        onChanged: (_) {
          if (_errors.containsKey(key)) setState(() => _errors.remove(key));
          _saveDraft();
        },
        decoration: authInputDecoration(
          context,
          label: required ? '$label *' : label,
          hint: hint,
        ).copyWith(errorText: _errors[key], errorMaxLines: 2),
      ),
    );
  }

  List<Widget> _step1() => [
    Text(
      'Basic Details',
      style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800),
    ),
    SizedBox(height: 4.h),
    Text(
      'Please provide your information to continue',
      style: TextStyle(fontSize: 13.sp, color: AppTheme.lightSecondaryText),
    ),
    SizedBox(height: 18.h),
    _field(
      key: 'name',
      label: 'Full Name',
      controller: _name,
      hint: 'Enter your full name',
      formatters: [_nameFormatter],
    ),
    _field(
      key: 'email',
      label: 'Email (Optional)',
      controller: _email,
      hint: 'Enter your email',
      required: false,
      keyboard: TextInputType.emailAddress,
      formatters: [_emailFormatter],
    ),
    _field(
      key: 'address',
      label: 'Address',
      controller: _address,
      hint: 'Enter your address',
      maxLines: 3,
    ),
    Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _field(
            key: 'city',
            label: 'City',
            controller: _city,
            hint: 'City',
            formatters: [_placeFormatter],
          ),
        ),
        SizedBox(width: 12.w),
        Expanded(
          child: _field(
            key: 'state',
            label: 'State',
            controller: _state,
            hint: 'State',
            formatters: [_placeFormatter],
          ),
        ),
      ],
    ),
    _zoneSection(),
    _vehiclesSection(),
    SizedBox(height: 14.h),
    _field(
      key: 'drivingLicenseNumber',
      label: _needsLicence
          ? 'Driving License Number'
          : 'Driving License Number (not needed for bicycle / e-bike)',
      required: _needsLicence,
      controller: _license,
      hint: 'e.g., MH1220110012345',
      formatters: [_upperAlnum(15)],
    ),
    _field(
      key: 'panNumber',
      label: 'PAN Number',
      controller: _pan,
      hint: 'ABCDE1234F',
      formatters: [_upperAlnum(10)],
    ),
    _field(
      key: 'aadharNumber',
      label: 'Aadhaar Number',
      controller: _aadhar,
      hint: '123456789012',
      keyboard: TextInputType.number,
      formatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(12),
      ],
    ),
    SizedBox(height: 8.h),
    AuthPrimaryButton(
      label: _saving ? 'Saving...' : 'Continue',
      isLoading: _saving,
      onPressed: _saving ? null : _onContinue,
    ),
  ];

  Widget _vehiclesSection() {
    final error = _errors['vehicles'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Vehicles *',
                style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700),
              ),
            ),
            TextButton.icon(
              onPressed: _loadingVehicleTypes ? null : _addVehicle,
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Add Vehicle'),
              style: TextButton.styleFrom(
                foregroundColor: AppTheme.primaryColor,
              ),
            ),
          ],
        ),
        if (_vehicles.isEmpty)
          Text(
            _loadingVehicleTypes
                ? 'Loading vehicle types...'
                : 'No vehicle added yet',
            style: TextStyle(
              fontSize: 13.sp,
              color: AppTheme.lightSecondaryText,
            ),
          ),
        for (final v in _vehicles)
          Container(
            margin: EdgeInsets.only(top: 8.h),
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.r),
              border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                Icon(
                  _isUnlicensed(v.category)
                      ? Icons.pedal_bike
                      : Icons.two_wheeler,
                  color: AppTheme.primaryColor,
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        v.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (v.registrationNumber.isNotEmpty || v.model.isNotEmpty)
                        Text(
                          [
                            v.registrationNumber,
                            v.model,
                          ].where((e) => e.isNotEmpty).join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: AppTheme.lightSecondaryText,
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.redAccent,
                  ),
                  onPressed: _saving
                      ? null
                      : () {
                          setState(() {
                            _vehicles.remove(v);
                            _docs.removeWhere((k, _) => k.endsWith('_${v.id}'));
                            _existingDocs.removeWhere(
                              (k, _) => k.endsWith('_${v.id}'),
                            );
                          });
                          _saveDraft();
                        },
                ),
              ],
            ),
          ),
        if (error != null)
          Padding(
            padding: EdgeInsets.only(top: 6.h),
            child: Text(
              error,
              style: TextStyle(color: Colors.redAccent, fontSize: 12.sp),
            ),
          ),
      ],
    );
  }

  List<Widget> _step2() => [
    Text(
      'Document Verification',
      style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800),
    ),
    SizedBox(height: 4.h),
    Text(
      'Please upload clear photos of your documents',
      style: TextStyle(fontSize: 13.sp, color: AppTheme.lightSecondaryText),
    ),
    SizedBox(height: 18.h),
    for (final d in _requiredDocs) _docCard(d.$1, d.$2),
    for (final v in _vehicles) ...[
      Padding(
        padding: EdgeInsets.only(top: 8.h, bottom: 10.h),
        child: Text(
          '${v.name}${v.registrationNumber.isNotEmpty ? ' (${v.registrationNumber})' : ''}',
          style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w800),
        ),
      ),
      for (final d in _vehicleDocs(v)) _docCard(d.$1, d.$2),
    ],
    SizedBox(height: 8.h),
    if (!_isReapply && (_feePayment != null || (_feeAmount ?? 0) > 0)) ...[
      Container(
        width: double.infinity,
        padding: EdgeInsets.all(14.w),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(
              _feePayment != null ? Icons.verified : Icons.payments_outlined,
              color: _feePayment != null ? Colors.green : AppTheme.primaryColor,
            ),
            SizedBox(width: 10.w),
            Expanded(
              child: Text(
                _feePayment != null
                    ? 'Onboarding fee paid'
                    : 'One-time onboarding fee: ${_rupees(_feeAmount!)}',
                style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
      SizedBox(height: 14.h),
    ],
    AuthPrimaryButton(
      label: _submitting
          ? 'Submitting...'
          : !_isReapply && _feePayment == null && (_feeAmount ?? 0) > 0
          ? 'Pay ${_rupees(_feeAmount!)} & Complete Signup'
          : 'Complete Signup',
      isLoading: _submitting,
      // Tappable even with photos missing, so the rider is told which ones.
      onPressed: _submitting ? null : _submit,
    ),
  ];

  Widget _docCard(String key, String label) {
    final file = _docs[key];
    final existing = _existingDocs[key];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: EdgeInsets.only(bottom: 14.h),
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(14.r),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text.rich(
            TextSpan(
              style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w700),
              children: [
                TextSpan(text: label),
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: Colors.redAccent),
                ),
              ],
            ),
          ),
          SizedBox(height: 10.h),
          if (file != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10.r),
                  child: Image.file(
                    file,
                    height: 150.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    cacheHeight: 400,
                  ),
                ),
                Positioned(
                  top: 6,
                  right: 6,
                  child: GestureDetector(
                    onTap: _submitting
                        ? null
                        : () => setState(() => _docs.remove(key)),
                    child: const CircleAvatar(
                      radius: 14,
                      backgroundColor: Colors.redAccent,
                      child: Icon(Icons.close, size: 16, color: Colors.white),
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8.w,
                      vertical: 3.h,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(20.r),
                    ),
                    child: Text(
                      'Uploaded',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            )
          else ...[
            if (existing != null) ...[
              // Edit existing: the photo from the rejected application, kept
              // unless the rider uploads a new one.
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10.r),
                    child: Image.network(
                      AppConstants.resolveMediaUrl(existing),
                      height: 150.h,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      cacheHeight: 400,
                      errorBuilder: (_, _, _) => Container(
                        height: 150.h,
                        alignment: Alignment.center,
                        color: Colors.grey.withValues(alpha: 0.12),
                        child: const Icon(Icons.image_not_supported_outlined),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8.w,
                        vertical: 3.h,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blueGrey,
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Text(
                        'Previously uploaded',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8.h),
              Text(
                'Replace only if this needs to change',
                style: TextStyle(fontSize: 12.sp),
              ),
            ] else
              Text('Upload document', style: TextStyle(fontSize: 13.sp)),
            Text(
              'PNG, JPG up to 25MB',
              style: TextStyle(
                fontSize: 11.sp,
                color: AppTheme.lightSecondaryText,
              ),
            ),
            SizedBox(height: 10.h),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _pickDoc(key, label, ImageSource.camera),
                    icon: const Icon(Icons.photo_camera_outlined, size: 18),
                    label: const Text('Take Photo'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                    ),
                  ),
                ),
                SizedBox(width: 10.w),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _submitting
                        ? null
                        : () => _pickDoc(key, label, ImageSource.gallery),
                    icon: const Icon(Icons.photo_library_outlined, size: 18),
                    label: const Text('Gallery'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// web "Add Vehicle" form: category, registration number (not for bicycles),
/// optional model.
class _AddVehicleSheet extends StatefulWidget {
  const _AddVehicleSheet({required this.types, required this.existing});

  final List<_VehicleType> types;
  final List<_Vehicle> existing;

  @override
  State<_AddVehicleSheet> createState() => _AddVehicleSheetState();
}

class _AddVehicleSheetState extends State<_AddVehicleSheet> {
  _VehicleType? _type;
  final _number = TextEditingController();
  final _model = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _number.dispose();
    _model.dispose();
    super.dispose();
  }

  /// Bicycles / electric bikes carry no number plate (same rule as the
  /// backend's licence check).
  bool get _needsNumber => _type != null && !_isUnlicensed(_type!.category);

  /// What the selected vehicle needs, so the rider knows before adding it.
  String? get _requirementText {
    final t = _type;
    if (t == null) return null;
    if (_isUnlicensed(t.category)) {
      return 'For ${t.name}: only a photo of the vehicle. No vehicle number, '
          'driving licence, RC or insurance needed.';
    }
    final extra = <String>[
      if (t.requiredDocuments.contains('fitness')) 'fitness certificate',
      if (t.requiredDocuments.contains('pollution')) 'pollution certificate',
      if (t.requiredDocuments.contains('permit')) 'permit',
    ];
    return 'For ${t.name}: vehicle number, driving licence, vehicle photo, '
        'RC and insurance${extra.isEmpty ? '' : ', ${extra.join(', ')}'}.';
  }

  void _save() {
    final type = _type;
    if (type == null) {
      setState(() => _error = 'Please select a vehicle category');
      return;
    }
    final number = _number.text.trim().toUpperCase();
    if (_needsNumber) {
      if (number.isEmpty) {
        setState(() => _error = 'Vehicle Number is required for this vehicle');
        return;
      }
      if (!_vehicleRegex.hasMatch(number)) {
        setState(
          () => _error =
              'Invalid Indian vehicle number format (e.g., MH12AB1234)',
        );
        return;
      }
      if (widget.existing.any((v) => v.registrationNumber == number)) {
        setState(
          () => _error = 'This vehicle number is already added to your list',
        );
        return;
      }
    }
    Navigator.pop(
      context,
      _Vehicle(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        vehicleId: type.id,
        name: type.name,
        category: type.category,
        registrationNumber: _needsNumber ? number : '',
        model: _model.text.trim(),
        requiredDocuments: type.requiredDocuments,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20.w, 18.h, 20.w, 20.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Add Vehicle',
                style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.w800),
              ),
              SizedBox(height: 16.h),
              DropdownButtonFormField<_VehicleType>(
                initialValue: _type,
                isExpanded: true,
                hint: const Text('Choose from list...'),
                decoration: authInputDecoration(
                  context,
                  label: 'Vehicle Category *',
                ),
                items: widget.types
                    .map(
                      (t) => DropdownMenuItem(
                        value: t,
                        child: Text(
                          t.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (t) => setState(() {
                  _type = t;
                  _error = null;
                }),
              ),
              if (_requirementText != null) ...[
                SizedBox(height: 10.h),
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(10.r),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, size: 16.sp, color: Colors.blue),
                      SizedBox(width: 8.w),
                      Expanded(
                        child: Text(
                          _requirementText!,
                          style: TextStyle(fontSize: 12.sp, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_needsNumber) ...[
                SizedBox(height: 14.h),
                TextField(
                  controller: _number,
                  inputFormatters: [_upperAlnum(10)],
                  decoration: authInputDecoration(
                    context,
                    label: 'Vehicle Number *',
                    hint: 'e.g., MH12AB1234',
                  ),
                ),
              ],
              SizedBox(height: 14.h),
              TextField(
                controller: _model,
                decoration: authInputDecoration(
                  context,
                  label: 'Model (Optional)',
                  hint: 'e.g., Honda Activa',
                ),
              ),
              if (_error != null) ...[
                SizedBox(height: 10.h),
                Text(
                  _error!,
                  style: TextStyle(color: Colors.redAccent, fontSize: 12.sp),
                ),
              ],
              SizedBox(height: 18.h),
              AuthPrimaryButton(label: 'Add Vehicle', onPressed: _save),
            ],
          ),
        ),
      ),
    );
  }
}
