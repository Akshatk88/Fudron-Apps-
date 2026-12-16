import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_controller.dart';
import 'package:food_user_application/features/auth/presentation/controllers/auth_state.dart';
import 'package:food_user_application/features/registration/data/registration_repository.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/zones/domain/zone_model.dart';

/// Same key as the web's localStorage draft.
const _draftKey = 'restaurant_onboarding_data';

class RegistrationUiState {
  const RegistrationUiState({
    this.currentStep = 0,
    this.isSubmitting = false,
    this.submitError,
    this.isSubmitted = false,
    this.subscription,
    this.loadingSubscription = false,
    this.subscriptionFailed = false,
    this.revision = 0,
    this.isSaving = false,
    this.onboardingFeeWaived = false,
  });

  final int currentStep;
  final bool isSubmitting;

  /// A step is being saved to the server (Continue on steps 1-3).
  final bool isSaving;
  final String? submitError;
  final bool isSubmitted;
  final SubscriptionSettings? subscription;
  final bool loadingSubscription;

  /// The onboarding fee could not be read; the owner can retry.
  final bool subscriptionFailed;

  /// Bumped whenever [RegistrationController.form] changes outside a widget's
  /// own setState (uploads finishing, zone detection), so watchers rebuild.
  final int revision;

  /// Re-applying after a rejection: no fee is asked for (web
  /// `isReonboardBypass`).
  final bool onboardingFeeWaived;

  RegistrationUiState copyWith({
    int? currentStep,
    bool? isSubmitting,
    String? submitError,
    bool clearError = false,
    bool? isSubmitted,
    SubscriptionSettings? subscription,
    bool? loadingSubscription,
    bool? subscriptionFailed,
    bool clearSubscription = false,
    int? revision,
    bool? isSaving,
    bool? onboardingFeeWaived,
  }) {
    return RegistrationUiState(
      onboardingFeeWaived: onboardingFeeWaived ?? this.onboardingFeeWaived,
      isSaving: isSaving ?? this.isSaving,
      currentStep: currentStep ?? this.currentStep,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      submitError: clearError ? null : (submitError ?? this.submitError),
      isSubmitted: isSubmitted ?? this.isSubmitted,
      subscription: clearSubscription
          ? null
          : (subscription ?? this.subscription),
      subscriptionFailed: subscriptionFailed ?? this.subscriptionFailed,
      loadingSubscription: loadingSubscription ?? this.loadingSubscription,
      revision: revision ?? this.revision,
    );
  }
}

String _last10(String phone) {
  final digits = phone.replaceAll(RegExp(r'\D'), '');
  return digits.length > 10 ? digits.substring(digits.length - 10) : digits;
}

/// Drives the 4-step wizard, mirroring the web onboarding
/// (Frontend/src/modules/Food/pages/restaurant/Onboarding.jsx).
class RegistrationController extends Notifier<RegistrationUiState> {
  late final RegistrationFormData form;

  RegistrationRepository get _repo => ref.read(registrationRepositoryProvider);

  @override
  RegistrationUiState build() {
    form = RegistrationFormData();
    return const RegistrationUiState();
  }

  void touch() => state = state.copyWith(revision: state.revision + 1);

  /// Prefills the verified phone and restores a saved draft.
  Future<void> init(String phone, {String? reapplyMode}) async {
    final verified = _last10(phone);
    form.ownerPhone = verified;
    var step = 0;
    final reapplying = reapplyMode != null;
    final freshStart = reapplyMode == 'fresh';
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = freshStart ? null : prefs.getString(_draftKey);
      if (freshStart) await prefs.remove(_draftKey);
      if (raw != null && raw.isNotEmpty) {
        final draft = jsonDecode(raw);
        if (draft is Map<String, dynamic>) {
          final draftPhone = _last10(draft['ownerPhone']?.toString() ?? '');
          if (verified.isEmpty || draftPhone == verified) {
            step = form.applyDraft(draft);
          } else {
            await prefs.remove(_draftKey);
          }
        }
      }
    } catch (_) {
      // A broken draft just means starting fresh.
    }
    if (verified.isNotEmpty) form.ownerPhone = verified;

