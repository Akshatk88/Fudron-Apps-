import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';

import '../../navigation/back_navigation.dart';
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/address_model.dart';
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../core/utils/map_styles.dart';

import '../../../di/location_providers.dart';
import '../../../platform/location/location_service.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../navigation/route_names.dart';
import '../viewmodels/address_viewmodel.dart';

class AddAddressScreen extends ConsumerStatefulWidget {
  const AddAddressScreen({super.key, this.returnResult = false});

  /// True when the caller reads the saved address back (the cart selects it),
  /// so the screen must pop to it.
  final bool returnResult;

  /// Pass as `extra` when pushing the route to get [returnResult] behaviour.
  static const returnResultExtra = 'return-result';

  @override
  ConsumerState<AddAddressScreen> createState() => _AddAddressScreenState();
}

class _AddAddressScreenState extends ConsumerState<AddAddressScreen> {
  bool _useAccountDetails = true;
  String get _accountName =>
      ref.read(authViewModelProvider).value?.displayName ?? '';
  String get _accountPhone =>
      ref.read(authViewModelProvider).value?.phone ?? '';

  String _selectedType = 'Other'; // 'Home', 'Office', 'Other'
  bool _isDetectingLocation = false;
  bool _isSaving = false;

  double? _latitude;
  double? _longitude;

  GoogleMapController? _mapController;
  CameraPosition? _lastCameraPosition;

  final _searchController = TextEditingController();
  List<PlaceSuggestion> _suggestions = const [];
  bool _isSearching = false;

  /// Debounces keystrokes so a search fires per pause, not per character.
  Timer? _searchDebounce;

  /// True while a camera move is being reverse-geocoded, so the card can say so
  /// instead of showing a stale address under a pin that has already moved.
  bool _isResolvingPin = false;

  bool _suppressNextIdle = false;

  /// Whether the map has been pointed at somewhere real — a GPS fix, a search
  /// result, or an address being edited — rather than still sitting on the
  /// zoomed-out starting view.
  bool _hasRealMapPosition = false;

  /// Only used until the first real fix arrives, so the map has something to
  /// open on.
  static const _initialCamera = CameraPosition(
    target: LatLng(20.5937, 78.9629),
    zoom: 4,
  );

  final _buildingController = TextEditingController();
  final _streetController = TextEditingController();
  final _areaController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _pincodeController = TextEditingController();
  final _saveAsController = TextEditingController();
  final _instructionsController = TextEditingController();

  bool get _isFormValid =>
      (_buildingController.text.trim().isNotEmpty ||
          _areaController.text.trim().isNotEmpty) &&
      _cityController.text.trim().isNotEmpty &&
      _stateController.text.trim().isNotEmpty &&
      Validators.pincode(_pincodeController.text) == null &&
      !_isSaving;

