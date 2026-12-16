import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/features/advertisements/data/advertisement_repository.dart';
import 'package:food_user_application/features/advertisements/domain/advertisement_model.dart';
import 'package:food_user_application/features/advertisements/presentation/controllers/advertisement_controller.dart';
import 'package:food_user_application/features/registration/presentation/widgets/image_picker_tile.dart';

/// Web NewAdvertisementPage's limit (the server's multer limit is higher).
const _maxImageBytes = 25 * 1024 * 1024;

final _ymd = DateFormat('yyyy-MM-dd');

/// New ad, or edit of [existing] (web New/EditAdvertisementPage).
class AdvertisementFormScreen extends ConsumerStatefulWidget {
  const AdvertisementFormScreen({super.key, this.existing, this.adId});

  final AdvertisementModel? existing;

  /// Set for an edit opened without [existing] (deep link): loaded first.
  final String? adId;

  @override
  ConsumerState<AdvertisementFormScreen> createState() =>
      _AdvertisementFormScreenState();
}

class _AdvertisementFormScreenState
    extends ConsumerState<AdvertisementFormScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  String _adsType = adsTypeOptions.first;
  DateTime? _start;
  DateTime? _end;
  XFile? _image;
  String _existingImageUrl = '';
  AdvertisementModel? _editing;
  bool _loading = false;
  bool _saving = false;

  bool get _isEdit => _editing != null || widget.adId != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _fill(existing);
    } else if (widget.adId != null) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    try {
      final ad = await ref
          .read(advertisementRepositoryProvider)
          .get(widget.adId!);
      if (!mounted) return;
      setState(() {
        _fill(ad);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      _error(apiErrorMessage(e, 'Failed to load the advertisement.'));
    }
  }

  void _fill(AdvertisementModel ad) {
    _editing = ad;
    _title.text = ad.title;
    _description.text = ad.description;
    // A legacy "Video Promotion" ad must be switched to an image type.
    _adsType = adsTypeOptions.contains(ad.adsType)
        ? ad.adsType
        : adsTypeOptions.first;
    _start = DateTime.tryParse(ad.validityStartDay);
    _end = DateTime.tryParse(ad.validityEndDay);
    _existingImageUrl = ad.imageUrl;
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _error(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppColors.error),
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final today = DateUtils.dateOnly(DateTime.now());
    // New ads can't start in the past; an edit keeps its original start (the
    // server allows a past start on update).
    var first = today;
    if (isStart && _isEdit && _start != null && _start!.isBefore(today)) {
      first = _start!;
    }
    if (!isStart) {
      first = _start != null && _start!.isAfter(today) ? _start! : today;
    }
    var initial = isStart
        ? (_start ?? today)
        : (_end ?? first.add(const Duration(days: 7)));
    if (initial.isBefore(first)) initial = first;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(today.year + 3),
    );
    if (picked == null || !mounted) return;
    setState(() {
      if (isStart) {
        _start = picked;
        if (_end != null && _end!.isBefore(picked)) _end = null;
      } else {
        _end = picked;
      }
    });
  }

  Future<void> _pickImage() async {
    final file = await pickImageWithSourceSheet(context);
    if (file == null || !mounted) return;
    if (await file.length() > _maxImageBytes) {
      if (mounted) _error('Image size too large. Max 25MB allowed.');
      return;
    }
    setState(() => _image = file);
  }

  Future<void> _submit() async {
    final title = _title.text.trim();
    final description = _description.text.trim();
    final today = DateUtils.dateOnly(DateTime.now());
    if (title.isEmpty) return _error('Title is required');
    // Optional on the server; required by the web form.
    if (description.isEmpty) return _error('Description is required');
    if (_start == null || _end == null) {
      return _error('Start Date and End Date are required');
    }
    if (!_isEdit && _start!.isBefore(today)) {
      return _error('Start date cannot be in the past');
    }
    if (_end!.isBefore(_start!)) {
      return _error('End date must be on or after start date');
    }
    // The admin can't approve an ad whose validity already ended.
    if (_end!.isBefore(today)) {
      return _error('End date cannot be in the past');
    }
    if (_image == null && _existingImageUrl.isEmpty) {
      return _error('Please upload an image for this advertisement type');
    }

    setState(() => _saving = true);
    try {
      final repo = ref.read(advertisementRepositoryProvider);
      final editing = _editing;
      if (editing == null) {
        await repo.create(
          title: title,
          description: description,
          adsType: _adsType,
          startDay: _ymd.format(_start!),
          endDay: _ymd.format(_end!),
          image: _image!,
        );
      } else {
        await repo.update(
          editing.id,
          title: title,
          description: description,
          adsType: _adsType,
          startDay: _ymd.format(_start!),
          endDay: _ymd.format(_end!),
          image: _image,
        );
      }
      ref.read(advertisementControllerProvider.notifier).refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            editing == null
                ? 'Advertisement created and sent for approval'
                : 'Advertisement updated and sent for approval',
          ),
        ),
      );
      context.pop(true);
    } catch (e) {
      if (mounted) {
        _error(apiErrorMessage(e, 'Failed to save the advertisement.'));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final hPad =
        ((MediaQuery.sizeOf(context).width - Breakpoints.formMaxWidth) / 2)
            .clamp(16.0, double.infinity);
    final dateLabel = DateFormat('d MMM yyyy');
    final wasLive =
        _editing != null &&
        (_editing!.lifecycleStatus == 'Approved' ||
            _editing!.lifecycleStatus == 'Paused');

    InputDecoration deco(String label, {String? hint}) => InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      // The theme's pill-shaped borderless defaults would otherwise win for the
      // enabled/focused states and hide this outline.
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.black26),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
    );

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: Theme.of(context).colorScheme.onSurface,
          ),
          onPressed: () {
            if (context.canPop()) context.pop();
          },
        ),
        title: Text(
          _isEdit ? 'Edit advertisement' : 'New advertisement',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.symmetric(
                horizontal: hPad,
              ).copyWith(top: 8, bottom: 32),
              children: [
                if (wasLive)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: StatusColors.pendingBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: StatusColors.pendingBorder),
                    ),
                    child: const Text(
                      'Saving changes sends this ad back for admin approval. '
                      'It stops running until it is approved again.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: StatusColors.pending,
                      ),
                    ),
                  ),
                TextField(
                  controller: _title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: deco('Title'),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _description,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: deco('Description'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _adsType,
                  isExpanded: true,
                  decoration: deco('Ad type'),
                  items: [
                    for (final t in adsTypeOptions)
                      DropdownMenuItem(value: t, child: Text(t)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _adsType = v);
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      // Half-width buttons on 360dp: slimmer side padding and a
                      // scale-down label keep "12 Dec 2026" on one line.
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 14,
                          ),
                        ),
                        onPressed: () => _pickDate(isStart: true),
                        icon: const Icon(Icons.event, size: 18),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _start == null
                                ? 'Start date'
                                : dateLabel.format(_start!),
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 14,
                          ),
                        ),
                        onPressed: () => _pickDate(isStart: false),
                        icon: const Icon(Icons.event_available, size: 18),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _end == null ? 'End date' : dateLabel.format(_end!),
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'The ad runs on these days (India time). Charges, if '
                  'any, start after admin approval.',
                  style: TextStyle(fontSize: 11.5, color: secondary),
                ),
                const SizedBox(height: 20),
                Text(
                  'Ad image',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _pickImage,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: Container(
                        color: Colors.grey.withValues(alpha: 0.12),
                        child: _image != null
                            ? (kIsWeb
                                  ? Image.network(
                                      _image!.path,
                                      fit: BoxFit.cover,
                                    )
                                  : Image.file(
                                      File(_image!.path),
                                      fit: BoxFit.cover,
                                    ))
                            : _existingImageUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: _existingImageUrl,
                                fit: BoxFit.cover,
                              )
                            : Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 36,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Tap to add an image',
                                    style: TextStyle(color: secondary),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
                if (_image != null || _existingImageUrl.isNotEmpty)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _pickImage,
                      child: const Text('Change image'),
                    ),
                  ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEdit
                                ? 'Save & send for approval'
                                : 'Submit for approval',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ],
            ),
    );
  }
}
