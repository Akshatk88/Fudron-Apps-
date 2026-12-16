import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/registration/presentation/controllers/registration_controller.dart';
import 'package:food_user_application/features/registration/presentation/widgets/image_picker_tile.dart';
import 'package:food_user_application/features/registration/presentation/widgets/labeled_text_field.dart';
import 'package:food_user_application/features/registration/presentation/widgets/onboarding_image_tiles.dart';
import 'package:food_user_application/features/registration/presentation/widgets/onboarding_section.dart';
import 'package:food_user_application/features/registration/presentation/widgets/segmented_toggle.dart';

/// Step 3 — "Legal Documents" / "PAN, GST, FSSAI & bank" (web renderStep3).
class Step3LegalDocuments extends ConsumerStatefulWidget {
  const Step3LegalDocuments({super.key});

  @override
  ConsumerState<Step3LegalDocuments> createState() =>
      _Step3LegalDocumentsState();
}

class _Step3LegalDocumentsState extends ConsumerState<Step3LegalDocuments> {
  late final _ctrl = ref.read(registrationControllerProvider.notifier);
  late final form = _ctrl.form;

  late final _pan = TextEditingController(text: form.panNumber);
  late final _nameOnPan = TextEditingController(text: form.nameOnPan);
  late final _gstNumber = TextEditingController(text: form.gstNumber);
  late final _gstLegalName = TextEditingController(text: form.gstLegalName);
  late final _gstAddress = TextEditingController(text: form.gstAddress);
  late final _fssai = TextEditingController(text: form.fssaiNumber);
  late final _account = TextEditingController(text: form.accountNumber);
  late final _confirmAccount = TextEditingController(
    text: form.confirmAccountNumber,
  );
  late final _ifsc = TextEditingController(text: form.ifscCode);
  late final _holder = TextEditingController(text: form.accountHolderName);
  late final _fssaiExpiry = TextEditingController(text: form.fssaiExpiry);