  @override
  void initState() {
    super.initState();
    _buildingController.addListener(() => setState(() {}));
    _areaController.addListener(() => setState(() {}));
    _saveAsController.addListener(() => setState(() {}));
    _cityController.addListener(() => setState(() {}));
    _stateController.addListener(() => setState(() {}));
    _pincodeController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _buildingController.dispose();
    _streetController.dispose();
    _areaController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pincodeController.dispose();
    _saveAsController.dispose();
    _instructionsController.dispose();
    _mapController?.dispose();
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  Future<void> _detectCurrentLocation() async {
    Haptics.medium();
    setState(() => _isDetectingLocation = true);

    final locationService = ref.read(locationServiceProvider);
    final result = await locationService.getCurrentLocationAndAddress();

    if (!mounted) return;
    setState(() => _isDetectingLocation = false);

    if (result.isServiceDisabled) {
      _showPermissionDialog(
        title: context.l10n.addressLocationServicesDisabled,
        message: result.error ?? context.l10n.addressTurnOnGps,
        onOpenSettings: Geolocator.openLocationSettings,
      );
      return;
    }

    if (result.isPermanentlyDenied) {
      _showPermissionDialog(
        title: context.l10n.addressLocationPermissionNeeded,
        message: context.l10n.addressLocationPermanentlyDenied,
        onOpenSettings: Geolocator.openAppSettings,
      );
      return;
    }

    if (result.isPermissionDenied || !result.isSuccess) {
      AppSnackbar.error(
        context,
        result.error ?? context.l10n.addressCouldNotDetectLocation,
      );
      return;
    }

    setState(() {
      _latitude = result.latitude;
      _longitude = result.longitude;
      if (result.building.isNotEmpty) {
        _buildingController.text = result.building;
      }
      if (result.street.isNotEmpty) _streetController.text = result.street;
      if (result.area.isNotEmpty) _areaController.text = result.area;
      if (result.city.isNotEmpty) _cityController.text = result.city;
      if (result.state.isNotEmpty) _stateController.text = result.state;
      if (result.pincode.isNotEmpty) _pincodeController.text = result.pincode;
    });

    final lat = result.latitude;
    final lng = result.longitude;
    if (lat != null && lng != null) {
      _suppressNextIdle = true;
      await _moveCameraTo(lat, lng);
    }
    if (!mounted) return;

    Haptics.success();
    AppSnackbar.success(
      context,
      context.l10n.addressLocationDetectedFilled,
      duration: const Duration(seconds: 2),
    );
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    setState(() {});
    final query = value.trim();
    if (query.length < 3) {
      setState(() {
        _suggestions = const [];
        _isSearching = false;
      });
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 400), () async {
      setState(() => _isSearching = true);
      final results = await ref
          .read(locationServiceProvider)
          .searchPlaces(query);
      if (!mounted) return;
      setState(() {
        _suggestions = results;
        _isSearching = false;
      });
    });
  }

  Future<void> _selectSuggestion(PlaceSuggestion suggestion) async {
    Haptics.light();
    FocusScope.of(context).unfocus();
    setState(() {
      _suggestions = const [];
      _searchController.text = suggestion.description;
    });
    await _moveCameraTo(suggestion.latitude, suggestion.longitude);
  }

  /// The single funnel for pointing the map at a real place — GPS fix, search
  /// result, or an address being edited.
  Future<void> _moveCameraTo(double lat, double lng) async {
    final controller = _mapController;
    if (controller == null) return;
    _hasRealMapPosition = true;
    await controller.animateCamera(
      CameraUpdate.newCameraPosition(
        CameraPosition(target: LatLng(lat, lng), zoom: 17),
      ),
    );
  }

  /// Reverse-geocodes wherever the pin now sits and refills the address fields.
  Future<void> _onPinSettled(CameraPosition position) async {
    if (_suppressNextIdle) {
      _suppressNextIdle = false;
      return;
    }

    if (!_hasRealMapPosition) return;

    final lat = position.target.latitude;
    final lng = position.target.longitude;
    setState(() {
      _latitude = lat;
      _longitude = lng;
      _isResolvingPin = true;
    });

    final result = await ref
        .read(locationServiceProvider)
        .reverseGeocode(lat, lng);
    if (!mounted) return;

    setState(() {
      _isResolvingPin = false;
      // Only overwrite what the lookup actually resolved, so a field the user
      // typed by hand is not blanked by a sparse result.
      if (result.building.isNotEmpty) {
        _buildingController.text = result.building;
      }
      if (result.street.isNotEmpty) _streetController.text = result.street;
      if (result.area.isNotEmpty) _areaController.text = result.area;
      if (result.city.isNotEmpty) _cityController.text = result.city;
      if (result.state.isNotEmpty) _stateController.text = result.state;
      if (result.pincode.isNotEmpty) _pincodeController.text = result.pincode;
    });
  }

