import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/registration/presentation/controllers/registration_controller.dart';
import 'package:food_user_application/features/registration/presentation/widgets/chip_multi_select.dart';
import 'package:food_user_application/features/registration/presentation/widgets/image_picker_tile.dart';
import 'package:food_user_application/features/registration/presentation/widgets/labeled_text_field.dart';
import 'package:food_user_application/features/registration/presentation/widgets/onboarding_image_tiles.dart';
import 'package:food_user_application/features/registration/presentation/widgets/onboarding_section.dart';

const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const _maxMenuImages = 10;

/// Step 2 — "Menu & Hours" / "Photos & delivery timings" (web renderStep2).
class Step2MenuHours extends ConsumerStatefulWidget {
  const Step2MenuHours({super.key});

  @override
  ConsumerState<Step2MenuHours> createState() => _Step2MenuHoursState();
}

class _Step2MenuHoursState extends ConsumerState<Step2MenuHours> {
  late final _ctrl = ref.read(registrationControllerProvider.notifier);
  late final form = _ctrl.form;
  late final _eta = TextEditingController(text: form.estimatedDeliveryTime);
  late final _openingCtrl = TextEditingController(
    text: _label(form.openingTime),
  );
  late final _closingCtrl = TextEditingController(
    text: _label(form.closingTime),
  );

