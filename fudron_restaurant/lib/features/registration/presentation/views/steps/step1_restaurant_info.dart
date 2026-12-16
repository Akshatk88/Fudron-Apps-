import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/features/registration/data/registration_repository.dart';
import 'package:food_user_application/features/registration/presentation/controllers/registration_controller.dart';
import 'package:food_user_application/features/registration/presentation/widgets/labeled_text_field.dart';
import 'package:food_user_application/features/registration/presentation/widgets/onboarding_section.dart';
import 'package:food_user_application/features/registration/presentation/widgets/segmented_toggle.dart';
import 'package:food_user_application/features/zones/data/zone_repository.dart';
import 'package:food_user_application/features/zones/domain/zone_model.dart';

/// Step 1 — "Restaurant Info" / "Name, owner & location" (web renderStep1).
class Step1RestaurantInfo extends ConsumerStatefulWidget {
  const Step1RestaurantInfo({super.key});

  @override
  ConsumerState<Step1RestaurantInfo> createState() =>
      _Step1RestaurantInfoState();
}

class _Step1RestaurantInfoState extends ConsumerState<Step1RestaurantInfo> {
  late final _ctrl = ref.read(registrationControllerProvider.notifier);
  late final form = _ctrl.form;

  late final _restaurantName = TextEditingController(text: form.restaurantName);
  late final _ownerName = TextEditingController(text: form.ownerName);
  late final _ownerEmail = TextEditingController(text: form.ownerEmail);
  late final _ownerPhone = TextEditingController(text: form.ownerPhone);
  late final _primaryContact = TextEditingController(
    text: form.primaryContactNumber,
  );
  late final _search = TextEditingController();
  late final _addressLine1 = TextEditingController(text: form.addressLine1);
  late final _addressLine2 = TextEditingController(text: form.addressLine2);
  late final _landmark = TextEditingController(text: form.landmark);
  late final _area = TextEditingController(text: form.area);
  late final _city = TextEditingController(text: form.city);
  late final _state = TextEditingController(text: form.state);
  late final _pincode = TextEditingController(text: form.pincode);

  /// Owner phone is locked when it came from the OTP login (web:
  /// isPhoneVerified).
  late final bool _phoneLocked = form.ownerPhone.length == 10;

  Timer? _debounce;
  List<PlaceSuggestion> _suggestions = const [];
  bool _searching = false;
  bool _locating = false;
  String? _locationError;

  @override
  void dispose() {
    _debounce?.cancel();
    for (final c in [
      _restaurantName,
      _ownerName,
      _ownerEmail,
      _ownerPhone,
      _primaryContact,
      _search,
      _addressLine1,
      _addressLine2,
      _landmark,
      _area,
      _city,
      _state,
      _pincode,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() => _ctrl.saveDraft();

  void _syncAddressControllers() {
    _addressLine1.text = form.addressLine1;
    _area.text = form.area;
    _city.text = form.city;
    _state.text = form.state;
    _pincode.text = form.pincode;
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 3) {
      setState(() {
        _suggestions = const [];
        _searching = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 400), () async {
      if (!mounted) return;
      setState(() => _searching = true);
      final results = await ref
          .read(registrationRepositoryProvider)
          .searchPlaces(value);
      if (!mounted) return;
      // A newer query (or a picked suggestion) replaced this one meanwhile.
      if (_search.text != value) {
        if (_debounce?.isActive != true) setState(() => _searching = false);
        return;
      }
      setState(() {
        _searching = false;
        _suggestions = results;
      });
    });
  }

  Future<void> _selectSuggestion(PlaceSuggestion s) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _suggestions = const [];
      _search.text = s.description;
      _locationError = null;
    });
    final place = await ref
        .read(registrationRepositoryProvider)
        .resolvePlace(s);
    if (!mounted) return;
    if (place == null) {
      setState(
        () => _locationError =
            'Could not fetch this location. Please try another one.',
      );
      return;
    }
    await _ctrl.applyPlace(place);
    if (mounted) setState(_syncAddressControllers);
  }

