import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../generated/l10n/app_localizations.dart';
import '../../../core/utils/haptics.dart';
import '../../address/viewmodels/address_viewmodel.dart';
import '../../address/widgets/address_selection_sheet.dart';
import '../../branding/app_colors.dart';
import '../../location/delivery_location.dart';
import '../../location/live_location_viewmodel.dart';
import '../../location/location_text.dart';
import '../../navigation/route_names.dart';
import '../../notifications/viewmodels/notification_inbox_viewmodel.dart';
import '../../search/widgets/voice_search_dialog.dart';
import 'mockup_scale.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.bottom});

  final Widget bottom;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topInset = MediaQuery.of(context).padding.top;
    final background = isDark
        ? AppColors.backgroundDark
        : AppColors.backgroundLight;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppColors.primary,
            AppColors.primary,
            isDark ? AppColors.primaryTintDark : AppColors.primaryTintStrong,
            background,
          ],
          stops: const [0.0, 0.30, 0.58, 1.0],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.only(top: topInset + 4.mk, bottom: 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 17.mk),
              child: const _LocationRow(),
            ),
            SizedBox(height: 20.mk),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 17.mk),
              child: const _SearchBar(),
            ),
            SizedBox(height: 20.mk),
            bottom,
          ],
        ),
      ),
    );
  }
}

class _LocationRow extends ConsumerWidget {
  const _LocationRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watched so the header repaints once the address list lands.
    ref.watch(addressViewModelProvider);
    final saved = ref.read(addressViewModelProvider.notifier).defaultAddress;
    final live = ref.watch(liveLocationProvider);
    final source = ref.watch(deliveryLocationSourceProvider);
    final unread = ref.watch(notificationInboxProvider).unreadCount;

    final view = LocationText.forHeader(
      live: live,
      saved: saved,
      source: source,
    );

    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              Haptics.light();
              AddressSelectionSheet.show(context);
            },
            child: Row(
              children: [
                Container(
                  width: 62.mk,
                  height: 62.mk,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.location_on_rounded,
                    color: AppColors.primary,
                    size: 36.mk,
                  ),
                ),
                SizedBox(width: 19.mk),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              view.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 23.mkSp,
                                height: 1.2,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: Colors.white,
                            size: 28.mk,
                          ),
                        ],
                      ),
                      SizedBox(height: 3.mk),
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              view.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 18.mkSp,
                                height: 1.2,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.mk),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: Colors.white.withValues(alpha: 0.9),
                            size: 22.mk,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(width: 16.mk),
        GestureDetector(
          onTap: () {
            Haptics.light();
            context.push(RouteNames.notifications);
          },
          child: SizedBox(
            width: 62.mk,
            height: 62.mk,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 62.mk,
                  height: 62.mk,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.notifications_none_rounded,
                    color: AppColors.textPrimaryLight,
                    size: 34.mk,
                  ),
                ),
                if (unread > 0)
                  Positioned(
                    top: 4.mk,
                    right: 4.mk,
                    child: Container(
                      width: 12.mk,
                      height: 12.mk,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hintColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return Container(
      height: 72.mk,
      padding: EdgeInsets.only(left: 24.mk, right: 18.mk),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(36.mk),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Haptics.light();
                context.push(RouteNames.search);
              },
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: hintColor, size: 34.mk),
                  SizedBox(width: 22.mk),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(context)!.searchHint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hintColor,
                        fontSize: 20.mkSp,
                        height: 1.2,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            width: 1,
            height: 36.mk,
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () async {
              Haptics.light();
              final query = await VoiceSearchDialog.show(context);
              if (query != null && query.trim().isNotEmpty && context.mounted) {
                developer.log(
                  '[VOICE] Navigating to SearchScreen with query: "$query"',
                  name: 'VOICE',
                );
                context.push(RouteNames.search, extra: query.trim());
              }
            },
            child: Padding(
              padding: EdgeInsets.fromLTRB(20.mk, 6.mk, 6.mk, 6.mk),
              child: Icon(
                Icons.mic_rounded,
                color: AppColors.primary,
                size: 32.mk,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