    // The registration token from verify-otp (see AuthNeedsRegistration).
    final auth = ref.read(authControllerProvider);
    if (auth is AuthNeedsRegistration) {
      _registrationToken = auth.registrationToken;
      final resume = auth.resumeStep;
      if (resume != null && resume >= 2 && resume <= 4 && resume - 1 > step) {
        step = resume - 1;
      }
    } else if (auth is AuthRejected && reapplying) {
      _registrationToken = auth.registrationToken;
    }

    // Resume from the server-side draft, as the web does.
    if (verified.isNotEmpty && !freshStart) {
      final draft = await _repo.getOnboardingDraft(
        verified,
        _registrationToken,
        allowRejected: reapplying,
      );
      if (draft != null) {
        form.applyServerDraft(draft);
        // The server never returns the confirmation field; the rejected
        // application's account number was already confirmed once.
        if (reapplying && form.confirmAccountNumber.isEmpty) {
          form.confirmAccountNumber = form.accountNumber;
        }
      }
    }

    state = state.copyWith(
      currentStep: step,
      revision: state.revision + 1,
      onboardingFeeWaived: reapplying,
    );
    if (form.zoneId.isNotEmpty) await loadServiceAreas();
  }

  String? _registrationToken;

  Future<void> saveDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _draftKey,
        jsonEncode(form.toDraftJson(state.currentStep)),
      );
    } catch (_) {}
  }

  Future<void> clearDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_draftKey);
    } catch (_) {}
  }

  void goToStep(int step) {
    state = state.copyWith(currentStep: step.clamp(0, 3), clearError: true);
    saveDraft();
  }

  /// Sets a picked image into a slot (no background upload — the live server
  /// takes files with the step save and the final register call).
  void setImage(void Function(OnboardingImage?) assign, XFile? file) {
    assign(file == null ? null : OnboardingImage(file: file));
    touch();
    saveDraft();
  }

  /// web: Continue on steps 1-3 saves that step to the server draft
  /// (`/onboarding/step/{n}`).
  Future<String?> saveStep(int stepIndex) async {
    // Callers treat a non-null result as "don't advance".
    if (state.isSaving) return 'Saving your details, please wait...';
    state = state.copyWith(isSaving: true);
    try {
      final step = stepIndex + 1;
      await _repo.saveOnboardingStep(
        step,
        await form.stepFormData(step),
        _registrationToken,
      );
      return null;
    } on OnboardingApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Could not save your details. Please try again.';
    } finally {
      state = state.copyWith(isSaving: false);
      saveDraft();
    }
  }

  /// Applies a searched place / current location and auto-detects the zone.
  Future<void> applyPlace(PlaceResult place) async {
    form.formattedAddress = place.formattedAddress;
    form.addressLine1 = place.formattedAddress;
    form.area = place.area.isNotEmpty ? place.area : place.city;
    form.city = place.city;
    form.state = place.state;
    form.pincode = place.pincode;
    form.latitude = double.parse(place.latitude.toStringAsFixed(6));
    form.longitude = double.parse(place.longitude.toStringAsFixed(6));
    form.addressLocked = true;
    await detectZone();
  }

  Future<void> detectZone() async {
    final lat = form.latitude;
    final lng = form.longitude;
    if (lat == null || lng == null) return;
    // A pin moved within the same zone keeps its service area; areas of another
    // zone never carry over.
    final previousZoneId = form.zoneId;
    final previousAreaId = form.serviceAreaId;
    _resetServiceAreas();
    form.zoneStatus = 'detecting';
    form.zoneId = '';
    form.zoneName = '';
    touch();
    try {
      final result = await _repo.detectZone(lat, lng);
      if (result.inService) {
        form.zoneId = result.zoneId;
        form.zoneName = result.zoneName;
        form.zoneStatus = 'in_zone';
        if (result.zoneId == previousZoneId) {
          form.serviceAreaId = previousAreaId;
        }
      } else {
        form.zoneStatus = 'out_of_zone';
      }
    } catch (_) {
      form.zoneStatus = 'error';
    }
    touch();
    saveDraft();
    if (form.zoneId.isNotEmpty) await loadServiceAreas();
  }

  void _resetServiceAreas() {
    form
      ..serviceAreaId = ''
      ..serviceAreas = const []
      ..serviceAreasStatus = 'idle';
  }

  Future<void> loadServiceAreas() async {
    final zoneId = form.zoneId;
    if (zoneId.isEmpty) return;
    form.serviceAreasStatus = 'loading';
    touch();
    List<ZoneModel>? areas;
    try {
      areas = await _repo.fetchServiceAreas(zoneId);
    } catch (_) {}
    // Wizard closed, or the zone changed while loading.
    if (!ref.mounted || form.zoneId != zoneId) return;
    if (areas == null) {
      form.serviceAreasStatus = 'error';
    } else {
      form
        ..serviceAreas = areas
        ..serviceAreasStatus = 'loaded';
      // Removed by admin since the draft was saved: the server would refuse it.
      if (form.selectedServiceArea == null) form.serviceAreaId = '';
    }
    touch();
    saveDraft();
  }

  void selectServiceArea(String id) {
    form.serviceAreaId = id;
    touch();
    saveDraft();
  }

  /// Unlocks the address so another place can be searched.
  void clearLocation() {
    _resetServiceAreas();
    form
      ..addressLocked = false
      ..formattedAddress = ''
      ..addressLine1 = ''
      ..area = ''
      ..city = ''
      ..state = ''
      ..pincode = ''
      ..latitude = null
      ..longitude = null
      ..zoneId = ''
      ..zoneName = ''
      ..zoneStatus = 'idle';
    touch();
    saveDraft();
  }

  Future<void> loadSubscription() async {
    if (state.loadingSubscription) return;
    // Always re-read: the admin may have switched the fee on or off.
    state = state.copyWith(
      loadingSubscription: true,
      subscriptionFailed: false,
      clearSubscription: true,
    );
    try {
      final settings = await _repo.fetchSubscriptionSettings();
      if (!ref.mounted) return;
      state = state.copyWith(
        subscription: settings,
        loadingSubscription: false,
      );
    } catch (_) {
      if (!ref.mounted) return;
      state = state.copyWith(
        loadingSubscription: false,
        subscriptionFailed: true,
      );
    }
  }

  /// Same body as the web: owner (or restaurant) name, owner phone, email.
  Future<Map<String, dynamic>> createOnboardingFeeOrder() =>
      _repo.createOnboardingFeeOrder(
        name: form.ownerName.trim().isNotEmpty
            ? form.ownerName.trim()
            : form.restaurantName.trim(),
        phone: _last10(form.ownerPhone),
        email: form.ownerEmail.trim(),
      );

  void markOnboardingFeePaid({
    required String orderId,
    required String paymentId,
    required String signature,
  }) {
    form
      ..onboardingFeePaid = true
      ..razorpayOrderId = orderId
      ..razorpayPaymentId = paymentId
      ..razorpaySignature = signature;
    touch();
    saveDraft();
  }

  Future<void> submit() async {
    if (state.isSubmitting || state.isSubmitted) return;
    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await _repo.register(await form.registerFormData(), _registrationToken);
      await clearDraft();
      state = state.copyWith(isSubmitting: false, isSubmitted: true);
    } on OnboardingApiException catch (e) {
      state = state.copyWith(isSubmitting: false, submitError: e.message);
      // "razorpayOrderId is required...": the fee was switched on meanwhile.
      if (form.razorpayPaymentId.isEmpty &&
          e.message.contains('is required for onboarding fee payment')) {
        form.onboardingFeePaid = false;
        state = state.copyWith(onboardingFeeWaived: false);
        await loadSubscription();
      }
    } catch (_) {
      state = state.copyWith(
        isSubmitting: false,
        submitError: 'Registration failed. Please try again.',
      );
    }
  }
}

/// autoDispose: a finished or abandoned wizard must not leak its state into the
/// next registration in the same app session (the draft lives on disk).
final registrationControllerProvider =
    NotifierProvider.autoDispose<RegistrationController, RegistrationUiState>(
      RegistrationController.new,
    );
