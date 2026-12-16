import 'package:flutter/material.dart';
import '../../../core/utils/name_input_formatters.dart';
import '../../../core/utils/validators.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../viewmodels/auth_viewmodel.dart';

/// Final onboarding step, shown only for accounts the backend flagged as new.
class ProfileSetupScreen extends ConsumerStatefulWidget {
  final String redirectTo;

  /// What the user already typed on the sign-up screen, so a fallback to this
  /// screen (failed save) never makes them type it again.
  final String initialName;
  final String initialEmail;

  const ProfileSetupScreen({
    super.key,
    required this.redirectTo,
    this.initialName = '',
    this.initialEmail = '',
  });

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  late final _nameController = TextEditingController(text: widget.initialName);
  late final _emailController = TextEditingController(
    text: widget.initialEmail,
  );
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();

  bool _isSaving = false;
  String? _nameError;
  String? _emailError;

  Color get _orange => AppColors.primary;

  @override
  void initState() {
    super.initState();
    // The field borders are drawn from hasFocus, so repaint when focus moves.
    _nameFocus.addListener(_onFocusChanged);
    _emailFocus.addListener(_onFocusChanged);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _nameFocus.requestFocus(),
    );
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  bool _validate() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();

    setState(() {
      _nameError = Validators.name(name);
      _emailError = Validators.email(email);
    });

    return _nameError == null && _emailError == null;
  }

  Future<void> _save() async {
    Haptics.light();
    if (!_validate()) {
      Haptics.error();
      return;
    }

    setState(() => _isSaving = true);
    final notifier = ref.read(authViewModelProvider.notifier);
    final email = _emailController.text.trim();

    final ok = await notifier.updateProfile(
      name: _nameController.text.trim(),
      email: email.isEmpty ? null : email,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!ok) {
      Haptics.error();
      AppSnackbar.error(
        context,
        notifier.lastError ?? context.l10n.authCouldNotSaveDetails,
      );
      return;
    }

    Haptics.success();
    context.go(widget.redirectTo);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF1E1E1E);
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : const Color(0xFF757575);
    final bg = isDark ? AppColors.backgroundDark : const Color(0xFFFAF9F6);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Step 3 of 3 — phone, OTP, then this.
              Row(
                children: List.generate(3, (i) {
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i == 2 ? 0 : 6),
                      decoration: BoxDecoration(
                        color: _orange,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 28),

              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _orange.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.person_rounded, color: _orange, size: 32),
              ),
              const SizedBox(height: 20),

              Text(
                context.l10n.authAlmostThere,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.l10n.authTellUsName,
                style: TextStyle(fontSize: 14, color: secondary, height: 1.35),
              ),
              const SizedBox(height: 28),

              _field(
                controller: _nameController,
                focusNode: _nameFocus,
                label: context.l10n.authFullName,
                hint: context.l10n.authFullNameHint,
                icon: Icons.person_outline_rounded,
                error: _nameError,
                isDark: isDark,
                textColor: textColor,
                secondary: secondary,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _emailFocus.requestFocus(),
                formatters: nameInputFormatters,
              ),
              const SizedBox(height: 16),

              _field(
                controller: _emailController,
                focusNode: _emailFocus,
                label: context.l10n.authEmail,
                hint: context.l10n.authEmailHint,
                icon: Icons.mail_outline_rounded,
                error: _emailError,
                isDark: isDark,
                textColor: textColor,
                secondary: secondary,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _save(),
                formatters: [LengthLimitingTextInputFormatter(200)],
              ),
              const SizedBox(height: 32),

              ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: double.infinity,
                  minHeight: 54,
                ),
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _orange,
                    disabledBackgroundColor: _orange.withValues(alpha: 0.5),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isSaving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          context.l10n.continueLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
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

  Widget _field({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required IconData icon,
    required String? error,
    required bool isDark,
    required Color textColor,
    required Color secondary,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    List<TextInputFormatter>? formatters,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        // The only border on the field.
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: error != null
                  ? const Color(0xFFE53935)
                  : (focusNode.hasFocus
                        ? _orange
                        : (isDark
                              ? AppColors.borderDark
                              : const Color(0xFFE5E7EB))),
              width: focusNode.hasFocus && error == null ? 1.6 : 1.2,
            ),
            boxShadow: focusNode.hasFocus && error == null
                ? [
                    BoxShadow(
                      color: _orange.withValues(alpha: 0.12),
                      blurRadius: 12,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : const [],
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            onSubmitted: onSubmitted,
            inputFormatters: formatters,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
            decoration: InputDecoration(
              // The app theme gives every TextField a filled, outlined style.
              filled: false,
              fillColor: Colors.transparent,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              disabledBorder: InputBorder.none,
              errorBorder: InputBorder.none,
              focusedErrorBorder: InputBorder.none,
              hintText: hint,
              hintStyle: TextStyle(
                fontSize: 14,
                color: secondary,
                fontWeight: FontWeight.w400,
              ),
              prefixIcon: Icon(icon, color: _orange, size: 20),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 16,
              ),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              error,
              style: const TextStyle(fontSize: 12, color: Color(0xFFE53935)),
            ),
          ),
      ],
    );
  }
}
