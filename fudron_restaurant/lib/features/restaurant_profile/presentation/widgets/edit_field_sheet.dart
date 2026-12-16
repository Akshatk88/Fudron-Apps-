import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/features/registration/presentation/widgets/chip_multi_select.dart';
import 'package:food_user_application/features/registration/presentation/widgets/image_picker_tile.dart';
import 'package:food_user_application/features/registration/presentation/widgets/labeled_text_field.dart';

enum _EditFieldKind { text, options, image }

class EditFieldSpec {
  /// A text field.
  const EditFieldSpec({
    required this.key,
    required this.label,
    required this.initialValue,
    this.keyboardType,
    this.maxLines = 1,
    this.hint,
    this.required = false,
    this.inputFormatters,
    this.validator,
  }) : _kind = _EditFieldKind.text,
       options = const [],
       initialSelection = const [],
       maxSelected = 1;

  /// Pick up to [maxSelected] of [options].
  const EditFieldSpec.options({
    required this.key,
    required this.label,
    required this.options,
    required this.initialSelection,
    this.maxSelected = 1,
    this.required = false,
  }) : _kind = _EditFieldKind.options,
       initialValue = '',
       keyboardType = null,
       maxLines = 1,
       hint = null,
       inputFormatters = null,
       validator = null;

  /// An image; [initialValue] is the saved URL.
  const EditFieldSpec.image({
    required this.key,
    required this.label,
    required this.initialValue,
  }) : _kind = _EditFieldKind.image,
       options = const [],
       initialSelection = const [],
       maxSelected = 1,
       required = false,
       keyboardType = null,
       maxLines = 1,
       hint = null,
       inputFormatters = null,
       validator = null;

  final _EditFieldKind _kind;
  final String key;
  final String label;
  final String initialValue;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? hint;
  final bool required;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String value)? validator;
  final List<String> options;
  final List<String> initialSelection;
  final int maxSelected;
}

/// A generic bottom-sheet edit form shared by Outlet Info's per-card "Edit"
/// links.
Future<void> showEditFieldSheet({
  required BuildContext context,
  required String title,
  required List<EditFieldSpec> fields,
  required Future<void> Function(Map<String, dynamic> changed) onSave,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) =>
        _EditFieldSheetBody(title: title, fields: fields, onSave: onSave),
  );
}

/// Error box shown inside an edit sheet.
class SheetErrorText extends StatelessWidget {
  const SheetErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.error,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _EditFieldSheetBody extends StatefulWidget {
  const _EditFieldSheetBody({
    required this.title,
    required this.fields,
    required this.onSave,
  });

  final String title;
  final List<EditFieldSpec> fields;
  final Future<void> Function(Map<String, dynamic> changed) onSave;

  @override
  State<_EditFieldSheetBody> createState() => _EditFieldSheetBodyState();
}

class _EditFieldSheetBodyState extends State<_EditFieldSheetBody> {
  late final _controllers = {
    for (final field in widget.fields)
      if (field._kind == _EditFieldKind.text)
        field.key: TextEditingController(text: field.initialValue),
  };
  late final _selections = {
    for (final field in widget.fields)
      if (field._kind == _EditFieldKind.options)
        field.key: [...field.initialSelection],
  };
  final _images = <String, XFile>{};

  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _toggle(EditFieldSpec field, String option) {
    final selected = _selections[field.key]!;
    setState(() {
      _error = null;
      if (field.maxSelected == 1) {
        selected
          ..clear()
          ..add(option);
      } else if (selected.contains(option)) {
        selected.remove(option);
      } else if (selected.length >= field.maxSelected) {
        _error = 'You can select up to ${field.maxSelected}';
      } else {
        selected.add(option);
      }
    });
  }

  Future<void> _pickImage(EditFieldSpec field) async {
    final file = await pickImageWithSourceSheet(context);
    if (file != null && mounted) setState(() => _images[field.key] = file);
  }

  void _showError(String message) => setState(() => _error = message);

  Future<void> _save() async {
    if (_isSaving) return;
    final changed = <String, dynamic>{};
    for (final field in widget.fields) {
      switch (field._kind) {
        case _EditFieldKind.text:
          final value = _controllers[field.key]!.text.trim();
          if (value == field.initialValue.trim()) continue;
          final error = value.isEmpty
              ? (field.required ? '${field.label} is required' : null)
              : field.validator?.call(value);
          if (error != null) return _showError(error);
          changed[field.key] = value;
        case _EditFieldKind.options:
          final value = _selections[field.key]!;
          if (listEquals(value, field.initialSelection)) continue;
          if (value.isEmpty && field.required) {
            return _showError('${field.label} is required');
          }
          changed[field.key] = field.maxSelected == 1
              ? value.join()
              : [...value];
        case _EditFieldKind.image:
          final file = _images[field.key];
          if (file != null) changed[field.key] = file;
      }
    }
    if (changed.isEmpty) {
      return _showError('You have not changed anything yet.');
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onSave(changed);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = apiErrorMessage(e, 'Something went wrong. Please try again.');
      });
    }
  }

  Widget _buildField(EditFieldSpec field) {
    switch (field._kind) {
      case _EditFieldKind.text:
        return LabeledTextField(
          label: field.label,
          controller: _controllers[field.key]!,
          keyboardType: field.keyboardType,
          maxLines: field.maxLines,
          hint: field.hint,
          required: field.required,
          inputFormatters: field.inputFormatters,
        );
      case _EditFieldKind.options:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              field.maxSelected == 1
                  ? field.label
                  : '${field.label} (up to ${field.maxSelected})',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            ChipMultiSelect(
              options: field.options,
              selected: _selections[field.key]!,
              onToggle: (option) => _toggle(field, option),
            ),
          ],
        );
      case _EditFieldKind.image:
        return ImagePickerTile(
          label: field.label,
          image: _images[field.key],
          existingUrl: field.initialValue,
          canRemoveExisting: false,
          onPick: () => _pickImage(field),
          onRemove: () => setState(() => _images.remove(field.key)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        constraints: BoxConstraints(maxHeight: sheetMaxHeight(context)),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom: 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.black87,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final field in widget.fields) ...[
                _buildField(field),
                const SizedBox(height: 16),
              ],
              const SizedBox(height: 8),
              if (_error != null) SheetErrorText(_error!),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: AppColors.primary.withValues(
                      alpha: 0.5,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Save',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
