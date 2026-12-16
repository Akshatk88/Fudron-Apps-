import 'package:food_user_application/src/presentation/common_widgets/app_bottom_sheet.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../core/utils/name_input_formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../di/auth_providers.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../address/viewmodels/address_viewmodel.dart';
import '../../navigation/route_names.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _emailController;

  /// Null until the account has one or the user picks one — never a seeded demo
  /// date, which would otherwise be saved to the real profile.
  DateTime? _selectedDob;

  File? _pickedImageFile;
  String? _selectedAvatarUrl;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authViewModelProvider).value;
    _nameController = TextEditingController(text: user?.name ?? '');
    _phoneController = TextEditingController(text: user?.phone ?? '');
    _emailController = TextEditingController(text: user?.email ?? '');
    _selectedAvatarUrl = user?.avatarUrl;
    _selectedDob = _parseDob(user?.dateOfBirth);
  }

  /// Reads the stored date of birth: ISO from the API, or the "16 January 2001"
  /// form this screen saves.
  DateTime? _parseDob(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    final iso = DateTime.tryParse(value);
    if (iso != null) return DateTime(iso.year, iso.month, iso.day);
    final parts = value.split(RegExp(r'\s+'));
    if (parts.length == 3) {
      final day = int.tryParse(parts[0]);
      final month = _months.indexWhere(
        (m) => m.toLowerCase() == parts[1].toLowerCase(),
      );
      final year = int.tryParse(parts[2]);
      if (day != null && month >= 0 && year != null) {
        return DateTime(year, month + 1, day);
      }
    }
    return null;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      if (image != null) {
        Haptics.success();
        setState(() {
          _pickedImageFile = File(image.path);
          _selectedAvatarUrl = image.path;
        });
        if (mounted) {
          AppSnackbar.success(
            context,
            context.l10n.editProfilePhotoSelected,
            duration: const Duration(seconds: 2),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        AppSnackbar.error(context, context.l10n.editProfileCameraError('$e'));
      }
    }
  }

  void _changeProfilePhoto() {
    Haptics.light();
    showAppBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final textColor = isDark
            ? AppColors.textPrimaryDark
            : AppColors.textPrimaryLight;

        return Container(
          padding: EdgeInsets.fromLTRB(20.w, 20.h, 20.w, 24.h),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
          ),
          // The tiles plus the header can outgrow a short phone's sheet at
          // large text, so the content scrolls.
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40.w,
                  height: 4.h,
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.borderDark
                        : const Color(0xFFDDDDDD),
                    borderRadius: BorderRadius.circular(2.r),
                  ),
                ),
                SizedBox(height: 16.h),
                Text(
                  context.l10n.editProfileChangePhotoTitle,
                  style: TextStyle(
                    fontSize: 17.sp,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
                SizedBox(height: 16.h),
                ListTile(
                  leading: Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTintStrong,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.photo_camera_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(context.l10n.editProfileTakePhoto),
                  subtitle: Text(context.l10n.editProfileTakePhotoSubtitle),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Container(
                    padding: EdgeInsets.all(8.r),
                    decoration: BoxDecoration(
                      color: AppColors.primaryTintStrong,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.photo_library_rounded,
                      color: AppColors.primary,
                    ),
                  ),
                  title: Text(context.l10n.editProfileChooseGallery),
                  subtitle: Text(context.l10n.editProfileChooseGallerySubtitle),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _editNameDialog() => _editFieldDialog(
    title: context.l10n.editProfileEditNameTitle,
    label: context.l10n.editProfileFullName,
    hint: context.l10n.editProfileNameHint,
    buttonText: context.l10n.editProfileUpdateName,
    controller: _nameController,
    validate: Validators.name,
    formatters: nameInputFormatters,
  );

  void _editEmailDialog() => _editFieldDialog(
    title: context.l10n.editProfileEditEmailTitle,
    label: context.l10n.editProfileEmailAddress,
    hint: 'name@example.com',
    buttonText: context.l10n.editProfileUpdateEmail,
    controller: _emailController,
    keyboardType: TextInputType.emailAddress,
    validate: Validators.email,
  );

  void _editPhoneDialog() => _editFieldDialog(
    title: context.l10n.editProfileEditPhoneTitle,
    label: context.l10n.editProfileMobileNumber,
    hint: context.l10n.editProfilePhoneHint,
    buttonText: context.l10n.editProfileUpdatePhone,
    controller: _phoneController,
    keyboardType: TextInputType.phone,
    formatters: [
      FilteringTextInputFormatter.digitsOnly,
      LengthLimitingTextInputFormatter(10),
    ],
    validate: Validators.phone,
  );

  /// One sheet for all three editable profile fields.
  void _editFieldDialog({
    required String title,
    required String label,
    required String hint,
    required String buttonText,
    required TextEditingController controller,
    required String? Function(String) validate,
    TextInputType? keyboardType,
    List<TextInputFormatter>? formatters,
  }) {
    Haptics.light();
    final tempController = TextEditingController(text: controller.text);
    showAppBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        String? error;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            void submit() {
              Haptics.light();
              final value = tempController.text.trim();
              final message = validate(value);
              if (message != null) {
                setSheetState(() => error = message);
                return;
              }
              setState(() => controller.text = value);
              Navigator.pop(ctx);
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Container(
                padding: EdgeInsets.all(20.r),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(24.r),
                  ),
                ),
                // Scrolls when the keyboard leaves little room on short phones.
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 14.h),
                      TextField(
                        controller: tempController,
                        keyboardType: keyboardType,
                        inputFormatters: formatters,
                        autofocus: true,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => submit(),
                        decoration: InputDecoration(
                          labelText: label,
                          hintText: hint,
                          errorText: error,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12.r),
                          ),
                        ),
                        onChanged: (_) {
                          if (error != null) setSheetState(() => error = null);
                        },
                      ),
                      SizedBox(height: 18.h),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: double.infinity,
                          minHeight: 46.h,
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            minimumSize: Size(0, 46.h),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                          ),
                          onPressed: submit,
                          child: Text(
                            buttonText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _selectDateOfBirth() async {
    Haptics.light();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDob ?? DateTime(DateTime.now().year - 20),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDob = picked);
    }
  }

  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// For display only, e.g. "16 January 2001".
  String _formatDate(DateTime dt) {
    return DateFormat('d MMMM y', context.l10n.localeName).format(dt);
  }

  /// What the API accepts: `YYYY-MM-DD`.
  String _apiDate(DateTime dt) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${dt.year.toString().padLeft(4, '0')}-${two(dt.month)}-${two(dt.day)}';
  }

  Future<void> _saveChanges() async {
    Haptics.success();

    final invalid =
        Validators.name(_nameController.text) ??
        Validators.phone(_phoneController.text) ??
        Validators.email(_emailController.text);
    if (invalid != null) {
      AppSnackbar.error(context, invalid);
      return;
    }

    // A picked image has to be UPLOADED before it can be saved.
    String? avatarUrlToSave = _selectedAvatarUrl;
    if (_pickedImageFile != null) {
      try {
        avatarUrlToSave = await ref
            .read(authRemoteDataSourceProvider)
            .uploadProfileImage(_pickedImageFile!.path);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.l10n.editProfileUploadPhotoError('$e')),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final notifier = ref.read(authViewModelProvider.notifier);
    final saved = await notifier.updateProfile(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phone: _phoneController.text.trim(),
      avatarUrl: avatarUrlToSave,
      dateOfBirth: _selectedDob == null ? null : _apiDate(_selectedDob!),
    );

    if (!mounted) return;
    if (!saved) {
      AppSnackbar.error(
        context,
        notifier.lastError ?? context.l10n.editProfileSaveError,
      );
      return;
    }

    AppSnackbar.success(
      context,
      context.l10n.editProfileSaveSuccess,
      duration: const Duration(seconds: 2),
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backgroundColor = isDark
        ? AppColors.backgroundDark
        : const Color(0xFFF9FAFB);
    final cardBg = isDark ? AppColors.surfaceDark : Colors.white;
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimaryLight;
    final secondaryTextColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final addresses = ref.watch(addressViewModelProvider);
    // The user's default saved address (else the first); never a demo one.
    final defaultAddress = addresses.isEmpty
        ? null
        : addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => addresses.first,
          );
    final homeAddressText =
        defaultAddress?.fullAddress ?? context.l10n.editProfileNotAdded;
    final user = ref.watch(authViewModelProvider).value;
    final phoneVerified =
        (user?.isVerified ?? false) &&
        _phoneController.text.isNotEmpty &&
        _phoneController.text == (user?.phone ?? '');

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: cardBg,
        elevation: 0,
        scrolledUnderElevation: 1,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(Icons.chevron_left_rounded, size: 28.sp, color: textColor),
          onPressed: () {
            Haptics.light();
            Navigator.of(context).pop();
          },
        ),
        title: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              context.l10n.editProfile,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              context.l10n.editProfileSubtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: secondaryTextColor,
                fontSize: 11.5.sp,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1.
              Center(
                child: Column(
                  children: [
                    Stack(
                      children: [
                        Container(
                          width: 96.r,
                          height: 96.r,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.primaryTintStrong,
                            border: Border.all(
                              color: AppColors.primarySoft,
                              width: 2,
                            ),
                          ),
                          child: ClipOval(
                            child: _pickedImageFile != null
                                ? Image.file(
                                    _pickedImageFile!,
                                    fit: BoxFit.cover,
                                  )
                                : (_selectedAvatarUrl != null &&
                                          _selectedAvatarUrl!.startsWith('/')
                                      ? Image.file(
                                          File(_selectedAvatarUrl!),
                                          fit: BoxFit.cover,
                                        )
                                      : (_selectedAvatarUrl?.startsWith(
                                              'http',
                                            ) ??
                                            false)
                                      ? Image.network(
                                          _selectedAvatarUrl!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Icon(
                                            Icons.person_rounded,
                                            size: 54.sp,
                                            color: AppColors.primary,
                                          ),
                                        )
                                      : Image.asset(
                                          'assets/images/user_avatar_3d.png',
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (context, error, stackTrace) =>
                                                  Icon(
                                                    Icons.person_rounded,
                                                    size: 54.sp,
                                                    color: AppColors.primary,
                                                  ),
                                        )),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: _changeProfilePhoto,
                            child: Container(
                              padding: EdgeInsets.all(7.r),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                    offset: Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 15.sp,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 10.h),
                    GestureDetector(
                      onTap: _changeProfilePhoto,
                      child: Text(
                        context.l10n.editProfileChangePhoto,
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      context.l10n.editProfilePhotoFormats,
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20.h),

              // 2.
              _buildSectionTitle(
                context.l10n.editProfilePersonalInfo,
                textColor,
              ),
              SizedBox(height: 8.h),
              Container(
                decoration: _cardDecoration(isDark),
                child: Column(
                  children: [
                    // Full Name (Editable)
                    _buildEditableRow(
                      icon: Icons.person_outline_rounded,
                      label: context.l10n.editProfileFullName,
                      value: _nameController.text.isEmpty
                          ? context.l10n.editProfileNotAdded
                          : _nameController.text,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isDark: isDark,
                      actionWidget: Icon(
                        Icons.edit_outlined,
                        size: 18.sp,
                        color: secondaryTextColor,
                      ),
                      onTap: _editNameDialog,
                    ),
                    _buildDivider(isDark),

                    // Mobile Number (Editable)
                    _buildEditableRow(
                      icon: Icons.phone_in_talk_rounded,
                      label: context.l10n.editProfileMobileNumber,
                      value: _phoneController.text.isEmpty
                          ? context.l10n.editProfileNotAdded
                          : _phoneController.text,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isDark: isDark,
                      actionWidget: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (phoneVerified) ...[
                            _buildVerifiedBadge(),
                            SizedBox(width: 6.w),
                          ],
                          Icon(
                            Icons.edit_outlined,
                            size: 16.sp,
                            color: secondaryTextColor,
                          ),
                        ],
                      ),
                      onTap: _editPhoneDialog,
                    ),
                    _buildDivider(isDark),

                    // Email Address (Editable!)
                    _buildEditableRow(
                      icon: Icons.mail_outline_rounded,
                      label: context.l10n.editProfileEmailAddress,
                      value: _emailController.text.isEmpty
                          ? context.l10n.editProfileNotAdded
                          : _emailController.text,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isDark: isDark,
                      // No email-verification status exists on the user model,
                      // so no "Verified" badge is claimed here.
                      actionWidget: Icon(
                        Icons.edit_outlined,
                        size: 16.sp,
                        color: secondaryTextColor,
                      ),
                      onTap: _editEmailDialog,
                    ),
                    _buildDivider(isDark),

                    // Date of Birth (Editable via DatePicker)
                    _buildEditableRow(
                      icon: Icons.calendar_today_outlined,
                      label: context.l10n.editProfileDateOfBirth,
                      value: _selectedDob == null
                          ? context.l10n.editProfileNotAdded
                          : _formatDate(_selectedDob!),
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isDark: isDark,
                      actionWidget: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 20.sp,
                        color: secondaryTextColor,
                      ),
                      onTap: _selectDateOfBirth,
                    ),
                  ],
                ),
              ),

              SizedBox(height: 20.h),

              // 3.
              _buildSectionTitle(context.l10n.editProfileAddress, textColor),
              SizedBox(height: 8.h),
              Container(
                decoration: _cardDecoration(isDark),
                child: Column(
                  children: [
                    // Home Address
                    _buildEditableRow(
                      icon: Icons.location_on_outlined,
                      label: context.l10n.editProfileHomeAddress,
                      value: homeAddressText,
                      valueMaxLines: 2,
                      textColor: textColor,
                      secondaryTextColor: secondaryTextColor,
                      isDark: isDark,
                      actionWidget: Icon(
                        Icons.chevron_right_rounded,
                        size: 20.sp,
                        color: isDark
                            ? AppColors.borderDark
                            : const Color(0xFFCCCCCC),
                      ),
                      onTap: () {
                        Haptics.light();
                        context.push(RouteNames.addAddress);
                      },
                    ),
                    _buildDivider(isDark),

                    // Add Work Address
                    InkWell(
                      onTap: () {
                        Haptics.light();
                        context.push(RouteNames.addAddress);
                      },
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(16.r),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14.w,
                          vertical: 12.h,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: EdgeInsets.all(8.r),
                              decoration: BoxDecoration(
                                color: AppColors.primaryTint,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.map_outlined,
                                color: AppColors.primary,
                                size: 18.sp,
                              ),
                            ),
                            SizedBox(width: 12.w),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.editProfileAddWorkAddress,
                                    style: TextStyle(
                                      fontSize: 13.5.sp,
                                      fontWeight: FontWeight.bold,
                                      color: textColor,
                                    ),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text(
                                    context
                                        .l10n
                                        .editProfileAddWorkAddressSubtitle,
                                    style: TextStyle(
                                      fontSize: 11.sp,
                                      color: secondaryTextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 20.sp,
                              color: isDark
                                  ? AppColors.borderDark
                                  : const Color(0xFFCCCCCC),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // 4.
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 48.h,
                ),
                child: ElevatedButton(
                  onPressed: _saveChanges,
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size(0, 48.h),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24.r),
                    ),
                  ),
                  child: Text(
                    context.l10n.editProfileSaveChanges,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SizedBox(height: 16.h),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, Color textColor) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 14.sp,
        fontWeight: FontWeight.bold,
        color: textColor,
      ),
    );
  }

  BoxDecoration _cardDecoration(bool isDark) {
    return BoxDecoration(
      color: isDark ? AppColors.surfaceDark : Colors.white,
      borderRadius: BorderRadius.circular(16.r),
      border: Border.all(
        color: isDark ? AppColors.borderDark : const Color(0xFFEEEEEE),
        width: 1,
      ),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.03),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ],
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      indent: 14.w,
      endIndent: 14.w,
      color: isDark ? AppColors.borderDark : const Color(0xFFF2F2F2),
    );
  }

  Widget _buildVerifiedBadge() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
      decoration: BoxDecoration(
        color: const Color(0xFFDCFCE7),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: const Color(0xFF16A34A),
            size: 11.sp,
          ),
          SizedBox(width: 4.w),
          Text(
            context.l10n.editProfileVerified,
            style: TextStyle(
              fontSize: 10.5.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF16A34A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditableRow({
    required IconData icon,
    required String label,
    required String value,
    required Color textColor,
    required Color secondaryTextColor,
    required bool isDark,
    Widget? actionWidget,
    VoidCallback? onTap,
    int valueMaxLines = 1,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8.r),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.primary, size: 18.sp),
            ),
            SizedBox(width: 12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11.sp,
                      color: secondaryTextColor,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                    maxLines: valueMaxLines,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (actionWidget != null) ...[SizedBox(width: 8.w), actionWidget],
          ],
        ),
      ),
    );
  }
}