  Future<void> _useCurrentLocation() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception(
          'Location services are turned off. Please enable them and try again.',
        );
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission denied. Please allow location access to continue.',
        );
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
      await _ctrl.applyPlace(await _placeAt(pos.latitude, pos.longitude));
      if (mounted) setState(_syncAddressControllers);
    } catch (e) {
      if (mounted) {
        setState(
          () => _locationError = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  /// Reverse-geocodes a point into the address parts the form needs.
  Future<PlaceResult> _placeAt(double lat, double lng) async {
    var area = '', city = '', state = '', pincode = '', formatted = '';
    try {
      final marks = await geocoding.placemarkFromCoordinates(lat, lng);
      if (marks.isNotEmpty) {
        final p = marks.first;
        area = p.subLocality?.isNotEmpty == true
            ? p.subLocality!
            : (p.locality ?? '');
        city = p.locality?.isNotEmpty == true
            ? p.locality!
            : (p.subAdministrativeArea ?? '');
        state = p.administrativeArea ?? '';
        pincode = p.postalCode ?? '';
        formatted = [
          p.street,
          p.subLocality,
          p.locality,
          p.administrativeArea,
          p.postalCode,
        ].where((s) => (s ?? '').isNotEmpty).join(', ');
      }
    } catch (_) {}
    return PlaceResult(
      formattedAddress: formatted.isNotEmpty
          ? formatted
          : '${lat.toStringAsFixed(6)}, ${lng.toStringAsFixed(6)}',
      latitude: lat,
      longitude: lng,
      area: area,
      city: city,
      state: state,
      pincode: pincode,
    );
  }

  // pin map

  GoogleMapController? _map;
  LatLng? _cameraPin;
  bool _pinning = false;

  /// Pin moved on the map (tap or drag): fill the address from that point and
  /// re-detect the zone on the server, like the web onboarding map.
  Future<void> _movePin(LatLng p) async {
    if (_pinning) return;
    setState(() {
      _pinning = true;
      _locationError = null;
    });
    try {
      await _ctrl.applyPlace(await _placeAt(p.latitude, p.longitude));
      if (mounted) {
        setState(() {
          _search.clear();
          _suggestions = [];
          _syncAddressControllers();
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _locationError = e.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) setState(() => _pinning = false);
    }
  }

  /// Where the camera starts before any pin: the middle of the active zones
  /// from the server, else India.
  LatLng _defaultCenter(List<ZoneModel> zones) {
    final pts = [for (final z in zones) ...z.points];
    if (pts.isEmpty) return const LatLng(22.9734, 78.6569);
    var lat = 0.0, lng = 0.0;
    for (final p in pts) {
      lat += p.lat;
      lng += p.lng;
    }
    return LatLng(lat / pts.length, lng / pts.length);
  }

  Widget _pinMap() {
    final zones = ref.watch(activeZonesProvider).value ?? const <ZoneModel>[];
    final pin = form.latitude != null && form.longitude != null
        ? LatLng(form.latitude!, form.longitude!)
        : null;
    final area = form.selectedServiceArea;
    // Follow the pin when it is set from search / current location.
    if (pin != null && pin != _cameraPin) {
      _cameraPin = pin;
      _map
          ?.animateCamera(CameraUpdate.newLatLngZoom(pin, 16))
          .catchError((Object _) {});
    }
    List<LatLng> path(ZoneModel z) => [
      for (final p in z.points) LatLng(p.lat, p.lng),
    ];
    final mapHeight = (MediaQuery.sizeOf(context).height * 0.32).clamp(
      160.0,
      240.0,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: mapHeight,
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: pin ?? _defaultCenter(zones),
                    zoom: pin != null ? 16 : (zones.isEmpty ? 4.5 : 11),
                  ),
                  onMapCreated: (c) {
                    _map = c;
                    _cameraPin = pin;
                  },
                  // Let the map pan inside the scrolling form.
                  gestureRecognizers: {
                    Factory<OneSequenceGestureRecognizer>(
                      EagerGestureRecognizer.new,
                    ),
                  },
                  onTap: _pinning ? null : _movePin,
                  zoomControlsEnabled: true,
                  myLocationButtonEnabled: false,
                  mapToolbarEnabled: false,
                  markers: {
                    if (pin != null)
                      Marker(
                        markerId: const MarkerId('pin'),
                        position: pin,
                        draggable: !_pinning,
                        onDragEnd: _movePin,
                      ),
                  },
                  polygons: {
                    for (final z in zones)
                      if (z.points.length >= 3 &&
                          (form.zoneId.isEmpty || z.id == form.zoneId))
                        Polygon(
                          polygonId: PolygonId('zone-${z.id}'),
                          points: path(z),
                          fillColor: AppColors.primary.withValues(alpha: 0.06),
                          strokeColor: AppColors.primary,
                          strokeWidth: 2,
                        ),
                    if (area != null && area.points.length >= 3)
                      Polygon(
                        polygonId: const PolygonId('area'),
                        points: path(area),
                        fillColor: Colors.green.withValues(alpha: 0.16),
                        strokeColor: Colors.green,
                        strokeWidth: 2,
                        zIndex: 2,
                      ),
                  },
                ),
                if (_pinning)
                  const Positioned.fill(
                    child: ColoredBox(
                      color: Color(0x55FFFFFF),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.touch_app_outlined, size: 16, color: AppColors.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                pin == null
                    ? 'Tap on the map to drop a pin at your restaurant.'
                    : 'Drag the pin or tap the map to set the exact entrance of your restaurant.',
                style: const TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild when zone detection / uploads change the form.
    ref.watch(registrationControllerProvider.select((s) => s.revision));
    final locked = form.addressLocked;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      children: [
        OnboardingSection(
          title: 'Restaurant information',
          children: [
            LabeledTextField(
              label: 'Restaurant name',
              controller: _restaurantName,
              hint: 'Customers will see this name',
              required: true,
              onChanged: (v) {
                form.restaurantName = v;
                _changed();
              },
            ),
            const SizedBox(height: 20),
            const OnboardingLabel(
              'Please select Veg or Non Veg',
              required: true,
            ),
            SegmentedToggle<bool>(
              options: const [
                SegmentedOption(true, 'Yes, Pure Veg'),
                SegmentedOption(false, 'No, Mixed Menu'),
              ],
              value: form.pureVegRestaurant,
              onChanged: (v) {
                setState(() => form.pureVegRestaurant = v);
                _changed();
              },
            ),
          ],
        ),
        OnboardingSection(
          title: 'Owner details',
          subtitle:
              'These details will be used for all business communications and updates.',
          children: [
            LabeledTextField(
              label: 'Full name',
              controller: _ownerName,
              hint: 'Owner full name',
              required: true,
              inputFormatters: [lettersOnlyFormatter],
              onChanged: (v) {
                form.ownerName = v;
                _changed();
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'Email address',
              controller: _ownerEmail,
              hint: 'owner@example.com',
              required: true,
              keyboardType: TextInputType.emailAddress,
              onChanged: (v) {
                form.ownerEmail = v.trim();
                _changed();
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'Primary contact number',
              controller: _ownerPhone,
              hint: '98XXXXXX',
              required: true,
              enabled: !_phoneLocked,
              readOnly: _phoneLocked,
              prefixText: '+91  ',
              keyboardType: TextInputType.phone,
              inputFormatters: [IndianPhoneFormatter()],
              onChanged: (v) {
                form.ownerPhone = v;
                _changed();
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              // Stored as `primaryContactNumber` on the server; it is the
              // second number after the login (owner) number above.
              label: 'Secondary contact number',
              controller: _primaryContact,
              hint: "Restaurant's secondary contact number",
              required: true,
              prefixText: '+91  ',
              keyboardType: TextInputType.phone,
              inputFormatters: [IndianPhoneFormatter()],
              onChanged: (v) {
                form.primaryContactNumber = v;
                _changed();
              },
            ),
          ],
        ),
        OnboardingSection(
          title: 'Restaurant location',
          subtitle:
              'Search your restaurant address. Area, city, state and pincode are filled automatically.',
          children: [
            if (!locked) ...[
              LabeledTextField(
                label: 'Search location',
                controller: _search,
                hint: 'Start typing your restaurant address...',
                onChanged: _onSearchChanged,
                suffixIcon: _searching
                    ? const Padding(
                        padding: EdgeInsets.all(14),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                    : const Icon(Icons.search, size: 20),
              ),
              if (_suggestions.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: Column(
                    children: _suggestions
                        .map(
                          (s) => ListTile(
                            dense: true,
                            leading: Icon(
                              Icons.location_on_outlined,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            title: Text(
                              s.description,
                              style: const TextStyle(fontSize: 13),
                            ),
                            onTap: () => _selectSuggestion(s),
                          ),
                        )
                        .toList(),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _locating ? null : _useCurrentLocation,
                  icon: _locating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          Icons.my_location,
                          color: AppColors.primary,
                          size: 18,
                        ),
                  label: Text(
                    _locating ? 'Locating...' : 'Use current location',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    side: BorderSide(
                      color: AppColors.primary.withValues(alpha: 0.4),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ] else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  // No left inset, so the icon lines up with the text above.
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.fromLTRB(0, 8, 12, 8),
                    alignment: Alignment.centerLeft,
                  ),
                  onPressed: () {
                    _ctrl.clearLocation();
                    setState(() {
                      _search.clear();
                      _syncAddressControllers();
                    });
                  },
                  icon: const Icon(Icons.edit_location_alt_outlined, size: 18),
                  label: const Text('Change location'),
                ),
              ),
            const SizedBox(height: 12),
            _pinMap(),
            if (_locationError != null) ...[
              const SizedBox(height: 8),
              Text(
                _locationError!,
                style: const TextStyle(color: AppColors.error, fontSize: 12),
              ),
            ],
            const SizedBox(height: 8),
            _zoneStatus(),
            ..._serviceAreaSection(),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'Shop no. / building no. (optional)',
              controller: _addressLine1,
              hint: 'Shop no. / building no. (optional)',
              enabled: !locked,
              readOnly: locked,
              onChanged: (v) {
                form.addressLine1 = v;
                _changed();
              },
            ),
            const SizedBox(height: 12),
            LabeledTextField(
              label: 'Floor / tower (optional)',
              controller: _addressLine2,
              hint: 'Floor / tower (optional)',
              onChanged: (v) {
                form.addressLine2 = v;
                _changed();
              },
            ),
            const SizedBox(height: 12),
            LabeledTextField(
              label: 'Nearby landmark (optional)',
              controller: _landmark,
              hint: 'Nearby landmark (optional)',
              onChanged: (v) {
                form.landmark = v;
                _changed();
              },
            ),
            const SizedBox(height: 12),
            LabeledTextField(
              label: 'Area / Sector / Locality',
              controller: _area,
              hint: 'Area / Sector / Locality',
              required: true,
              enabled: !locked,
              readOnly: locked,
              onChanged: (v) {
                form.area = v;
                _changed();
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: LabeledTextField(
                    label: 'City',
                    controller: _city,
                    hint: 'City',
                    required: true,
                    enabled: !locked,
                    readOnly: locked,
                    onChanged: (v) {
                      form.city = v;
                      _changed();
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: LabeledTextField(
                    label: 'State',
                    controller: _state,
                    hint: 'State',
                    enabled: !locked,
                    readOnly: locked,
                    onChanged: (v) {
                      form.state = v;
                      _changed();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LabeledTextField(
              label: 'Pincode',
              controller: _pincode,
              hint: 'Pincode',
              enabled: !locked,
              readOnly: locked,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              onChanged: (v) {
                form.pincode = v;
                _changed();
              },
            ),
            const SizedBox(height: 12),
            const Text(
              'Please ensure that this address is the same as mentioned on your FSSAI license.',
              style: TextStyle(fontSize: 11, color: Colors.black45),
            ),
          ],
        ),
      ],
    );
  }

  /// Optional service area inside the detected zone; nothing for a zone that
  /// has none.
  List<Widget> _serviceAreaSection() {
    if (form.zoneStatus != 'in_zone') return const [];
    if (form.serviceAreasStatus == 'error') {
      return [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Could not load service areas.',
                style: TextStyle(fontSize: 12, color: AppColors.error),
              ),
            ),
            TextButton(
              onPressed: _ctrl.loadServiceAreas,
              child: const Text('Retry'),
            ),
          ],
        ),
      ];
    }
    if (form.serviceAreas.isEmpty) return const [];
    final area = form.selectedServiceArea;
    return [
      const SizedBox(height: 16),
      const Text(
        'Service area (optional)',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: Colors.black87,
        ),
      ),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.black12),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: area?.id ?? '',
            items: [
              const DropdownMenuItem(value: '', child: Text('None')),
              for (final a in form.serviceAreas)
                DropdownMenuItem(
                  value: a.id,
                  child: Text(
                    a.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => _ctrl.selectServiceArea(v ?? ''),
          ),
        ),
      ),
      if (area != null) ...[
        const SizedBox(height: 4),
        const Text(
          'Red on the map: your zone. Green: the selected service area, for reference only.',
          style: TextStyle(fontSize: 11, color: Colors.black45),
        ),
      ],
    ];
  }

  Widget _zoneStatus() {
    switch (form.zoneStatus) {
      case 'detecting':
        return const Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 8),
            Flexible(
              child: Text(
                'Detecting service zone...',
                style: TextStyle(fontSize: 12, color: Colors.black54),
              ),
            ),
          ],
        );
      case 'in_zone':
        return Text(
          'Zone auto-detected: ${form.zoneName}',
          style: const TextStyle(
            fontSize: 12,
            color: Colors.green,
            fontWeight: FontWeight.w600,
          ),
        );
      case 'out_of_zone':
        return const Text(
          'No active zone found at this location.',
          style: TextStyle(
            fontSize: 12,
            color: AppColors.error,
            fontWeight: FontWeight.w600,
          ),
        );
      case 'error':
        return Row(
          children: [
            const Expanded(
              child: Text(
                'Could not detect the service zone.',
                style: TextStyle(fontSize: 12, color: AppColors.error),
              ),
            ),
            TextButton(onPressed: _ctrl.detectZone, child: const Text('Retry')),
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }
}
