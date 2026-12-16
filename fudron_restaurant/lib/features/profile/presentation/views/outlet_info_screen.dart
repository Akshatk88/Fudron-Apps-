import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import 'package:food_user_application/config/constants/app_constants.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/core/utils/status_colors.dart';
import 'package:food_user_application/core/widgets/app_refresh_indicator.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';
import 'package:food_user_application/features/registration/domain/registration_form_data.dart';
import 'package:food_user_application/features/registration/presentation/widgets/image_picker_tile.dart';
import 'package:food_user_application/features/registration/presentation/widgets/labeled_text_field.dart';
import 'package:food_user_application/features/registration/presentation/widgets/onboarding_section.dart'
    show UpperCaseFormatter;
import 'package:food_user_application/features/restaurant_profile/data/restaurant_repository.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/controllers/restaurant_media_controller.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/controllers/restaurant_profile_controller.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/widgets/edit_field_sheet.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/widgets/fssai_banner.dart';

class OutletInfoScreen extends ConsumerWidget {
  const OutletInfoScreen({super.key, this.openFssaiEditor = false});

  /// Opens the compliance (FSSAI) sheet once the profile has loaded — used by
  /// the FSSAI banner and the FSSAI expiry notifications.
  final bool openFssaiEditor;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurantAsync = ref.watch(restaurantProfileControllerProvider);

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
            if (context.canPop()) {
              context.pop();
            }
          },
        ),

        titleSpacing: 0,

        title: Row(
          children: [
            Expanded(
              child: Text(
                'Outlet info',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),

            if (restaurantAsync.value != null) ...[
              const SizedBox(width: 8),

              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text(
                    'ID: ${_restaurantId(restaurantAsync.value!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: Theme.of(context).brightness == Brightness.dark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondaryLight,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),

      body: restaurantAsync.when(
        loading: () =>
            Center(child: CircularProgressIndicator(color: AppColors.primary)),

        error: (error, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  apiErrorMessage(error, 'Failed to load outlet info.'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => ref
                      .read(restaurantProfileControllerProvider.notifier)
                      .refresh(),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),

        data: (restaurant) => AppRefreshIndicator(
          onRefresh: () {
            return ref
                .read(restaurantProfileControllerProvider.notifier)
                .refresh();
          },

          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),

            child: ResponsiveCenter(
              maxWidth: 720,
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBanner(context, restaurant),

                    _buildLogoCard(context, ref, restaurant),

                    const SizedBox(height: 24),

                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.10,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.info_outline,
                                  color: AppColors.primary,
                                  size: 22,
                                ),
                              ),

                              const SizedBox(width: 10),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Restaurant Information',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        color: Theme.of(
                                          context,
                                        ).colorScheme.onSurface,
                                      ),
                                    ),

                                    const SizedBox(height: 3),

                                    Text(
                                      'All onboarding and profile details at one place.',
                                      softWrap: true,
                                      style: TextStyle(
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondaryLight,
                                        fontSize: 12,
                                        height: 1.3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 24),

                          _buildRestaurantNameCard(context, ref, restaurant),

                          const SizedBox(height: 16),

                          _buildBasicDetailsCard(context, ref, restaurant),

                          const SizedBox(height: 16),

                          _buildAddressCard(context, restaurant),

                          const SizedBox(height: 16),

                          if (openFssaiEditor)
                            _OpenOnce(
                              onOpen: () => _openComplianceSheet(
                                context,
                                ref,
                                restaurant,
                              ),
                            ),

                          if (restaurant.fssai?.needsAttention == true) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: FssaiStatusCard(
                                fssai: restaurant.fssai!,
                                pendingApproval:
                                    restaurant.fssaiPendingApproval,
                                onTap: restaurant.fssaiPendingApproval
                                    ? null
                                    : () => _openComplianceSheet(
                                        context,
                                        ref,
                                        restaurant,
                                      ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ] else if (restaurant.fssaiPendingApproval) ...[
                            _buildFssaiPendingNote(context),
                            const SizedBox(height: 12),
                          ],

                          _buildComplianceCard(context, ref, restaurant),

                          const SizedBox(height: 16),

                          _buildBankDetailsCard(context, ref, restaurant),

                          const SizedBox(height: 16),

                          _buildMediaCard(context, ref, restaurant),

                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _restaurantId(RestaurantModel restaurant) {
    if (restaurant.restaurantId.isNotEmpty) {
      return restaurant.restaurantId;
    }

    if (restaurant.id.isEmpty) {
      return '—';
    }

    return restaurant.id.substring(0, restaurant.id.length.clamp(0, 6));
  }

  // BANNER

  Widget _buildBanner(BuildContext context, RestaurantModel restaurant) {
    if (restaurant.isApproved) {
      return const SizedBox.shrink();
    }

    final message = restaurant.isRejected
        ? (restaurant.rejectionReason.isNotEmpty
              ? restaurant.rejectionReason
              : 'Your application was rejected. Please contact support.')
        : "Your restaurant is still under review — customers can't order from you yet.";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF43305D), Color(0xFF704478)],
        ),
      ),
      child: Column(
        children: [
          Text(
            restaurant.isRejected
                ? 'Application Rejected'
                : "We'll be there soon - hang tight!",
            textAlign: TextAlign.center,
            softWrap: true,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            message,
            textAlign: TextAlign.center,
            softWrap: true,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  // LOGO CARD

  Widget _buildLogoCard(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    // `/current` never carries the rating; this falls back to the public
    // restaurant route's value.
    final rating = ref.watch(restaurantRatingProvider);
    return Transform.translate(
      offset: restaurant.isApproved ? Offset.zero : const Offset(0, -20),

      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),

        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),

          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primaryTintStrong, AppColors.primaryTint],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
          ),

          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                right: -16,
                bottom: -16,
                child: IgnorePointer(
                  child: Opacity(
                    opacity: 0.15,
                    child: Icon(
                      Icons.storefront_rounded,
                      size: 130,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),

              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // TOP LOGO + NAME + CHANGE BUTTON

                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isSmall = constraints.maxWidth < 390;

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: restaurant.profileImage.isNotEmpty
                                    ? CachedNetworkImage(
                                        imageUrl: restaurant.profileImage,
                                        width: 64,
                                        height: 64,
                                        fit: BoxFit.cover,
                                        errorWidget: (_, _, _) {
                                          return _logoPlaceholder();
                                        },
                                      )
                                    : _logoPlaceholder(),
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      restaurant.restaurantName.isNotEmpty
                                          ? restaurant.restaurantName
                                          : '—',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      softWrap: true,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 18,
                                        color: Colors.black87,
                                        height: 1.2,
                                      ),
                                    ),

                                    const SizedBox(height: 6),

                                    if (restaurant.isApproved)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: StatusColors.successBg,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.check_circle,
                                              color: StatusColors.success,
                                              size: 14,
                                            ),
                                            const SizedBox(width: 4),
                                            const Flexible(
                                              child: Text(
                                                'Verified',
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: StatusColors.success,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),

                              if (!isSmall) ...[
                                const SizedBox(width: 8),
                                _buildChangeLogoButton(
                                  context,
                                  ref,
                                  restaurant,
                                ),
                              ],
                            ],
                          ),

                          // On small phones button goes below.
                          if (isSmall) ...[
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: _buildChangeLogoButton(
                                context,
                                ref,
                                restaurant,
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),

                  const SizedBox(height: 16),

                  // RATING ROW - OVERFLOW SAFE
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.deepOrange,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              rating.totalRatings > 0
                                  ? rating.rating.toStringAsFixed(1)
                                  : 'New',
                              maxLines: 1,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                            if (rating.totalRatings > 0) ...[
                              const SizedBox(width: 2),
                              const Icon(
                                Icons.star,
                                color: Colors.white,
                                size: 12,
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(width: 8),

                      Expanded(
                        child: Text(
                          '${rating.totalRatings} Ratings',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.black87,
                          ),
                        ),
                      ),

                      if (rating.totalRatings == 0) ...[
                        const SizedBox(width: 8),

                        const Text(
                          '|',
                          style: TextStyle(color: Colors.grey, fontSize: 12),
                        ),

                        const SizedBox(width: 8),

                        Expanded(
                          child: Text(
                            'Be the first to review!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChangeLogoButton(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    return GestureDetector(
      onTap: () async {
        // A logo change applies directly: no admin review and no pause in
        // ordering, so there is nothing to warn about any more.
        final file = await pickImageWithSourceSheet(context);

        if (file == null) {
          return;
        }

        try {
          final pendingNote = await ref
              .read(restaurantProfileControllerProvider.notifier)
              .uploadProfileImage(file);

          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(pendingNote ?? 'Logo updated.')),
            );
          }
        } catch (e) {
          if (context.mounted) {
            _showError(context, e);
          }
        }
      },

      child: Container(
        constraints: const BoxConstraints(minHeight: 38),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.camera_alt_outlined, size: 16, color: Colors.black87),
            SizedBox(width: 4),
            Text(
              'Change logo',
              maxLines: 1,
              style: TextStyle(
                color: Colors.black87,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logoPlaceholder() {
    return Container(
      width: 64,
      height: 64,
      color: const Color(0xFF5B3B68),
      child: const Center(child: Icon(Icons.storefront, color: Colors.white70)),
    );
  }

  // RESTAURANT NAME

  Widget _buildRestaurantNameCard(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    return _buildInfoCard(
      context: context,
      title: 'Restaurant name',
      showApprovedBadge: restaurant.isApproved,
      pendingApproval: restaurant.pendingFields.any(
        const {'restaurantName'}.contains,
      ),

      onEdit: () async {
        await showEditFieldSheet(
          context: context,
          onSave: (changed) => _saveProfile(context, ref, changed),
          title: 'Edit restaurant name',
          fields: [
            EditFieldSpec(
              key: 'restaurantName',
              label: 'Restaurant name',
              initialValue: restaurant.restaurantName,
              required: true,
            ),
          ],
        );
      },

      children: [
        _buildDetailRow(
          context,
          'Restaurant Name',
          restaurant.restaurantName,
          icon: Icons.storefront_outlined,
          showDivider: false,
        ),
      ],
    );
  }

  // BASIC DETAILS

  Widget _buildBasicDetailsCard(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    return _buildInfoCard(
      context: context,
      title: 'Basic details',
      showApprovedBadge: restaurant.isApproved,
      pendingApproval: restaurant.pendingFields.any(
        const {
          'ownerName',
          'primaryContactNumber',
          'ownerEmail',
          'cuisines',
        }.contains,
      ),

      onEdit: () async {
        await showEditFieldSheet(
          context: context,
          onSave: (changed) => _saveProfile(context, ref, changed),
          title: 'Edit basic details',
          fields: [
            EditFieldSpec(
              key: 'ownerName',
              label: 'Owner name',
              initialValue: restaurant.ownerName,
              required: true,
            ),
            EditFieldSpec(
              key: 'primaryContactNumber',
              label: 'Secondary contact',
              initialValue: restaurant.primaryContactNumber,
              keyboardType: TextInputType.phone,
              // The server ignores an empty number, so it can't be cleared.
              required: true,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(10),
              ],
              validator: (v) => indianPhoneRegex.hasMatch(v)
                  ? null
                  : 'Enter a valid 10-digit mobile number',
            ),
            EditFieldSpec(
              key: 'ownerEmail',
              label: 'Email',
              initialValue: restaurant.ownerEmail,
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  isValidOnboardingEmail(v) ? null : 'Enter a valid email',
            ),
            EditFieldSpec.options(
              key: 'cuisines',
              label: 'Cuisines',
              options: cuisineOptions,
              initialSelection: sanitizeCuisines(restaurant.cuisines),
              maxSelected: maxCuisines,
              required: true,
            ),
          ],
        );
      },

      children: [
        _buildDetailRow(
          context,
          'Owner name',
          restaurant.ownerName,
          icon: Icons.person_outline,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'Secondary contact',
          restaurant.primaryContactNumber,
          icon: Icons.phone_outlined,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'Email',
          restaurant.ownerEmail.isEmpty ? 'Not set' : restaurant.ownerEmail,
          icon: Icons.mail_outline,
        ),

        const SizedBox(height: 12),

        // Server folds legacy Pizza/Burger into Italian on read.
        _buildDetailRow(
          context,
          'Cuisines',
          restaurant.cuisines.isEmpty
              ? 'Not set'
              : restaurant.cuisines.join(', '),
          icon: Icons.restaurant_menu_outlined,
          showDivider: false,
        ),
      ],
    );
  }

  // ADDRESS

  Widget _buildAddressCard(BuildContext context, RestaurantModel restaurant) {
    return _buildInfoCard(
      context: context,
      title: 'Address and location',
      showApprovedBadge: false,
      hideEdit: true,

      children: [
        _buildDetailRow(
          context,
          'Full address',
          restaurant.fullAddress.isNotEmpty
              ? restaurant.fullAddress
              : 'Not set yet',
          isVertical: true,
        ),

        if (restaurant.zoneName.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            context,
            'Zone',
            restaurant.zoneName,
            icon: Icons.map_outlined,
            showDivider: restaurant.serviceAreaName.isNotEmpty,
          ),
        ],
        if (restaurant.serviceAreaName.isNotEmpty) ...[
          const SizedBox(height: 12),
          _buildDetailRow(
            context,
            'Service area',
            restaurant.serviceAreaName,
            icon: Icons.place_outlined,
            showDivider: false,
          ),
        ],

        if (restaurant.hasPendingLocationUpdate) ...[
          const SizedBox(height: 16),

          Text(
            'A location update is pending admin review.',
            softWrap: true,
            style: TextStyle(
              color: StatusColors.pending,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 16),

        GestureDetector(
          onTap: () => context.push('/zone-setup'),

          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.my_location, color: AppColors.primary, size: 18),

                SizedBox(width: 8),

                Flexible(
                  child: Text(
                    'Update via Zone Setup',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),

                SizedBox(width: 4),

                Icon(Icons.chevron_right, color: AppColors.primary, size: 18),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // COMPLIANCE

  Widget _buildComplianceCard(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    return _buildInfoCard(
      context: context,
      title: 'Compliance details',
      showApprovedBadge: restaurant.isApproved,
      pendingApproval: restaurant.pendingFields.any(
        const {
          'panNumber',
          'nameOnPan',
          'panImage',
          'gstRegistered',
          'gstNumber',
          'gstLegalName',
          'gstAddress',
          'gstImage',
          'fssaiNumber',
          'fssaiExpiry',
          'fssaiImage',
        }.contains,
      ),

      onEdit: () => _openComplianceSheet(context, ref, restaurant),

      children: [
        _buildDetailRow(
          context,
          'PAN number',
          restaurant.panNumber.isEmpty ? 'Not set' : restaurant.panNumber,
          icon: Icons.credit_card_outlined,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'Name on PAN',
          restaurant.nameOnPan,
          icon: Icons.badge_outlined,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'GST registered',
          restaurant.gstRegistered ? 'Yes' : 'No',
          icon: Icons.receipt_long_outlined,
        ),

        if (restaurant.gstRegistered) ...[
          const SizedBox(height: 12),

          _buildDetailRow(
            context,
            'GST number',
            restaurant.gstNumber,
            icon: Icons.numbers_outlined,
          ),

          const SizedBox(height: 12),

          _buildDetailRow(
            context,
            'GST legal name',
            restaurant.gstLegalName,
            icon: Icons.business_outlined,
          ),

          const SizedBox(height: 12),

          _buildDetailRow(
            context,
            'GST address',
            restaurant.gstAddress,
            icon: Icons.place_outlined,
          ),
        ],

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'FSSAI number',
          restaurant.fssaiNumber.isEmpty ? 'Not set' : restaurant.fssaiNumber,
          icon: Icons.shield_outlined,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'FSSAI expiry',
          _formatExpiry(restaurant.fssaiExpiry),
          icon: Icons.event_outlined,
          showDivider: false,
        ),
      ],
    );
  }

  // BANK

  Widget _buildBankDetailsCard(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    return _buildInfoCard(
      context: context,
      title: 'Bank and UPI details',
      showApprovedBadge: restaurant.isApproved,
      pendingApproval: restaurant.pendingFields.any(
        const {
          'accountHolderName',
          'accountNumber',
          'ifscCode',
          'accountType',
          'upiId',
          'upiQrImage',
        }.contains,
      ),

      onEdit: () async {
        await showEditFieldSheet(
          context: context,
          onSave: (changed) => _saveProfile(context, ref, changed),
          title: 'Edit bank & UPI details',

          fields: [
            EditFieldSpec(
              key: 'accountHolderName',
              label: 'Account holder',
              initialValue: restaurant.accountHolderName,
              required: true,
              validator: (v) => lettersOnlyRegex.hasMatch(v)
                  ? null
                  : 'Account holder name must contain only letters',
            ),

            EditFieldSpec(
              key: 'accountNumber',
              label: 'Account number',
              initialValue: restaurant.accountNumber,
              keyboardType: TextInputType.number,
              required: true,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(18),
              ],
              validator: (v) => bankAccountNumberRegex.hasMatch(v)
                  ? null
                  : 'Account number must contain 9 to 18 digits only',
            ),

            EditFieldSpec(
              key: 'ifscCode',
              label: 'IFSC code',
              initialValue: restaurant.ifscCode,
              required: true,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                UpperCaseFormatter(),
                LengthLimitingTextInputFormatter(11),
              ],
              validator: (v) => ifscCodeRegex.hasMatch(v)
                  ? null
                  : 'IFSC code must contain exactly 11 characters',
            ),

            EditFieldSpec.options(
              key: 'accountType',
              label: 'Account type',
              options: const ['Saving', 'Current'],
              initialSelection: [
                if (restaurant.accountType.isNotEmpty) restaurant.accountType,
              ],
            ),

            EditFieldSpec(
              key: 'upiId',
              label: 'UPI ID',
              initialValue: restaurant.upiId,
              hint: 'name@bank',
              keyboardType: TextInputType.emailAddress,
              validator: (v) =>
                  upiIdRegex.hasMatch(v) ? null : 'Enter a valid UPI ID',
            ),

            EditFieldSpec.image(
              key: 'upiQrImage',
              label: 'UPI QR image',
              initialValue: restaurant.upiQrImage,
            ),
          ],
        );
      },

      children: [
        _buildDetailRow(
          context,
          'Account holder',
          restaurant.accountHolderName.isEmpty
              ? 'Not set'
              : restaurant.accountHolderName,
          icon: Icons.person_outline,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'Account number',
          _maskAccount(restaurant.accountNumber),
          icon: Icons.account_balance_outlined,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'IFSC code',
          restaurant.ifscCode.isEmpty ? 'Not set' : restaurant.ifscCode,
          icon: Icons.pin_outlined,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'Account type',
          restaurant.accountType,
          icon: Icons.account_balance_wallet_outlined,
        ),

        const SizedBox(height: 12),

        _buildDetailRow(
          context,
          'UPI ID',
          restaurant.upiId.isEmpty ? 'Not set' : restaurant.upiId,
          icon: Icons.qr_code_outlined,
          showDivider: false,
        ),
      ],
    );
  }

  String _maskAccount(String accountNumber) {
    if (accountNumber.isEmpty) {
      return 'Not set';
    }

    if (accountNumber.length <= 4) {
      return accountNumber;
    }

    return '•••• •••• ${accountNumber.substring(accountNumber.length - 4)}';
  }

  // SAVE PROFILE

  /// Uploads any picked image, saves, and confirms on this screen.
  Future<void> _saveProfile(
    BuildContext context,
    WidgetRef ref,
    Map<String, dynamic> changed,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final repository = ref.read(restaurantRepositoryProvider);
    final profile = ref.read(restaurantProfileControllerProvider.notifier);

    final patch = <String, dynamic>{...changed};
    final qr = patch['upiQrImage'];
    if (qr is XFile) {
      patch['upiQrImage'] = await repository.uploadAttachment(qr);
    }

    final pendingNote = await profile.updateProfile(patch);
    messenger.showSnackBar(SnackBar(content: Text(pendingNote ?? 'Saved.')));
  }

  // ERROR

  void _showError(BuildContext context, Object error) {
    final message = apiErrorMessage(
      error,
      'Something went wrong. Please try again.',
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
        backgroundColor: AppColors.error,
      ),
    );
  }

  Widget _buildFssaiPendingNote(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: StatusColors.pendingBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StatusColors.pendingBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.hourglass_top,
            size: 18,
            color: StatusColors.pending,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'FSSAI update submitted — waiting for admin approval. '
              'The details below change once it is approved.',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // COMPLIANCE SHEET

  Future<void> _openComplianceSheet(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _ComplianceEditSheet(restaurant: restaurant);
      },
    );
  }

  // MEDIA URL

  String _resolveMediaUrl(String path) {
    return AppConstants.resolveMediaUrl(path);
  }

  // MEDIA CARD

  Widget _buildMediaCard(
    BuildContext context,
    WidgetRef ref,
    RestaurantModel restaurant,
  ) {
    final mediaState = ref.watch(restaurantMediaControllerProvider);

    return _buildInfoCard(
      context: context,
      title: 'Restaurant media',
      showApprovedBadge: false,
      hideEdit: true,

      children: [
        mediaState.when(
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          ),

          error: (err, _) => Text(
            apiErrorMessage(err, 'Failed to load media.'),
            softWrap: true,
            style: const TextStyle(color: Colors.red),
          ),

          data: (media) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Cover Image',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),

                const SizedBox(height: 8),

                GestureDetector(
                  onTap: () async {
                    final file = await pickImageWithSourceSheet(context);

                    if (file == null) {
                      return;
                    }

                    try {
                      final pendingNote = await ref
                          .read(restaurantMediaControllerProvider.notifier)
                          .uploadCoverImage(file);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              pendingNote ?? 'Cover image updated.',
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (context.mounted) {
                        _showError(context, e);
                      }
                    }
                  },

                  child: Container(
                    width: double.infinity,
                    height: 140,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    clipBehavior: Clip.hardEdge,

                    child: media.coverImage.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: _resolveMediaUrl(media.coverImage),
                            fit: BoxFit.cover,
                            errorWidget: (_, _, _) {
                              return const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  color: Colors.grey,
                                ),
                              );
                            },
                          )
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 32,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Add Cover Image',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 24),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Gallery Images',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Text(
                      '${media.galleryImages.length}/${media.maxGalleryImages}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                if (media.pendingReviewMessage != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: StatusColors.pendingBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: StatusColors.pendingBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.hourglass_top_rounded,
                          size: 16,
                          color: StatusColors.pending,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            media.pendingReviewMessage!,
                            style: TextStyle(
                              fontSize: 12,
                              color: StatusColors.pending,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final url in media.galleryImages)
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Container(
                            width: 80,
                            height: 80,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            clipBehavior: Clip.hardEdge,
                            child: CachedNetworkImage(
                              imageUrl: _resolveMediaUrl(url),
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) {
                                return const Center(
                                  child: Icon(
                                    Icons.broken_image,
                                    color: Colors.grey,
                                  ),
                                );
                              },
                            ),
                          ),

                          Positioned(
                            top: -8,
                            right: -8,
                            child: IconButton(
                              icon: Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.cancel,
                                  color: Colors.red,
                                  size: 20,
                                ),
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () async {
                                final confirm = await showDialog<bool>(
                                  context: context,
                                  builder: (c) {
                                    return AlertDialog(
                                      title: const Text('Delete image?'),
                                      content: const Text(
                                        'Are you sure you want to delete this image?',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(c, true),
                                          child: const Text(
                                            'Delete',
                                            style: TextStyle(color: Colors.red),
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                );

                                if (confirm != true) {
                                  return;
                                }

                                try {
                                  final pendingNote = await ref
                                      .read(
                                        restaurantMediaControllerProvider
                                            .notifier,
                                      )
                                      .deleteGalleryImage(url);
                                  if (pendingNote != null && context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(pendingNote)),
                                    );
                                  }
                                } catch (e) {
                                  if (context.mounted) {
                                    _showError(context, e);
                                  }
                                }
                              },
                            ),
                          ),
                        ],
                      ),

                    if (media.galleryImages.length < media.maxGalleryImages)
                      GestureDetector(
                        onTap: () async {
                          final ImagePicker picker = ImagePicker();

                          final remaining =
                              media.maxGalleryImages -
                              media.galleryImages.length;

                          // `pickMultiImage(limit:)` throws for a limit below
                          // 2, so with one slot left pick a single photo.
                          final List<XFile> images;
                          if (remaining < 2) {
                            final single = await picker.pickImage(
                              source: ImageSource.gallery,
                            );
                            images = single == null ? const [] : [single];
                          } else {
                            images = (await picker.pickMultiImage(
                              limit: remaining,
                            )).take(remaining).toList();
                          }

                          if (images.isEmpty) {
                            return;
                          }

                          try {
                            final pendingNote = await ref
                                .read(
                                  restaurantMediaControllerProvider.notifier,
                                )
                                .uploadGalleryImages(images);

                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    pendingNote ?? 'Gallery images uploaded.',
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (context.mounted) {
                              _showError(context, e);
                            }
                          }
                        },

                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade300),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                color: Colors.grey.shade600,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Add',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }

  // COMMON INFO CARD

  Widget _buildInfoCard({
    required BuildContext context,
    required String title,
    IconData? titleIcon,
    required bool showApprovedBadge,
    required List<Widget> children,
    bool hideEdit = false,
    bool pendingApproval = false,
    VoidCallback? onEdit,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),

      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: 0.3),
        ),
      ),

      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (titleIcon != null) ...[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(titleIcon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
              ],

              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  softWrap: true,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),

              if (showApprovedBadge || pendingApproval) ...[
                const SizedBox(width: 6),

                Container(
                  constraints: const BoxConstraints(maxWidth: 68),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: pendingApproval
                        ? StatusColors.pendingBg
                        : StatusColors.successBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    pendingApproval ? 'Pending' : 'Approved',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: pendingApproval
                          ? StatusColors.pending
                          : StatusColors.success,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],

              if (!hideEdit) ...[
                const SizedBox(width: 6),

                GestureDetector(
                  onTap: onEdit,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.edit, size: 14, color: AppColors.primary),
                        SizedBox(width: 4),
                        Text(
                          'Edit',
                          maxLines: 1,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),

          ...children,
        ],
      ),
    );
  }

  // DETAIL ROW - FULL OVERFLOW SAFE

  static String _formatExpiry(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return 'Not set';
    final d = DateTime.tryParse(v.split('T').first);
    return d == null ? v : DateFormat('d MMM yyyy').format(d);
  }

  Widget _buildDetailRow(
    BuildContext context,
    String label,
    String value, {
    IconData? icon,
    bool isVertical = false,
    bool showDivider = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isVertical) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            softWrap: true,
            style: TextStyle(
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 5),

          SizedBox(
            width: double.infinity,
            child: Text(
              value.isEmpty ? 'Not set' : value,
              softWrap: true,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                height: 1.35,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(icon, size: 16, color: Colors.grey.shade500),
              ),

              const SizedBox(width: 10),
            ],

            // LABEL
            Expanded(
              flex: 4,
              child: Text(
                label,
                softWrap: true,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondaryLight,
                  fontSize: 13,
                  height: 1.3,
                ),
              ),
            ),

            const SizedBox(width: 10),

            // VALUE
            Expanded(
              flex: 6,
              child: Text(
                value.isEmpty ? 'Not set' : value,
                textAlign: TextAlign.right,
                softWrap: true,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  height: 1.3,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),

        if (showDivider) ...[
          const SizedBox(height: 12),

          Divider(
            color: Theme.of(context).dividerColor.withValues(alpha: 0.2),
            height: 1,
          ),
        ],
      ],
    );
  }
}

