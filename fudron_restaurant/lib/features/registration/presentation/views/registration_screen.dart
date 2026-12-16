import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/features/registration/presentation/controllers/registration_controller.dart';
import 'package:food_user_application/features/registration/presentation/views/steps/step1_restaurant_info.dart';
import 'package:food_user_application/features/registration/presentation/views/steps/step2_menu_hours.dart';
import 'package:food_user_application/features/registration/presentation/views/steps/step3_legal_documents.dart';
import 'package:food_user_application/features/registration/presentation/views/steps/step4_subscription.dart';
import 'package:food_user_application/features/registration/presentation/widgets/step_progress_header.dart';

// Same steps as the web (components/restaurant/onboardingStyles.js).
const _stepTitles = [
  'Restaurant Info',
  'Menu & Hours',
  'Legal Documents',
  'Onboarding Fee',
];
const _stepSubtitles = [
  'Name, owner & location',
  'Photos & delivery timings',
  'PAN, GST, FSSAI & bank',
  'One-time onboarding fee',
];

class RegistrationScreen extends ConsumerStatefulWidget {
  const RegistrationScreen({
    super.key,
    required this.initialPhone,
    this.reapplyMode,
  });

  final String initialPhone;

  /// Re-applying after a rejection: 'edit' prefills the rejected application,
  /// 'fresh' starts from an empty form.
  final String? reapplyMode;

