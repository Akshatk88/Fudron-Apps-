import 'package:food_user_application/src/presentation/common_widgets/app_bottom_sheet.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/haptics.dart';
import '../navigation/route_names.dart';
import '../branding/app_colors.dart';
import '../common_widgets/app_snackbar.dart';
import '../../data/models/user_model.dart';
import '../auth/viewmodels/auth_viewmodel.dart';
import '../address/viewmodels/address_viewmodel.dart';
import '../coupons/viewmodels/coupons_viewmodel.dart';
import '../orders/viewmodels/orders_viewmodel.dart';
import '../referral/viewmodels/referral_viewmodel.dart';
import '../wallet/viewmodels/wallet_viewmodel.dart';
import '../wallet/viewmodels/pay_later_viewmodel.dart';
import '../branding/locale_provider.dart';
import '../../../generated/l10n/app_localizations.dart';
import '../../core/utils/localizations.dart';
import '../branding/theme_color_provider.dart';
import '../branding/theme_provider.dart';
import '../home/viewmodels/veg_filter_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  /// Pay Later has no backend support (no /food/user/pay-later routes).
  static const bool _payLaterSupported = false;

  String _getThemeString(ThemeMode mode) {
    if (mode == ThemeMode.light) return 'Light';
    if (mode == ThemeMode.dark) return 'Dark';
    return 'System';
  }

  /// Display name of [mode] in the active language; [_getThemeString] stays the
  /// persisted/compared value.
  String _themeDisplayName(ThemeMode mode) {
    if (mode == ThemeMode.light) return context.l10n.profileScreenThemeLight;
    if (mode == ThemeMode.dark) return context.l10n.profileScreenThemeDark;
    return context.l10n.profileScreenThemeSystem;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final secondaryColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final cardColor = isDark ? AppColors.cardDark : Colors.white;

    final user = ref.watch(authViewModelProvider).value;
    final isLoggedIn = user != null;

    final addresses = ref.watch(addressViewModelProvider);
    final coupons = ref.watch(couponsViewModelProvider);
    final walletState = isLoggedIn ? ref.watch(walletViewModelProvider) : null;
    final walletBalance = walletState?.wallet.balance ?? 0.0;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            // 1.
            _buildHeader(context, textColor, secondaryColor, isLoggedIn),

            const SizedBox(height: 20),

            // 2.
            if (isLoggedIn)
              _buildUserProfileCard(user, isDark, textColor, secondaryColor)
            else
              _buildGuestCard(context, isDark, textColor, secondaryColor),

            const SizedBox(height: 16),

            // 3.
            _buildWalletCouponsRow(
              walletBalance,
              coupons.length,
              cardColor,
              isDark,
              textColor,
              secondaryColor,
              isLoggedIn,
            ),

            const SizedBox(height: 16),

            // 3b.
            if (isLoggedIn && _payLaterSupported) ...[
              _buildPayLaterTile(cardColor, isDark, textColor, secondaryColor),
              const SizedBox(height: 16),
            ],

            // 4.
            _buildCartAddressesRow(
              addresses.length,
              cardColor,
              isDark,
              textColor,
              secondaryColor,
              isLoggedIn,
            ),

            const SizedBox(height: 16),

            // 5.
            _buildPreferencesGroupCard(
              cardColor,
              isDark,
              textColor,
              secondaryColor,
              isLoggedIn,
            ),

            const SizedBox(height: 16),

            // 6.
            _buildOrderHistoryCard(
              cardColor,
              isDark,
              textColor,
              secondaryColor,
              isLoggedIn,
            ),

            const SizedBox(height: 16),

            // 7.
            _buildRewardsSharingGroupCard(
              user?.referralCode ?? '',
              cardColor,
              isDark,
              textColor,
              secondaryColor,
            ),

            const SizedBox(height: 16),

            // 8.
            _buildHelpLegalGroupCard(
              cardColor,
              isDark,
              textColor,
              secondaryColor,
            ),

            const SizedBox(height: 20),

            // 9.
            if (isLoggedIn)
              _buildLogoutButton(cardColor, isDark)
            else
              _buildLoginButton(cardColor),

            if (isLoggedIn) ...[
              const SizedBox(height: 12),
              _buildDeleteAccountButton(),
            ],

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  /// Top Profile Header
  Widget _buildHeader(
    BuildContext context,
    Color textColor,
    Color secondaryColor,
    bool isLoggedIn,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppLocalizations.of(context)!.profile,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                isLoggedIn
                    ? AppLocalizations.of(context)!.profileSubtitle
                    : AppLocalizations.of(context)!.loginPromptOrders,
                style: TextStyle(fontSize: 13, color: secondaryColor),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// User Profile Card with Edit Profile action
  Widget _buildUserProfileCard(
    UserModel? user,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    final avatarUrl = user?.avatarUrl;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.primaryTintStrong,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryAlpha(0.25), width: 1),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: AppColors.primaryAlpha(0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    child: avatarUrl == null
                        ? ClipOval(
                            child: Image.asset(
                              'assets/images/user_avatar_3d.png',
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Icon(
                                Icons.person_rounded,
                                color: AppColors.primary,
                                size: 34,
                              ),
                            ),
                          )
                        : ClipOval(
                            child: avatarUrl.startsWith('/')
                                ? Image.file(File(avatarUrl), fit: BoxFit.cover)
                                : (avatarUrl.startsWith('assets/')
                                      ? Image.asset(
                                          avatarUrl,
                                          fit: BoxFit.cover,
                                        )
                                      : Image.network(
                                          avatarUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => Icon(
                                            Icons.person_rounded,
                                            color: AppColors.primary,
                                            size: 34,
                                          ),
                                        )),
                          ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: InkWell(
                      onTap: () {
                        Haptics.light();
                        context.push(RouteNames.editProfile);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.camera_alt,
                          color: Colors.white,
                          size: 12,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (user?.name.trim().isNotEmpty ?? false)
                          ? user!.name.trim()
                          : context.l10n.profileScreenUserFallback,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if ((user?.phone ?? '').isNotEmpty)
                      Text(
                        user!.phone!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: secondaryColor),
                      ),
                    if ((user?.email ?? '').isNotEmpty)
                      Text(
                        user!.email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: secondaryColor),
                      ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 38,
            ),
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 38),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Haptics.light();
                context.push(RouteNames.editProfile);
              },
              icon: Icon(
                Icons.edit_outlined,
                size: 16,
                color: AppColors.primary,
              ),
              label: Text(
                AppLocalizations.of(context)!.editProfile,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Guest Card when logged out
  Widget _buildGuestCard(
    BuildContext context,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.primaryTintStrong,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.primaryAlpha(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.primaryAlpha(0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.primary,
                  size: 30,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.guestUser,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      AppLocalizations.of(context)!.loginPromptDetails,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: secondaryColor,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 44,
            ),
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 44),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: AppColors.primaryButton,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: () {
                Haptics.light();
                context.push(
                  '${RouteNames.login}?from=${Uri.encodeComponent(RouteNames.profile)}',
                );
              },
              child: Text(
                AppLocalizations.of(context)!.loginSignUp,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Wallet & Coupons Row
  Widget _buildWalletCouponsRow(
    double walletBalance,
    int couponCount,
    Color cardColor,
    bool isDark,
    Color textColor,
    Color secondaryColor,
    bool isLoggedIn,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          // Wallet Tile
          Expanded(
            child: InkWell(
              onTap: () {
                Haptics.light();
                _protectedNavigation(RouteNames.wallet, isLoggedIn);
              },
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryAlpha(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppLocalizations.of(context)!.wallet,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        // Scales down instead of wrapping mid-number when the
                        // half-width tile is narrow (320dp phones, large text).
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            isLoggedIn
                                ? '₹${walletBalance.toStringAsFixed(2)}'
                                : AppLocalizations.of(context)!.viewBalance,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: 38,
            color: isDark ? AppColors.borderDark : const Color(0xFFE5E7EB),
          ),
          const SizedBox(width: 12),

          // Coupons Tile
          Expanded(
            child: InkWell(
              onTap: () {
                Haptics.light();
                _showCouponsModal();
              },
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryAlpha(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.local_offer_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Scaled down, not wrapped: on 320dp the half-width
                        // tile broke "Coupons" mid-word.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            AppLocalizations.of(context)!.coupons,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: secondaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            AppLocalizations.of(
                              context,
                            )!.activeCoupons(couponCount),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Pay Later Tile
  Widget _buildPayLaterTile(
    Color cardColor,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    final payLater = ref.watch(payLaterViewModelProvider).account;
    final hasDue = payLater.amountDue > 0;
    final l10n = AppLocalizations.of(context)!;
    final subtitle = !payLater.eligible
        ? l10n.unlocksAfterOrders
        : hasDue
        ? l10n.payLaterDue('₹${payLater.amountDue.toStringAsFixed(0)}')
        : l10n.payLaterAvailable(
            '₹${payLater.availableCredit.toStringAsFixed(0)}',
          );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: InkWell(
        onTap: () {
          Haptics.light();
          context.push(RouteNames.payLater);
        },
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: hasDue
                    ? AppColors.error.withValues(alpha: 0.12)
                    : AppColors.primaryAlpha(0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.credit_score_outlined,
                color: hasDue ? AppColors.error : AppColors.primary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.payLater,
                    style: TextStyle(fontSize: 11.5, color: secondaryColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: hasDue ? AppColors.error : textColor,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.primary,
              size: 16,
            ),
          ],
        ),
      ),
    );
  }

  /// My Cart & Saved Addresses Row
  Widget _buildCartAddressesRow(
    int addressCount,
    Color cardColor,
    bool isDark,
    Color textColor,
    Color secondaryColor,
    bool isLoggedIn,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Row(
        children: [
          // My Cart Tile
          Expanded(
            child: InkWell(
              onTap: () {
                Haptics.light();
                context.go(RouteNames.cart);
              },
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryAlpha(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.shopping_cart_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.l10n.myCart,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.l10n.viewCart,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: 38,
            color: isDark ? AppColors.borderDark : const Color(0xFFE5E7EB),
          ),
          const SizedBox(width: 12),

          // Saved Addresses Tile
          Expanded(
            child: InkWell(
              onTap: () {
                Haptics.light();
                if (isLoggedIn) {
                  _showAddressManagerModal();
                } else {
                  context.push(
                    '${RouteNames.login}?from=${Uri.encodeComponent(RouteNames.addAddress)}',
                  );
                }
              },
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.primaryAlpha(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.location_on_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Scaled down, not wrapped: on 320dp the half-width
                        // tile broke "Addresses" mid-word.
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.l10n.savedAddresses,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: secondaryColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            context.l10n.savedCount(addressCount),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    color: AppColors.primary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Account & Preferences Group
  Widget _buildPreferencesGroupCard(
    Color cardColor,
    bool isDark,
    Color textColor,
    Color secondaryColor,
    bool isLoggedIn,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          // 1.
          _buildMenuRow(
            icon: Icons.notifications_active_outlined,
            title: context.l10n.notificationsAndAlerts,
            subtitle: context.l10n.notificationsSubtitle,
            textColor: textColor,
            secondaryColor: secondaryColor,
            // The phone's own settings: the server has no per-type switches.
            onTap: () {
              Haptics.light();
              openAppSettings();
            },
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isDark ? AppColors.borderDark : AppColors.dividerLight,
          ),

          // 2.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFF39C96B).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.eco_rounded,
                    color: Color(0xFF39C96B),
                    size: 20,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.vegMode,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        context.l10n.vegModeSubtitle,
                        style: TextStyle(fontSize: 12, color: secondaryColor),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: ref.watch(vegFilterProvider),
                  activeThumbColor: const Color(0xFF39C96B),
                  onChanged: (val) {
                    Haptics.light();
                    ref.read(vegFilterProvider.notifier).set(val);
                  },
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isDark ? AppColors.borderDark : AppColors.dividerLight,
          ),

          // 3.
          _buildMenuRow(
            icon: Icons.palette_outlined,
            title: context.l10n.appearanceSettings,
            subtitle: context.l10n.appearanceThemeMode(
              _themeDisplayName(ref.watch(themeProvider)),
            ),
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: _showAppearanceModal,
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isDark ? AppColors.borderDark : AppColors.dividerLight,
          ),

          // 3b.
          _buildMenuRow(
            icon: Icons.color_lens_outlined,
            title: context.l10n.appTheme,
            subtitle:
                '${ref.watch(themeColorProvider).emoji} ${ref.watch(themeColorProvider).localizedLabel}',
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: _showThemeColorModal,
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isDark ? AppColors.borderDark : AppColors.dividerLight,
          ),

          // 3c.
          _buildMenuRow(
            icon: Icons.language_outlined,
            title: context.l10n.language,
            subtitle: ref.watch(localeProvider).languageCode == 'hi'
                ? 'हिन्दी'
                : 'English',
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: _showLanguageModal,
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isDark ? AppColors.borderDark : AppColors.dividerLight,
          ),

          // 4.
          _buildMenuRow(
            icon: Icons.favorite_border_rounded,
            title: context.l10n.favorites,
            subtitle: context.l10n.favoritesSubtitle,
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: () => context.push(RouteNames.favorites),
          ),
        ],
      ),
    );
  }

  /// Order History Summary Card
  Widget _buildOrderHistoryCard(
    Color cardColor,
    bool isDark,
    Color textColor,
    Color secondaryColor,
    bool isLoggedIn,
  ) {
    // Watch the orders state — updates automatically when any order changes.
    final ordersState = ref.watch(ordersViewModelProvider);
    final upcoming = isLoggedIn ? ordersState.upcomingCount.toString() : '0';
    final completed = isLoggedIn ? ordersState.completedCount.toString() : '0';
    final cancelled = isLoggedIn ? ordersState.cancelledCount.toString() : '0';
    final refunded = isLoggedIn ? ordersState.refundedCount.toString() : '0';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.l10n.myOrders,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () =>
                    _protectedNavigation(RouteNames.orders, isLoggedIn),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.l10n.viewAllOrders,
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.primary,
                      size: 16,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _orderStat(
                Icons.shopping_bag_rounded,
                AppColors.primary,
                upcoming,
                context.l10n.upcoming,
                textColor,
                secondaryColor,
              ),
              _orderStat(
                Icons.check_circle_rounded,
                AppColors.success,
                completed,
                context.l10n.completed,
                textColor,
                secondaryColor,
              ),
              _orderStat(
                Icons.cancel_rounded,
                AppColors.error,
                cancelled,
                context.l10n.cancelled,
                textColor,
                secondaryColor,
              ),
              _orderStat(
                Icons.replay_circle_filled_rounded,
                AppColors.success,
                refunded,
                context.l10n.refunds,
                textColor,
                secondaryColor,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _orderStat(
    IconData icon,
    Color color,
    String value,
    String label,
    Color textColor,
    Color secondaryColor,
  ) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: Column(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: textColor,
                ),
              ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(fontSize: 11.5, color: secondaryColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "Code: X • Share & earn ₹N" — the code and the admin's reward are each
  /// left out when unknown.
  String _referralSubtitle(String code) {
    final reward = ref.watch(referralRewardsProvider).value?.referrer ?? 0;
    return [
      if (code.isNotEmpty) context.l10n.referralCodeShort(code),
      reward > 0
          ? context.l10n.referralShareEarnAmount(
              '₹${reward.toStringAsFixed(0)}',
            )
          : context.l10n.referralShareEarn,
    ].join(' • ');
  }

  /// Rewards & Sharing Group
  Widget _buildRewardsSharingGroupCard(
    String referralCode,
    Color cardColor,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          // 1.
          _buildMenuRow(
            icon: Icons.card_giftcard_rounded,
            title: context.l10n.referAndEarn,
            subtitle: _referralSubtitle(referralCode),
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: () {
              Haptics.light();
              context.push(RouteNames.referral);
            },
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isDark ? AppColors.borderDark : AppColors.dividerLight,
          ),

          // 2.
          _buildMenuRow(
            icon: Icons.star_border_rounded,
            title: context.l10n.rateApp,
            subtitle: context.l10n.rateAppSubtitle,
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: _rateApp,
          ),
          Divider(
            height: 1,
            indent: 16,
            endIndent: 16,
            color: isDark ? AppColors.borderDark : AppColors.dividerLight,
          ),

          // 3.
          _buildMenuRow(
            icon: Icons.share_outlined,
            title: context.l10n.shareApp,
            subtitle: context.l10n.shareAppSubtitle,
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: () {
              Haptics.light();
              Clipboard.setData(
                ClipboardData(
                  text: context.l10n.profileScreenShareInviteText(
                    AppConstants.appName,
                    AppConstants.hostUrl,
                  ),
                ),
              );
              AppSnackbar.success(
                context,
                context.l10n.profileScreenInviteCopied,
                duration: const Duration(seconds: 2),
              );
            },
          ),
        ],
      ),
    );
  }

  /// Help, Support & Legal Group
  Widget _buildHelpLegalGroupCard(
    Color cardColor,
    bool isDark,
    Color textColor,
    Color secondaryColor,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark
            ? []
            : [
                BoxShadow(
                  color: AppColors.shadow1,
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        children: [
          // 1.
          _buildMenuRow(
            icon: Icons.headset_mic_outlined,
            title: context.l10n.helpSupport,
            subtitle: context.l10n.helpSupportSubtitle,
            textColor: textColor,
            secondaryColor: secondaryColor,
            onTap: () => context.push(RouteNames.helpSupport),
          ),
        ],
      ),
    );
  }

  /// Reusable Menu Row with right arrow chevron navigation indicator
  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color textColor,
    required Color secondaryColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: () {
        Haptics.light();
        onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: AppColors.primary, size: 19),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: secondaryColor),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: secondaryColor, size: 18),
          ],
        ),
      ),
    );
  }

  void _protectedNavigation(String targetRoute, bool isLoggedIn) {
    if (isLoggedIn) {
      context.push(targetRoute);
    } else {
      context.push(
        '${RouteNames.login}?from=${Uri.encodeComponent(targetRoute)}',
      );
    }
  }

  /// Log Out Button
  Widget _buildLogoutButton(Color cardColor, bool isDark) {
    return InkWell(
      onTap: () {
        Haptics.medium();
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            // Scrolls rather than clips on a short phone at large text.
            scrollable: true,
            title: Text(context.l10n.logOut),
            content: Text(context.l10n.logOutMessage),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  context.l10n.cancel,
                  style: TextStyle(color: AppColors.primary),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () async {
                  Navigator.pop(ctx);
                  await ref.read(authViewModelProvider.notifier).logout();
                  if (mounted) {
                    // Leave the signed-in area entirely: `go` replaces the
                    // whole stack, so Back cannot return to account screens.
                    context.go(RouteNames.login);
                    AppSnackbar.success(
                      context,
                      context.l10n.loggedOutSuccess,
                      duration: const Duration(seconds: 2),
                    );
                  }
                },
                child: Text(
                  context.l10n.logOut,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.logout_rounded, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                context.l10n.logOut,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Log In Button
  Widget _buildLoginButton(Color cardColor) {
    return InkWell(
      onTap: () {
        Haptics.light();
        context.push(
          '${RouteNames.login}?from=${Uri.encodeComponent(RouteNames.profile)}',
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.login_rounded, color: AppColors.primary, size: 20),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                context.l10n.logInToAccount,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Delete Account Button — destructive action, requires typed confirmation.
  Widget _buildDeleteAccountButton() {
    return InkWell(
      onTap: () {
        Haptics.medium();
        _showDeleteAccountDialog();
      },
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.delete_forever_outlined,
              color: Color(0xFFFF6464),
              size: 16,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                context.l10n.deleteAccount,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFFFF6464),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteAccountDialog() {
    final confirmController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final canConfirm =
              confirmController.text.trim().toUpperCase() == 'DELETE';
          return AlertDialog(
            // Scrolls when the keyboard is up on a short phone.
            scrollable: true,
            title: Text(context.l10n.deleteAccount),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.l10n.deleteAccountMessage),
                const SizedBox(height: 16),
                Text(
                  context.l10n.typeDeleteToConfirm,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(ctx).hintColor,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: confirmController,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    isDense: true,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  onChanged: (_) => setDialogState(() {}),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(context.l10n.cancel),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF6464),
                ),
                onPressed: canConfirm
                    ? () async {
                        Navigator.pop(ctx);
                        final ok = await ref
                            .read(authViewModelProvider.notifier)
                            .deleteAccount();
                        if (!mounted) return;
                        if (ok) {
                          context.go(RouteNames.login);
                          AppSnackbar.success(
                            context,
                            context.l10n.accountDeleted,
                            duration: const Duration(seconds: 2),
                          );
                        } else {
                          AppSnackbar.error(
                            context,
                            ref
                                    .read(authViewModelProvider.notifier)
                                    .lastError ??
                                context.l10n.profileScreenDeleteAccountFailed,
                          );
                        }
                      }
                    : null,
                child: Text(
                  context.l10n.cartDelete,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // DYNAMIC INTERACTIVE MODALS & BOTTOM SHEETS

  void _showAddressManagerModal() {
    showAppBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          Consumer(builder: (ctx, ref, _) => _buildAddressManager(ctx, ref)),
    );
  }

  Widget _buildAddressManager(BuildContext ctx, WidgetRef ref) {
    final isDark = Theme.of(ctx).brightness == Brightness.dark;
    final addresses = ref.watch(addressViewModelProvider);

    return Container(
      height: MediaQuery.of(ctx).size.height * 0.6,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  context.l10n.profileScreenSavedAddressesTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(ctx),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: addresses.isEmpty
                ? Center(
                    child: Text(
                      context.l10n.profileScreenNoSavedAddresses,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  )
                : ListView.builder(
                    itemCount: addresses.length,
                    itemBuilder: (context, i) {
                      final addr = addresses[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          leading: Icon(
                            addr.type == 'Home'
                                ? Icons.home_rounded
                                : (addr.type == 'Work'
                                      ? Icons.work_rounded
                                      : Icons.location_on_rounded),
                            color: AppColors.primary,
                          ),
                          title: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  addr.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              if (addr.isDefault) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.primaryAlpha(0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    context.l10n.profileScreenDefaultBadge,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          subtitle: Text(
                            addr.fullAddress,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                              size: 20,
                            ),
                            onPressed: () => _deleteAddress(ctx, ref, addr.id),
                          ),
                          onTap: () {
                            Haptics.light();
                            ref
                                .read(addressViewModelProvider.notifier)
                                .setDefaultAddress(addr.id);
                          },
                        ),
                      );
                    },
                  ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: double.infinity,
              minHeight: 46,
            ),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 46),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: AppColors.primaryButton,
              ),
              onPressed: () {
                Haptics.light();
                Navigator.pop(ctx);
                context.push(RouteNames.addAddress);
              },
              icon: const Icon(Icons.add, color: Colors.white),
              label: Text(
                context.l10n.profileScreenAddNewAddress,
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
    );
  }

  /// Deletes [id] (the card goes at once), and says so when the server refused
  /// and the address came back.
  Future<void> _deleteAddress(
    BuildContext ctx,
    WidgetRef ref,
    String id,
  ) async {
    Haptics.light();
    final notifier = ref.read(addressViewModelProvider.notifier);
    final ok = await notifier.deleteAddress(id);
    if (!ok && ctx.mounted) {
      AppSnackbar.error(
        ctx,
        notifier.error ?? ctx.l10n.profileScreenDeleteAddressFailed,
      );
    }
  }

  void _showCouponsModal() {
    showAppBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final coupons = ref.watch(couponsViewModelProvider);

        return Container(
          height: MediaQuery.of(ctx).size.height * 0.6,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.profileScreenAvailableCoupons,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: ListView.builder(
                  itemCount: coupons.length,
                  itemBuilder: (context, i) {
                    final c = coupons[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            // A long code shrinks to fit rather than pushing
                            // the COPY button off a narrow card.
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryAlpha(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    c.code,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.primary,
                                      letterSpacing: 1,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.discountText,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    c.description,
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      color: Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Haptics.light();
                                Clipboard.setData(ClipboardData(text: c.code));
                                Navigator.pop(ctx);
                                AppSnackbar.success(
                                  context,
                                  context.l10n.profileScreenCouponCopied(
                                    c.code,
                                  ),
                                );
                              },
                              child: Text(
                                context.l10n.offersCopy,
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showAppearanceModal() {
    showAppBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          // Scrolls if a short phone at large text cannot fit it.
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              Text(
                context.l10n.profileScreenSelectThemeAppearance,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              _themeOptionTile(
                ctx,
                context.l10n.profileScreenLightMode,
                'Light',
                Icons.wb_sunny_outlined,
              ),
              _themeOptionTile(
                ctx,
                context.l10n.profileScreenDarkMode,
                'Dark',
                Icons.dark_mode_outlined,
              ),
              _themeOptionTile(
                ctx,
                context.l10n.profileScreenSystemDefault,
                'System',
                Icons.settings_brightness_outlined,
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLanguageModal() {
    showAppBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          // Scrolls if a short phone at large text cannot fit it.
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              Text(
                context.l10n.selectLanguage,
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _languageOptionTile(ctx, 'English', 'en'),
              _languageOptionTile(ctx, 'हिन्दी (Hindi)', 'hi'),
            ],
          ),
        );
      },
    );
  }

  Widget _languageOptionTile(
    BuildContext ctx,
    String label,
    String languageCode,
  ) {
    final isSelected = ref.watch(localeProvider).languageCode == languageCode;
    return ListTile(
      leading: Icon(
        Icons.language_outlined,
        color: isSelected ? AppColors.primary : Colors.grey,
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle_rounded, color: AppColors.primary)
          : null,
      onTap: () {
        Haptics.light();
        ref.read(localeProvider.notifier).setLocale(languageCode);
        Navigator.pop(ctx);
      },
    );
  }

  void _showThemeColorModal() {
    showAppBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.surfaceDark : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          // Scrolls if a short phone at large text cannot fit it.
          child: ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              Text(
                context.l10n.profileScreenAppThemeTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                context.l10n.pickBrandColor,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                ),
              ),
              const SizedBox(height: 20),
              Consumer(
                builder: (context, ref, _) {
                  final selected = ref.watch(themeColorProvider);
                  return Wrap(
                    spacing: 20,
                    runSpacing: 20,
                    children: AppThemeColor.values.map((option) {
                      final isSelected = option == selected;
                      return GestureDetector(
                        onTap: () {
                          Haptics.light();
                          ref
                              .read(themeColorProvider.notifier)
                              .setColor(option);
                          Navigator.pop(ctx);
                        },
                        child: Column(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                color: option.color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? (isDark ? Colors.white : Colors.black87)
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: option.color.withValues(alpha: 0.35),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 24,
                                    )
                                  : null,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              option.localizedLabel,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimaryLight,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  Widget _themeOptionTile(
    BuildContext ctx,
    String label,
    String value,
    IconData icon,
  ) {
    final currentThemeValue = _getThemeString(ref.watch(themeProvider));
    final isSelected = currentThemeValue == value;
    return ListTile(
      leading: Icon(icon, color: isSelected ? AppColors.primary : Colors.grey),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      trailing: isSelected
          ? Icon(Icons.check_circle_rounded, color: AppColors.primary)
          : null,
      onTap: () {
        Haptics.light();
        ref.read(themeProvider.notifier).setTheme(value);
        Navigator.pop(ctx);
      },
    );
  }

  /// Opens the app's store page, where a rating really is submitted.
  Future<void> _rateApp() async {
    Haptics.light();
    try {
      final review = InAppReview.instance;
      if (Theme.of(context).platform == TargetPlatform.iOS) {
        await review.requestReview();
      } else {
        await review.openStoreListing();
      }
    } catch (_) {
      if (mounted) {
        AppSnackbar.error(context, context.l10n.somethingWentWrong);
      }
    }
  }
}