  @override
  void dispose() {
    _eta.dispose();
    _openingCtrl.dispose();
    _closingCtrl.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _addMenuImages() async {
    final source = await _askSource();
    if (source == null) return;
    final remaining = _maxMenuImages - form.menuImages.length;
    List<XFile> picked;
    if (source == ImageSource.gallery) {
      picked = await ImagePicker().pickMultiImage(
        imageQuality: 82,
        maxWidth: 1600,
        maxHeight: 1600,
      );
    } else {
      final one = await ImagePicker().pickImage(
        source: ImageSource.camera,
        imageQuality: 82,
        maxWidth: 1600,
        maxHeight: 1600,
      );
      picked = one == null ? [] : [one];
    }
    if (picked.isEmpty || !mounted) return;
    setState(() {
      form.menuImages.addAll(
        picked.take(remaining).map((file) => OnboardingImage(file: file)),
      );
    });
    _ctrl.saveDraft();
  }

  Future<ImageSource?> _askSource() => showModalBottomSheet<ImageSource>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => SafeArea(
      child: Wrap(
        children: [
          ListTile(
            leading: const Icon(
              Icons.photo_camera_outlined,
              color: AppColors.primary,
            ),
            title: const Text('Take a photo'),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(
              Icons.photo_library_outlined,
              color: AppColors.primary,
            ),
            title: const Text('Choose from gallery'),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );

  Future<void> _pickProfile() async {
    final file = await pickImageWithSourceSheet(context);
    if (file == null || !mounted) return;
    setState(() => _ctrl.setImage((i) => form.profileImage = i, file));
  }

  Future<void> _pickTime({required bool opening}) async {
    final current = opening ? form.openingTime : form.closingTime;
    final mins = timeToMinutes(current);
    final picked = await showTimePicker(
      context: context,
      initialTime: mins == null
          ? TimeOfDay(hour: opening ? 9 : 22, minute: 0)
          : TimeOfDay(hour: mins ~/ 60, minute: mins % 60),
    );
    if (picked == null || !mounted) return;
    final value =
        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
    final open = opening ? value : form.openingTime;
    final close = opening ? form.closingTime : value;
    final o = timeToMinutes(open), c = timeToMinutes(close);
    // Checked on pick as well as on Continue, like the web.
    if (o != null && c != null) {
      if (o == c) {
        _toast('Opening time and closing time cannot be same');
        return;
      }
      if (c < o) {
        _toast('Closing time cannot be less than opening time');
        return;
      }
    }
    setState(() {
      if (opening) {
        form.openingTime = value;
        _openingCtrl.text = _label(value);
      } else {
        form.closingTime = value;
        _closingCtrl.text = _label(value);
      }
    });
    _ctrl.saveDraft();
  }

  String _label(String hhmm) {
    final mins = timeToMinutes(hhmm);
    if (mins == null) return '';
    final h = mins ~/ 60, m = mins % 60;
    final hour12 = h % 12 == 0 ? 12 : h % 12;
    return '${hour12.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')} ${h >= 12 ? 'PM' : 'AM'}';
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(registrationControllerProvider.select((s) => s.revision));

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      children: [
        OnboardingSection(
          title: 'Menu images',
          subtitle:
              'Upload clear photos of your menu. At least one is required.',
          children: [
            const OnboardingLabel('Menu images', required: true),
            OnboardingImageGrid(
              images: form.menuImages,
              maxCount: _maxMenuImages,
              onAdd: _addMenuImages,
              onRemove: (i) {
                setState(() => form.menuImages.removeAt(i));
                _ctrl.saveDraft();
              },
              onRetry: (_) {},
            ),
            const SizedBox(height: 6),
            const Text(
              'JPG, PNG, WebP',
              style: TextStyle(fontSize: 11, color: Colors.black45),
            ),
          ],
        ),
        OnboardingSection(
          title: 'Restaurant profile image',
          subtitle: 'This photo is shown to customers on your restaurant page.',
          children: [
            Center(
              child: OnboardingImageTile(
                label: 'Restaurant profile image',
                image: form.profileImage,
                required: true,
                circular: true,
                height: 120,
                onPick: _pickProfile,
                onRemove: () {
                  setState(() => form.profileImage = null);
                  _ctrl.saveDraft();
                },
              ),
            ),
          ],
        ),
        OnboardingSection(
          title: 'Cuisines',
          subtitle: 'Pick up to $maxCuisines cuisines your restaurant serves.',
          children: [
            const OnboardingLabel('Cuisines', required: true),
            ChipMultiSelect(
              options: cuisineOptions,
              selected: form.cuisines,
              onToggle: (cuisine) {
                if (form.cuisines.contains(cuisine)) {
                  setState(() => form.cuisines.remove(cuisine));
                } else if (form.cuisines.length >= maxCuisines) {
                  _toast('You can select up to $maxCuisines cuisines');
                  return;
                } else {
                  // Kept in the options' order, as the web sends them.
                  setState(() {
                    form.cuisines = cuisineOptions
                        .where((c) => c == cuisine || form.cuisines.contains(c))
                        .toList();
                  });
                }
                _ctrl.saveDraft();
              },
            ),
          ],
        ),
        OnboardingSection(
          title: 'Delivery timings',
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                final opening = LabeledTextField(
                  label: 'Opening time',
                  required: true,
                  controller: _openingCtrl,
                  hint: 'Select time',
                  readOnly: true,
                  onTap: () => _pickTime(opening: true),
                  suffixIcon: const Icon(Icons.access_time, size: 18),
                );
                final closing = LabeledTextField(
                  label: 'Closing time',
                  required: true,
                  controller: _closingCtrl,
                  hint: 'Select time',
                  readOnly: true,
                  onTap: () => _pickTime(opening: false),
                  suffixIcon: const Icon(Icons.access_time, size: 18),
                );
                // Side by side the "09:00 AM" value was cut off on 320dp phones
                // / large fonts; stack the two fields there instead.
                final fieldWidth =
                    60 + MediaQuery.textScalerOf(context).scale(64);
                if (constraints.maxWidth < fieldWidth * 2 + 12) {
                  return Column(
                    children: [opening, const SizedBox(height: 16), closing],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: opening),
                    const SizedBox(width: 12),
                    Expanded(child: closing),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            LabeledTextField(
              label: 'Estimated delivery time',
              required: true,
              controller: _eta,
              hint: 'e.g., 25-30 mins (minimum 10 mins)',
              onChanged: (v) {
                form.estimatedDeliveryTime = v;
                _ctrl.saveDraft();
              },
            ),
            const SizedBox(height: 16),
            const OnboardingLabel('Open days', required: true),
            Row(
              children: _days.map((day) {
                final selected = form.openDays.contains(day);
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          if (selected) {
                            form.openDays.remove(day);
                          } else {
                            // Keep Mon..Sun order in the submitted CSV.
                            form.openDays = _days
                                .where(
                                  (d) => d == day || form.openDays.contains(d),
                                )
                                .toList();
                          }
                        });
                        _ctrl.saveDraft();
                      },
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: selected ? AppColors.primary : Colors.white,
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : Colors.black12,
                            ),
                          ),
                          child: Text(
                            day[0],
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: selected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ],
    );
  }
}