  @override
  ConsumerState<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends ConsumerState<RegistrationScreen> {
  PageController? _pageController;
  bool _handledSubmit = false;

  RegistrationController get _ctrl =>
      ref.read(registrationControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _ctrl.init(widget.initialPhone, reapplyMode: widget.reapplyMode);
      if (!mounted) return;
      setState(() {
        _pageController = PageController(
          initialPage: ref.read(registrationControllerProvider).currentStep,
        );
      });
    });
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  void _toast(String message, {Color? color}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color ?? AppColors.error,
        ),
      );
  }

  void _animateTo(int step) {
    _ctrl.goToStep(step);
    _pageController?.animateToPage(
      step,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _onExit() async {
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: const Text('Leave onboarding?'),
        content: const Text(
          'Your details are saved on this phone. You can continue later by logging in with the same number.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'discard'),
            child: const Text(
              'Discard',
              style: TextStyle(color: AppColors.error),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'save'),
            child: const Text('Save & exit'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Keep editing'),
          ),
        ],
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'discard') {
      await _ctrl.clearDraft();
    } else {
      await _ctrl.saveDraft();
    }
    if (mounted) context.go('/login');
  }

  void _onBack(int step) {
    if (step == 0) {
      _onExit();
    } else {
      _animateTo(step - 1);
    }
  }

  /// Continue validates the current step and shows only the first error, as the
  /// web does.
  Future<void> _onContinue(int step) async {
    FocusScope.of(context).unfocus();
    final form = _ctrl.form;
    final errors = form.errorsForStep(step);
    if (errors.isNotEmpty) {
      _toast(errors.first);
      return;
    }
    if (step < 3) {
      // web: each step is saved to the server draft before moving on.
      final error = await _ctrl.saveStep(step);
      if (!mounted) return;
      if (error != null) {
        _toast(error);
        return;
      }
      _animateTo(step + 1);
      return;
    }
    // Final step: make sure earlier steps are still valid (a restored draft can
    // skip ahead), then the fee.
    for (var s = 0; s < 3; s++) {
      final e = form.errorsForStep(s);
      if (e.isNotEmpty) {
        _animateTo(s);
        _toast(e.first);
        return;
      }
    }
    if (ref.read(registrationControllerProvider).onboardingFeeWaived) {
      _ctrl.submit();
      return;
    }
    final sub = ref.read(registrationControllerProvider).subscription;
    if (sub == null) {
      final failed = ref
          .read(registrationControllerProvider)
          .subscriptionFailed;
      _toast(
        failed
            ? 'Could not load the onboarding fee. Please retry.'
            : 'Loading onboarding fee, please wait...',
      );
      return;
    }
    if (sub.requiresOnboardingFee && !form.onboardingFeePaid) {
      _toast('Please pay the onboarding fee to submit your application.');
      return;
    }
    _ctrl.submit();
  }

  @override
  Widget build(BuildContext context) {
    final ui = ref.watch(registrationControllerProvider);
    final uploading = ui.isSaving;

    ref.listen(registrationControllerProvider, (prev, next) {
      if (next.submitError != null && next.submitError != prev?.submitError) {
        _toast(next.submitError!);
      }
      if (next.isSubmitted && !_handledSubmit) {
        _handledSubmit = true;
        _toast(
          'Registration submitted for admin approval.',
          color: Colors.green,
        );
        context.go(
          '/application-status',
          extra: {
            'status': 'pending',
            'message': 'Your restaurant registration is pending approval.',
            'phone': _ctrl.form.ownerPhone,
          },
        );
      }
    });

    final controller = _pageController;
    final step = ui.currentStep;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !ui.isSubmitting && !uploading) _onBack(step);
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF7F2),
        body: SafeArea(
          child: controller == null
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final shortHeight = constraints.maxHeight < 460;
                    final keyboardOpen =
                        MediaQuery.viewInsetsOf(context).bottom > 0;
                    final hideActions =
                        keyboardOpen && constraints.maxHeight < 300;
                    return Stack(
                      children: [
                        // Wizard keeps a readable width on tablets.
                        ResponsiveCenter(
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  8,
                                  20,
                                  0,
                                ),
                                child: Row(
                                  children: [
                                    IconButton(
                                      onPressed: ui.isSubmitting
                                          ? null
                                          : _onExit,
                                      icon: const Icon(
                                        Icons.close,
                                        color: Colors.black87,
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        children: [
                                          Text(
                                            'Step ${step + 1} of 4',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: Colors.black45,
                                            ),
                                          ),
                                          Text(
                                            _stepSubtitles[step],
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.black54,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 48),
                                  ],
                                ),
                              ),
                              if (!shortHeight)
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    24,
                                    8,
                                    24,
                                    0,
                                  ),
                                  child: StepProgressHeader(
                                    currentStep: step,
                                    stepTitles: _stepTitles,
                                  ),
                                ),
                              Expanded(
                                child: PageView(
                                  controller: controller,
                                  physics: const NeverScrollableScrollPhysics(),
                                  children: const [
                                    Step1RestaurantInfo(),
                                    Step2MenuHours(),
                                    Step3LegalDocuments(),
                                    Step4Subscription(),
                                  ],
                                ),
                              ),
                              if (!hideActions)
                                Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    24,
                                    8,
                                    24,
                                    shortHeight ? 8 : 20,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 52,
                                          child: OutlinedButton(
                                            // Not while a step save is in
                                            // flight: its success would then
                                            // jump forward again.
                                            onPressed:
                                                (uploading || ui.isSubmitting)
                                                ? null
                                                : () => _onBack(step),
                                            style: OutlinedButton.styleFrom(
                                              foregroundColor: Colors.black87,
                                              side: const BorderSide(
                                                color: Colors.black12,
                                              ),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                            ),
                                            child: const Text('Back'),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        flex: 2,
                                        child: SizedBox(
                                          height: 52,
                                          child: ElevatedButton(
                                            onPressed:
                                                (uploading || ui.isSubmitting)
                                                ? null
                                                : () => _onContinue(step),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.black,
                                              foregroundColor: Colors.white,
                                              disabledBackgroundColor:
                                                  Colors.black26,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                              elevation: 0,
                                            ),
                                            // One line even at 320dp / text
                                            // scale 1.2.
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Text(
                                                uploading
                                                    ? 'Saving...'
                                                    : ui.isSubmitting
                                                    ? 'Submitting...'
                                                    : step == 3
                                                    ? 'Submit for approval'
                                                    : 'Continue',
                                                maxLines: 1,
                                                style: const TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (ui.isSubmitting) const _ProcessingOverlay(),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

/// web: full-screen "Processing Registration" overlay while submitting.
class _ProcessingOverlay extends StatelessWidget {
  const _ProcessingOverlay();

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: Colors.white.withValues(alpha: 0.92),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text(
              'Processing Registration',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            SizedBox(height: 8),
            Text(
              'Please wait while we submit your details. Do not close the app.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