  @override
  void dispose() {
    for (final c in [
      _pan,
      _nameOnPan,
      _gstNumber,
      _gstLegalName,
      _gstAddress,
      _fssai,
      _account,
      _confirmAccount,
      _ifsc,
      _holder,
      _fssaiExpiry,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _changed() => _ctrl.saveDraft();

  /// Picks one document image.
  Future<void> _pickDoc({
    required OnboardingImage? current,
    required void Function(OnboardingImage?) assign,
    required String folder,
  }) async {
    final file = await pickImageWithSourceSheet(context);
    if (file == null || !mounted) return;
    setState(() => _ctrl.setImage(assign, file));
  }

  Future<void> _pickExpiry() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existing = DateTime.tryParse(form.fssaiExpiry);
    final picked = await showDatePicker(
      context: context,
      initialDate: existing != null && !existing.isBefore(today)
          ? existing
          : today,
      firstDate: today, // past dates disabled, as on the web
      lastDate: DateTime(now.year + 30),
    );
    if (picked == null || !mounted) return;
    setState(() {
      form.fssaiExpiry =
          '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      _fssaiExpiry.text = form.fssaiExpiry;
    });
    _changed();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(registrationControllerProvider.select((s) => s.revision));

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      children: [
        OnboardingSection(
          title: 'PAN details',
          children: [
            LabeledTextField(
              label: 'PAN number',
              controller: _pan,
              hint: 'ABCDE1234F',
              required: true,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                UpperCaseFormatter(),
                LengthLimitingTextInputFormatter(10),
              ],
              onChanged: (v) {
                form.panNumber = v;
                _changed();
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'PAN card holder name',
              controller: _nameOnPan,
              hint: 'Name as on PAN card',
              required: true,
              inputFormatters: [lettersOnlyFormatter],
              onChanged: (v) {
                form.nameOnPan = v;
                _changed();
              },
            ),
            const SizedBox(height: 16),
            OnboardingImageTile(
              label: 'PAN image',
              image: form.panImage,
              required: true,
              onPick: () => _pickDoc(
                current: form.panImage,
                assign: (i) => form.panImage = i,
                folder: 'pan',
              ),
              onRemove: () {
                setState(() => form.panImage = null);
                _changed();
              },
            ),
          ],
        ),
        OnboardingSection(
          title: 'GST details',
          children: [
            const OnboardingLabel('GST registered?'),
            SegmentedToggle<bool>(
              options: const [
                SegmentedOption(true, 'Yes'),
                SegmentedOption(false, 'No'),
              ],
              value: form.gstRegistered,
              onChanged: (v) {
                setState(() => form.gstRegistered = v);
                _changed();
              },
            ),
            if (form.gstRegistered) ...[
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'GST number',
                controller: _gstNumber,
                hint: 'GST number (15 characters)',
                required: true,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                  UpperCaseFormatter(),
                  LengthLimitingTextInputFormatter(15),
                ],
                onChanged: (v) {
                  form.gstNumber = v;
                  _changed();
                },
              ),
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'Legal name',
                controller: _gstLegalName,
                hint: 'Legal name',
                required: true,
                inputFormatters: [lettersOnlyFormatter],
                onChanged: (v) {
                  form.gstLegalName = v;
                  _changed();
                },
              ),
              const SizedBox(height: 16),
              LabeledTextField(
                label: 'Registered address',
                controller: _gstAddress,
                hint: 'Registered address',
                required: true,
                maxLines: 2,
                onChanged: (v) {
                  form.gstAddress = v;
                  _changed();
                },
              ),
              const SizedBox(height: 16),
              OnboardingImageTile(
                label: 'GST image',
                image: form.gstImage,
                required: true,
                onPick: () => _pickDoc(
                  current: form.gstImage,
                  assign: (i) => form.gstImage = i,
                  folder: 'gst',
                ),
                onRemove: () {
                  setState(() => form.gstImage = null);
                  _changed();
                },
              ),
            ],
          ],
        ),
        OnboardingSection(
          title: 'FSSAI details',
          children: [
            LabeledTextField(
              label: 'FSSAI number',
              controller: _fssai,
              hint: '14-digit FSSAI license number',
              required: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(14),
              ],
              onChanged: (v) {
                form.fssaiNumber = v;
                _changed();
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'FSSAI expiry date',
              controller: _fssaiExpiry,
              hint: 'Select date',
              required: true,
              readOnly: true,
              onTap: _pickExpiry,
              suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
            ),
            const SizedBox(height: 16),
            OnboardingImageTile(
              label: 'FSSAI image',
              image: form.fssaiImage,
              required: true,
              onPick: () => _pickDoc(
                current: form.fssaiImage,
                assign: (i) => form.fssaiImage = i,
                folder: 'fssai',
              ),
              onRemove: () {
                setState(() => form.fssaiImage = null);
                _changed();
              },
            ),
          ],
        ),
        OnboardingSection(
          title: 'Bank account details',
          children: [
            LabeledTextField(
              label: 'Account number',
              controller: _account,
              hint: 'Account number',
              required: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(18),
              ],
              onChanged: (v) {
                // setState: the "do not match" hint below depends on it too.
                setState(() => form.accountNumber = v);
                _changed();
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'Re-enter account number',
              controller: _confirmAccount,
              hint: 'Re-enter account number',
              required: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(18),
              ],
              onChanged: (v) {
                setState(() => form.confirmAccountNumber = v);
                _changed();
              },
            ),
            if (form.confirmAccountNumber.isNotEmpty &&
                form.accountNumber != form.confirmAccountNumber) ...[
              const SizedBox(height: 6),
              const Text(
                'Account numbers do not match',
                style: TextStyle(fontSize: 12, color: AppColors.error),
              ),
            ],
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'IFSC code',
              controller: _ifsc,
              hint: 'IFSC code',
              required: true,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                UpperCaseFormatter(),
                LengthLimitingTextInputFormatter(11),
              ],
              onChanged: (v) {
                form.ifscCode = v;
                _changed();
              },
            ),
            const SizedBox(height: 16),
            const OnboardingLabel('Account type', required: true),
            SegmentedToggle<String>(
              options: const [
                SegmentedOption('Saving', 'Saving'),
                SegmentedOption('Current', 'Current'),
              ],
              value: form.accountType.isEmpty ? null : form.accountType,
              onChanged: (v) {
                setState(() => form.accountType = v);
                _changed();
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'Account holder name',
              controller: _holder,
              hint: 'Account holder name',
              required: true,
              inputFormatters: [lettersOnlyFormatter],
              onChanged: (v) {
                form.accountHolderName = v;
                _changed();
              },
            ),
          ],
        ),
      ],
    );
  }
}