/// Runs [onOpen] once, after the first frame it is built in (opening a sheet
/// during build is not allowed).
class _OpenOnce extends StatefulWidget {
  const _OpenOnce({required this.onOpen});

  final VoidCallback onOpen;

  @override
  State<_OpenOnce> createState() => _OpenOnceState();
}

class _OpenOnceState extends State<_OpenOnce> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onOpen();
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

// COMPLIANCE EDIT SHEET

class _ComplianceEditSheet extends ConsumerStatefulWidget {
  const _ComplianceEditSheet({required this.restaurant});

  final RestaurantModel restaurant;

  @override
  ConsumerState<_ComplianceEditSheet> createState() =>
      _ComplianceEditSheetState();
}

class _ComplianceEditSheetState extends ConsumerState<_ComplianceEditSheet> {
  late final TextEditingController _panNumber = TextEditingController(
    text: widget.restaurant.panNumber,
  );

  late final TextEditingController _nameOnPan = TextEditingController(
    text: widget.restaurant.nameOnPan,
  );

  late final TextEditingController _gstNumber = TextEditingController(
    text: widget.restaurant.gstNumber,
  );

  late final TextEditingController _gstLegalName = TextEditingController(
    text: widget.restaurant.gstLegalName,
  );

  late final TextEditingController _gstAddress = TextEditingController(
    text: widget.restaurant.gstAddress,
  );