  void _showPermissionDialog({
    required String title,
    required String message,
    required Future<bool> Function() onOpenSettings,
  }) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.cancelLabel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onOpenSettings();
            },
            child: Text(
              context.l10n.commonOpenSettings,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveAddress() async {
    Haptics.light();
    final isLoggedIn = ref.read(authViewModelProvider).value != null;
    if (!isLoggedIn) {
      context.push(
        '${RouteNames.login}?from=${Uri.encodeComponent(RouteNames.addAddress)}',
      );
      return;
    }

    final savedName = _saveAsController.text.trim().isNotEmpty
        ? _saveAsController.text.trim()
        : _selectedType;

    final buildingText = _buildingController.text.trim();
    final streetText = _streetController.text.trim();
    final areaText = _areaController.text.trim();
    final cityText = _cityController.text.trim();
    final stateText = _stateController.text.trim();
    final zipText = _pincodeController.text.trim();

    final invalid = cityText.isEmpty
        ? context.l10n.addressEnterCity
        : stateText.isEmpty
        ? context.l10n.addressEnterState
        : Validators.pincode(zipText);
    if (invalid != null) {
      AppSnackbar.error(context, invalid);
      return;
    }

    final parts = [
      buildingText,
      streetText,
      areaText,
      cityText,
      stateText,
      zipText,
    ].where((s) => s.isNotEmpty).toList();
    final fullAddress = parts.join(', ');

    // The map pin wins.
    var latitude = _latitude;
    var longitude = _longitude;
    if ((latitude == null || longitude == null) && fullAddress.isNotEmpty) {
      final geocoded = await ref
          .read(locationServiceProvider)
          .geocodeAddress(fullAddress);
      if (geocoded != null) {
        latitude = geocoded.latitude;
        longitude = geocoded.longitude;
      }
    }

    final addressModel = AddressModel(
      id: '',
      title: savedName,
      fullAddress: fullAddress.isNotEmpty ? fullAddress : 'Delivery Address',
      type: _selectedType,
      street: streetText.isNotEmpty ? streetText : buildingText,
      // Building / floor / flat and area.
      additionalDetails: [
        if (streetText.isNotEmpty) buildingText,
        areaText,
      ].where((s) => s.isNotEmpty).join(', '),
      city: cityText,
      state: stateText,
      zipCode: zipText,
      latitude: latitude,
      longitude: longitude,
      contactName: _useAccountDetails ? _accountName : null,
      contactPhone: _useAccountDetails ? _accountPhone : null,
    );

    setState(() => _isSaving = true);
    final success = await ref
        .read(addressViewModelProvider.notifier)
        .addAddress(addressModel);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (success) {
      Haptics.success();
      if (widget.returnResult) {
        context.pop<Map<String, String>>({
          'type': _selectedType,
          'title': savedName,
          'subtitle': fullAddress,
        });
      } else {
        context.go(RouteNames.home);
      }
    } else {
      final err = ref.read(addressViewModelProvider.notifier).error;
      AppSnackbar.error(context, err ?? context.l10n.addressCouldNotSave);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    // The place in the fields below, as picked on the map or typed.
    final placeName = [_areaController, _cityController]
        .map((c) => c.text.trim())
        .firstWhere((t) => t.isNotEmpty, orElse: () => '');
    final placeDetail = [_cityController, _stateController]
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty && t != placeName)
        .join(', ');

    return Scaffold(
      backgroundColor: isDark
          ? AppColors.backgroundDark
          : const Color(0xFFF3F4F6),
      appBar: AppBar(
        backgroundColor: isDark
            ? AppColors.surfaceDark
            : const Color(0xFFF3F4F6),
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: textColor),
          onPressed: () => context.backOr(),
        ),
        titleSpacing: 0,
        title: RichText(
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          text: TextSpan(
            children: [
              TextSpan(
                text: placeName.isEmpty
                    ? context.l10n.profileScreenAddNewAddress
                    : '$placeName ',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              if (placeDetail.isNotEmpty)
                TextSpan(
                  text: '| $placeDetail',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.normal,
                    color: secondaryColor,
                  ),
                ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                children: [
                  // Section 0: Search, then pin the exact spot on the map
                  _buildLocationSearch(isDark, textColor, secondaryColor),

                  const SizedBox(height: 10),

                  _buildMapPicker(isDark, textColor, secondaryColor),

                  const SizedBox(height: 12),

                  // Section 0b: Use Current Location Prompt Card
                  _buildUseCurrentLocationCard(
                    isDark,
                    textColor,
                    secondaryColor,
                  ),

                  // Section 1: Receiver Details
                  _buildSectionHeader(
                    context.l10n.addressReceiverDetails,
                    textColor,
                  ),
                  const SizedBox(height: 10),
                  _buildCard(
                    isDark: isDark,
                    child: InkWell(
                      onTap: () {
                        Haptics.light();
                        setState(
                          () => _useAccountDetails = !_useAccountDetails,
                        );
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: _useAccountDetails
                                    ? AppColors.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(5),
                                border: Border.all(
                                  color: _useAccountDetails
                                      ? AppColors.primary
                                      : secondaryColor,
                                  width: 1.5,
                                ),
                              ),
                              child: _useAccountDetails
                                  ? const Icon(
                                      Icons.check,
                                      size: 16,
                                      color: Colors.white,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.addressUseMyAccountDetails,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$_accountName, $_accountPhone',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: secondaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Section 2: Location Details
                  _buildSectionHeader(
                    context.l10n.addressLocationDetails,
                    textColor,
                  ),
                  const SizedBox(height: 10),
                  _buildCard(
                    isDark: isDark,
                    child: Column(
                      children: [
                        // Custom Segmented Selector (Home, Office, Other)
                        _SlidingSegmentedControl(
                          selectedType: _selectedType,
                          isDark: isDark,
                          onSelected: (type) {
                            Haptics.light();
                            setState(() => _selectedType = type);
                          },
                        ),

                        const SizedBox(height: 16),

                        _AnimatedFocusPillField(
                          controller: _buildingController,
                          hintText: context.l10n.addressBuildingHint,
                          isDark: isDark,
                        ),

                        const SizedBox(height: 12),

                        _AnimatedFocusPillField(
                          controller: _streetController,
                          hintText: context.l10n.addressStreetHint,
                          isDark: isDark,
                        ),

                        const SizedBox(height: 12),

                        // Area/Locality Input Box + Map Thumbnail Card
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: _AnimatedFocusPillField(
                                controller: _areaController,
                                hintText: context.l10n.addressAreaHint,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Map Box
                            InkWell(
                              onTap: _isDetectingLocation
                                  ? null
                                  : _detectCurrentLocation,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.primaryTintDark
                                      : AppColors.primaryTint,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColors.primary.withValues(
                                            alpha: 0.4,
                                          )
                                        : AppColors.primarySoft,
                                    width: 1.2,
                                  ),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.my_location_rounded,
                                      color: AppColors.primary,
                                      size: 24,
                                    ),
                                    const SizedBox(height: 2),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _isDetectingLocation
                                              ? context.l10n.addressDetecting
                                              : context.l10n.addressGpsFix,
                                          maxLines: 1,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        Row(
                          children: [
                            Expanded(
                              child: _AnimatedFocusPillField(
                                controller: _cityController,
                                hintText: context.l10n.addressCityHint,
                                isDark: isDark,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _AnimatedFocusPillField(
                                controller: _stateController,
                                hintText: context.l10n.addressStateHint,
                                isDark: isDark,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        _AnimatedFocusPillField(
                          controller: _pincodeController,
                          hintText: context.l10n.addressPincodeHint,
                          isDark: isDark,
                          keyboardType: TextInputType.number,
                          formatters: [
                            FilteringTextInputFormatter.digitsOnly,
                            LengthLimitingTextInputFormatter(6),
                          ],
                        ),

                        const SizedBox(height: 12),

                        _AnimatedFocusPillField(
                          controller: _saveAsController,
                          hintText: context.l10n.addressSaveAsHint,
                          isDark: isDark,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Section 3: Delivery Instructions
                  _buildSectionHeader(
                    context.l10n.addressDeliveryInstructionsOptional,
                    textColor,
                  ),
                  const SizedBox(height: 10),
                  _buildDeliveryInstructionsCard(
                    isDark,
                    textColor,
                    secondaryColor,
                  ),

                  const SizedBox(height: 24),

                  // Save Address Button
                  _AnimatedSaveButton(
                    isEnabled: _isFormValid,
                    isDark: isDark,
                    onPressed: _saveAddress,
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationSearch(
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          onChanged: _onSearchChanged,
          textInputAction: TextInputAction.search,
          style: TextStyle(fontSize: 14, color: textColor),
          decoration: InputDecoration(
            hintText: context.l10n.addressSearchHint,
            hintStyle: TextStyle(fontSize: 13.5, color: secondaryColor),
            prefixIcon: Icon(Icons.search, size: 20, color: secondaryColor),
            suffixIcon: _isSearching
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                  )
                : (_searchController.text.isEmpty
                      ? null
                      : IconButton(
                          icon: Icon(
                            Icons.close,
                            size: 18,
                            color: secondaryColor,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _suggestions = const []);
                          },
                        )),
            filled: true,
            fillColor: isDark ? AppColors.cardDark : Colors.white,
            contentPadding: const EdgeInsets.symmetric(vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            // The theme's 18px enabled/focused borders would replace the above.
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(color: AppColors.primary, width: 1.5),
            ),
          ),
        ),
        // Only rendered when there is something to choose — no empty dropdown.
        if (_suggestions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 6),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                for (var i = 0; i < _suggestions.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.borderDark
                          : const Color(0xFFEFF1F4),
                    ),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: secondaryColor,
                    ),
                    title: Text(
                      _suggestions[i].description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 13, color: textColor),
                    ),
                    onTap: () => _selectSuggestion(_suggestions[i]),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildMapPicker(bool isDark, Color textColor, Color secondaryColor) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        height: 220,
        child: Stack(
          children: [
            Positioned.fill(
              child: GoogleMap(
                style: MapStyles.mutedGrey,
                initialCameraPosition: _initialCamera,
                gestureRecognizers: <Factory<OneSequenceGestureRecognizer>>{
                  Factory<OneSequenceGestureRecognizer>(
                    () => EagerGestureRecognizer(),
                  ),
                },
                onMapCreated: (controller) {
                  _mapController = controller;
                  // Open on the saved point when editing, so the pin starts
                  // where the address already is instead of jumping there
                  // later.
                  final lat = _latitude;
                  final lng = _longitude;
                  if (lat != null && lng != null) {
                    _suppressNextIdle = true;
                    _moveCameraTo(lat, lng);
                  }
                },
                // Fires whenever the camera actually starts moving, including a
                // finger drag, and never on the initial load.
                onCameraMoveStarted: () => _hasRealMapPosition = true,
                onCameraIdle: () {
                  // onCameraIdle carries no position, so read the last one the
                  // move reported.
                  final position = _lastCameraPosition;
                  if (position != null) _onPinSettled(position);
                },
                onCameraMove: (position) => _lastCameraPosition = position,
                myLocationEnabled: false,
                myLocationButtonEnabled: false,
                zoomControlsEnabled: false,
                mapToolbarEnabled: false,
                // No marker layer: the pin is drawn on top and the map slides
                // beneath it.
                markers: const {},
              ),
            ),

            // The pin itself.
            IgnorePointer(
              child: Center(
                child: Transform.translate(
                  offset: const Offset(0, -14),
                  child: Icon(
                    Icons.location_on,
                    size: 40,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),

            Positioned(
              left: 10,
              top: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: (isDark ? Colors.black : Colors.white).withValues(
                    alpha: 0.85,
                  ),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isResolvingPin) ...[
                      SizedBox(
                        width: 11,
                        height: 11,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.6,
                          valueColor: AlwaysStoppedAnimation(AppColors.primary),
                        ),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      _isResolvingPin
                          ? context.l10n.addressFindingAddress
                          : context.l10n.addressMoveMapToSetLocation,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Positioned(
              right: 10,
              bottom: 10,
              child: Material(
                color: isDark ? AppColors.cardDark : Colors.white,
                shape: const CircleBorder(),
                elevation: 2,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _isDetectingLocation ? null : _detectCurrentLocation,
                  child: Padding(
                    padding: const EdgeInsets.all(9),
                    child: _isDetectingLocation
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(
                                AppColors.primary,
                              ),
                            ),
                          )
                        : Icon(
                            Icons.my_location,
                            size: 20,
                            color: AppColors.primary,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUseCurrentLocationCard(
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [AppColors.primaryTintDark, AppColors.primaryTintDark]
              : [AppColors.primaryTint, AppColors.primaryTintStrong],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isDetectingLocation ? null : _detectCurrentLocation,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: _isDetectingLocation
                      ? const Padding(
                          padding: EdgeInsets.all(12),
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Icon(
                          Icons.my_location_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              context.l10n.addressUseCurrentLocation,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'GPS',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _isDetectingLocation
                            ? context.l10n.addressDetectingGps
                            : (_latitude != null && _longitude != null
                                  ? context.l10n.addressGpsCoordinatesDetected(
                                      _latitude!.toStringAsFixed(4),
                                      _longitude!.toStringAsFixed(4),
                                    )
                                  : context.l10n.addressTapToDetect),
                        style: TextStyle(fontSize: 12.5, color: secondaryColor),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, Color textColor) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
  }

  Widget _buildDeliveryInstructionsCard(
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    final presets = [
      {'icon': '🔕', 'text': context.l10n.addressPresetAvoidBell},
      {'icon': '🚪', 'text': context.l10n.addressPresetLeaveAtDoor},
      {'icon': '📞', 'text': context.l10n.addressPresetCallOnArrival},
      {'icon': '🐕', 'text': context.l10n.addressPresetBewarePets},
    ];

    return _buildCard(
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1.
          Text(
            context.l10n.addressQuickSuggestions,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: secondaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: presets.map((preset) {
              final chipText = preset['text']!;
              final isSelected = _instructionsController.text.contains(
                chipText,
              );

              return InkWell(
                onTap: () {
                  Haptics.light();
                  setState(() {
                    if (isSelected) {
                      _instructionsController.text = _instructionsController
                          .text
                          .replaceAll(chipText, '')
                          .replaceAll(RegExp(r',\s*,'), ',')
                          .replaceAll(RegExp(r'^\s*,\s*|\s*,\s*$'), '')
                          .trim();
                    } else {
                      final current = _instructionsController.text.trim();
                      if (current.isEmpty) {
                        _instructionsController.text = chipText;
                      } else {
                        _instructionsController.text = '$current, $chipText';
                      }
                    }
                  });
                },
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.12)
                        : (isDark
                              ? AppColors.primaryTintDark
                              : const Color(0xFFF4F5F8)),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.primary
                          : (isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0)),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        preset['icon']!,
                        style: const TextStyle(fontSize: 12),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        chipText,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: isSelected
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: isSelected ? AppColors.primary : textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: 12),

          // 2.
          Container(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E293B) : const Color(0xFFFAFAFC),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark
                    ? const Color(0xFF334155)
                    : const Color(0xFFE2E8F0),
                width: 1.0,
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.primaryTintDark
                        : AppColors.primaryTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: Icon(
                      Icons.edit_note_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _instructionsController,
                    minLines: 1,
                    maxLines: 3,
                    maxLength: 200,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: textColor,
                      fontWeight: FontWeight.w500,
                    ),
                    onChanged: (val) => setState(() {}),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: context.l10n.addressInstructionsHint,
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: secondaryColor.withValues(alpha: 0.65),
                      ),
                      // The theme fills every field; here it painted a
                      // differently-coloured block inside the tinted box.
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (_instructionsController.text.isNotEmpty)
                  GestureDetector(
                    onTap: () {
                      Haptics.light();
                      _instructionsController.clear();
                      setState(() {});
                    },
                    child: Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: secondaryColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard({required bool isDark, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: child,
    );
  }
}

/// Save Address CTA — smooth enabled/disabled color crossfade
/// (AnimatedContainer) plus a subtle press-scale, on top of the ripple InkWell
/// already gives for free.
class _AnimatedSaveButton extends StatefulWidget {
  final bool isEnabled;
  final bool isDark;
  final VoidCallback onPressed;

  const _AnimatedSaveButton({
    required this.isEnabled,
    required this.isDark,
    required this.onPressed,
  });

  @override
  State<_AnimatedSaveButton> createState() => _AnimatedSaveButtonState();
}

class _AnimatedSaveButtonState extends State<_AnimatedSaveButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final backgroundColor = widget.isEnabled
        ? AppColors.primary
        : (isDark ? Colors.grey[800]! : const Color(0xFFE2E4E8));
    final textColor = widget.isEnabled
        ? Colors.white
        : (isDark ? Colors.white38 : const Color(0xFF9E9E9E));

    return AnimatedScale(
      scale: _isPressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeOut,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(25),
          onTapDown: widget.isEnabled
              ? (_) => setState(() => _isPressed = true)
              : null,
          onTapUp: widget.isEnabled
              ? (_) => setState(() => _isPressed = false)
              : null,
          onTapCancel: widget.isEnabled
              ? () => setState(() => _isPressed = false)
              : null,
          onTap: widget.isEnabled ? widget.onPressed : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 50),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: BorderRadius.circular(25),
            ),
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 250),
              style: TextStyle(
                color: textColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              child: Text(
                context.l10n.addressSaveAddress,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom Equal-Sized Segmented Control for Home / Office / Other
class _SlidingSegmentedControl extends StatelessWidget {
  final String selectedType;
  final bool isDark;
  final ValueChanged<String> onSelected;

  const _SlidingSegmentedControl({
    required this.selectedType,
    required this.isDark,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final types = const ['Home', 'Office', 'Other'];
    final selectedIndex = types.indexOf(selectedType);

    final double alignX = selectedIndex == 0
        ? -1.0
        : (selectedIndex == 1 ? 0.0 : 1.0);

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B1B1B) : const Color(0xFFF2F4F7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = (constraints.maxWidth) / 3;

          return Stack(
            children: [
              // Smooth Sliding Active Pill Background
              AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment(alignX, 0),
                child: Container(
                  width: itemWidth,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white : Colors.black,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),

              // Option Items Row with Clean Alignment
              Row(
                children: [
                  _buildTabItem(
                    type: 'Home',
                    icon: Icons.home_outlined,
                    isSelected: selectedType == 'Home',
                  ),
                  _buildTabItem(
                    type: 'Office',
                    icon: Icons.work_outline,
                    isSelected: selectedType == 'Office',
                  ),
                  _buildTabItem(
                    type: 'Other',
                    icon: Icons.more_horiz_outlined,
                    isSelected: selectedType == 'Other',
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabItem({
    required String type,
    required IconData icon,
    required bool isSelected,
  }) {
    final activeTextColor = isDark ? Colors.black : Colors.white;
    final inactiveTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textPrimaryLight;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelected(type),
        child: Center(
          // A third of a 320dp card is tight at large text: shrink the icon +
          // label rather than overflow the segment.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: isSelected ? activeTextColor : inactiveTextColor,
                ),
                const SizedBox(width: 6),
                Text(
                  _typeLabel(type),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? activeTextColor : inactiveTextColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Display label for an address type; [type] itself is the value sent to the
/// backend and stays English.
String _typeLabel(String type) {
  switch (type) {
    case 'Home':
      return appL10n.addressTypeHome;
    case 'Office':
      return appL10n.addressTypeOffice;
    case 'Other':
      return appL10n.addressTypeOther;
  }
  return type;
}

/// Animated Focus Text Field
class _AnimatedFocusPillField extends StatefulWidget {
  final TextEditingController controller;
  final String hintText;
  final bool isDark;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? formatters;

  const _AnimatedFocusPillField({
    required this.controller,
    required this.hintText,
    required this.isDark,
    this.keyboardType,
    this.formatters,
  });

  @override
  State<_AnimatedFocusPillField> createState() =>
      _AnimatedFocusPillFieldState();
}

class _AnimatedFocusPillFieldState extends State<_AnimatedFocusPillField> {
  final FocusNode _focusNode = FocusNode();

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final defaultBorderColor = isDark
        ? AppColors.borderDark
        : const Color(0xFFDCDFE4);

    return TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      keyboardType: widget.keyboardType,
      inputFormatters: widget.formatters,
      style: TextStyle(
        fontSize: 13.5,
        color: isDark ? Colors.white : AppColors.textPrimaryLight,
      ),
      decoration: InputDecoration(
        hintText: widget.hintText,
        hintStyle: TextStyle(
          fontSize: 13.5,
          color: isDark ? AppColors.textSecondaryDark : const Color(0xFF9EA3AE),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: defaultBorderColor, width: 1.2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(24),
          borderSide: BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}
