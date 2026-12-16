import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/features/auth/domain/restaurant_model.dart';
import 'package:food_user_application/features/restaurant_profile/presentation/controllers/restaurant_profile_controller.dart';

/// Where the banner and FSSAI notifications lead: Outlet info, with the
/// compliance (FSSAI) sheet opened.
const fssaiUpdateLocation = '/outlet-info?fssai=1';

/// Same text as the server's 400 for going online while blocked
/// (fssaiExpiry.service.js FSSAI_BLOCKED_MESSAGE), used before the request.
const fssaiBlockedOnlineMessage =
    'FSSAI license expired. Update your FSSAI details and wait for admin '
    'approval to go online.';

/// True when the online switch must stay off: FSSAI expired beyond the grace
/// window (the server answers 400 to going online).
bool fssaiBlocksGoingOnline(WidgetRef ref) =>
    ref.watch(restaurantProfileControllerProvider).value?.isFssaiBlocked ==
    true;

void showFssaiBlockedSnack(BuildContext context) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: const Text(fssaiBlockedOnlineMessage),
        backgroundColor: AppColors.error,
        action: SnackBarAction(
          label: 'Update',
          textColor: Colors.white,
          onPressed: () => GoRouter.of(context).push(fssaiUpdateLocation),
        ),
      ),
    );
}

/// The FSSAI reminder / grace / blocked banner (`restaurant.fssai`).
class FssaiBanner extends ConsumerWidget {
  const FssaiBanner({super.key, this.padTop = false});

  /// Adds the status-bar inset (the banner sits above the tab's app bar).
  final bool padTop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final restaurant = ref.watch(restaurantProfileControllerProvider).value;
    final fssai = restaurant?.fssai;
    if (restaurant == null || fssai == null || !fssai.needsAttention) {
      return const SizedBox.shrink();
    }
    return FssaiStatusCard(
      fssai: fssai,
      pendingApproval: restaurant.fssaiPendingApproval,
      padTop: padTop,
      onTap: () => context.push(fssaiUpdateLocation),
    );
  }
}

/// One FSSAI status strip; also used inside Outlet info.
class FssaiStatusCard extends StatelessWidget {
  const FssaiStatusCard({
    super.key,
    required this.fssai,
    required this.pendingApproval,
    this.onTap,
    this.padTop = false,
  });

  final FssaiStatus fssai;
  final bool pendingApproval;
  final VoidCallback? onTap;
  final bool padTop;

  @override
  Widget build(BuildContext context) {
    final blocked = fssai.isBlocked || fssai.status == 'blocked';
    final color = blocked
        ? AppColors.error
        : fssai.isInGrace
        ? const Color(0xFFE65100)
        : const Color(0xFFB26A00);
    final fallback = blocked
        ? 'Your FSSAI license has expired and your restaurant is offline. '
              'Update your FSSAI details; you can go online after admin approval.'
        : fssai.isInGrace
        ? 'Your FSSAI license has expired. Please renew it now.'
        : 'Your FSSAI license is expiring soon. Please renew it.';
    final message = fssai.message.isNotEmpty ? fssai.message : fallback;
    final top = padTop ? MediaQuery.paddingOf(context).top : 0.0;

    return Material(
      color: color,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(14, 10 + top, 10, 10),
          child: Row(
            children: [
              Icon(
                blocked ? Icons.block : Icons.warning_amber_rounded,
                color: Colors.white,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      message,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    if (pendingApproval) ...[
                      const SizedBox(height: 4),
                      const Text(
                        'FSSAI update submitted — waiting for admin approval.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (onTap != null)
                const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