  late final TextEditingController _fssaiNumber = TextEditingController(
    text: widget.restaurant.fssaiNumber,
  );

  /// The live expiry as 'YYYY-MM-DD' (the form the server compares with in
  /// updateRestaurantProfile); sent only when the owner picks a new date.
  late final String _initialFssaiExpiry = widget.restaurant.fssaiExpiry
      .trim()
      .split('T')
      .first;

  late final TextEditingController _fssaiExpiry = TextEditingController(
    text: _initialFssaiExpiry,
  );

  late bool _gstRegistered = widget.restaurant.gstRegistered;

  XFile? _panImage;
  XFile? _gstImage;
  XFile? _fssaiImage;

  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _panNumber.dispose();
    _nameOnPan.dispose();
    _gstNumber.dispose();
    _gstLegalName.dispose();
    _gstAddress.dispose();
    _fssaiNumber.dispose();
    _fssaiExpiry.dispose();
    super.dispose();
  }

  Future<void> _pickFssaiExpiry() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final existing = DateTime.tryParse(_fssaiExpiry.text);
    final picked = await showDatePicker(
      context: context,
      initialDate: existing != null && !existing.isBefore(today)
          ? existing
          : today,
      // A renewed licence can't already be expired (same rule as onboarding).
      firstDate: today,
      lastDate: DateTime(now.year + 30),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _fssaiExpiry.text = DateFormat('yyyy-MM-dd').format(picked);
    });
  }

  Future<void> _save() async {
    if (_isSaving) {
      return;
    }

    final r = widget.restaurant;
    // Only what the owner changed is checked and sent.
    String? changed(TextEditingController c, String saved) =>
        c.text.trim() == saved.trim() ? null : c.text.trim();

    final pan = changed(_panNumber, r.panNumber);
    final nameOnPan = changed(_nameOnPan, r.nameOnPan);
    final fssai = changed(_fssaiNumber, r.fssaiNumber);
    final gst = _gstRegistered ? changed(_gstNumber, r.gstNumber) : null;
    final gstLegalName = _gstRegistered
        ? changed(_gstLegalName, r.gstLegalName)
        : null;
    final gstAddress = _gstRegistered
        ? changed(_gstAddress, r.gstAddress)
        : null;

    final error = complianceEditError(
      pan: pan,
      fssai: fssai,
      gst: gst,
      gstLegalName: gstLegalName,
      gstSwitchedOn: _gstRegistered && !r.gstRegistered,
      gstDetailsComplete:
          _gstNumber.text.trim().isNotEmpty &&
          _gstLegalName.text.trim().isNotEmpty &&
          _gstAddress.text.trim().isNotEmpty &&
          (_gstImage != null || r.gstImage.isNotEmpty),
    );
    if (error != null) {
      setState(() => _error = error);
      return;
    }

    final fssaiExpiry = _fssaiExpiry.text.trim();
    final patch = <String, dynamic>{
      'panNumber': ?pan,
      'nameOnPan': ?nameOnPan,
      if (_gstRegistered != r.gstRegistered) 'gstRegistered': _gstRegistered,
      'gstNumber': ?gst,
      'gstLegalName': ?gstLegalName,
      'gstAddress': ?gstAddress,
      'fssaiNumber': ?fssai,
      if (fssaiExpiry.isNotEmpty && fssaiExpiry != _initialFssaiExpiry)
        'fssaiExpiry': fssaiExpiry,
    };
    final gstImage = _gstRegistered ? _gstImage : null;
    if (patch.isEmpty &&
        _panImage == null &&
        gstImage == null &&
        _fssaiImage == null) {
      setState(() => _error = 'You have not changed anything yet.');
      return;
    }

    setState(() {
      _isSaving = true;
      _error = null;
    });

    try {
      final repository = ref.read(restaurantRepositoryProvider);

      if (_panImage != null) {
        patch['panImage'] = await repository.uploadAttachment(
          _panImage!,
          folder: 'pan',
        );
      }

      if (gstImage != null) {
        patch['gstImage'] = await repository.uploadAttachment(
          gstImage,
          folder: 'gst',
        );
      }

      if (_fssaiImage != null) {
        patch['fssaiImage'] = await repository.uploadAttachment(
          _fssaiImage!,
          folder: 'fssai',
        );
      }

      final pendingNote = await ref
          .read(restaurantProfileControllerProvider.notifier)
          .updateProfile(patch);

      if (!mounted) {
        return;
      }

      // Looked up before the pop: the sheet's context goes away with it.
      final messenger = ScaffoldMessenger.of(context);

      Navigator.pop(context);

      messenger.showSnackBar(
        SnackBar(content: Text(pendingNote ?? 'Compliance details saved.')),
      );
    } catch (e) {
      final message = apiErrorMessage(
        e,
        'Something went wrong. Please try again.',
      );

      if (mounted) setState(() => _error = message);
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final screenHeight = MediaQuery.of(context).size.height;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Container(
        constraints: BoxConstraints(maxHeight: screenHeight * 0.92),

        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),

        padding: const EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: 20,
        ),

        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,

          physics: const BouncingScrollPhysics(),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Edit compliance details',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                  const SizedBox(width: 8),

                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              LabeledTextField(
                label: 'PAN number',
                controller: _panNumber,
                hint: 'ABCDE1234F',
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                  UpperCaseFormatter(),
                  LengthLimitingTextInputFormatter(10),
                ],
              ),

              const SizedBox(height: 16),

              LabeledTextField(label: 'Name on PAN', controller: _nameOnPan),

              const SizedBox(height: 16),

              ImagePickerTile(
                label: 'PAN card image',
                image: _panImage,
                existingUrl: widget.restaurant.panImage,
                canRemoveExisting: false,
                height: 100,
                onPick: () async {
                  final file = await pickImageWithSourceSheet(context);

                  if (file != null && mounted) {
                    setState(() {
                      _panImage = file;
                    });
                  }
                },
                onRemove: () {
                  setState(() {
                    _panImage = null;
                  });
                },
              ),

              const SizedBox(height: 20),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Registered for GST?',
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                  Switch(
                    value: _gstRegistered,
                    activeThumbColor: Colors.white,
                    activeTrackColor: AppColors.primary,
                    onChanged: (value) {
                      setState(() {
                        _gstRegistered = value;
                      });
                    },
                  ),
                ],
              ),

              if (_gstRegistered) ...[
                const SizedBox(height: 12),

                LabeledTextField(
                  label: 'GST number',
                  controller: _gstNumber,
                  required: true,
                  hint: '15-character GSTIN',
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                    UpperCaseFormatter(),
                    LengthLimitingTextInputFormatter(15),
                  ],
                ),

                const SizedBox(height: 16),

                LabeledTextField(
                  label: 'GST legal name',
                  controller: _gstLegalName,
                ),

                const SizedBox(height: 16),

                LabeledTextField(
                  label: 'GST registered address',
                  controller: _gstAddress,
                  maxLines: 2,
                ),

                const SizedBox(height: 16),

                ImagePickerTile(
                  label: 'GST certificate image',
                  image: _gstImage,
                  existingUrl: widget.restaurant.gstImage,
                  canRemoveExisting: false,
                  height: 100,
                  onPick: () async {
                    final file = await pickImageWithSourceSheet(context);

                    if (file != null && mounted) {
                      setState(() {
                        _gstImage = file;
                      });
                    }
                  },
                  onRemove: () {
                    setState(() {
                      _gstImage = null;
                    });
                  },
                ),
              ],

              const SizedBox(height: 20),

              LabeledTextField(
                label: 'FSSAI number',
                controller: _fssaiNumber,
                required: true,
                hint: '14-digit FSSAI number',
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(14),
                ],
              ),

              const SizedBox(height: 16),

              LabeledTextField(
                label: 'FSSAI expiry date',
                controller: _fssaiExpiry,
                hint: 'Select date',
                readOnly: true,
                onTap: _pickFssaiExpiry,
                suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
              ),

              const SizedBox(height: 16),

              ImagePickerTile(
                label: 'FSSAI license image',
                image: _fssaiImage,
                existingUrl: widget.restaurant.fssaiImage,
                canRemoveExisting: false,
                height: 100,
                onPick: () async {
                  final file = await pickImageWithSourceSheet(context);

                  if (file != null && mounted) {
                    setState(() {
                      _fssaiImage = file;
                    });
                  }
                },
                onRemove: () {
                  setState(() {
                    _fssaiImage = null;
                  });
                },
              ),

              const SizedBox(height: 28),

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
                          maxLines: 1,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
