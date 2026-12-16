import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_refresh_indicator.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../common_widgets/skeleton_loading.dart';
import '../../navigation/back_navigation.dart';
import '../viewmodels/offers_viewmodel.dart';

/// Every live offer and coupon from the backend, with its code ready to copy.
class AllOffersScreen extends ConsumerWidget {
  const AllOffersScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(offersProvider);
    try {
      await ref.read(offersProvider.future);
    } catch (_) {
      // The error state below already reports it.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final offers = ref.watch(offersProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: textColor),
          onPressed: () => context.backOr(),
        ),
        title: Text(
          context.l10n.offersTitle,
          style: TextStyle(
            color: textColor,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: AppRefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: offers.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(20),
            child: SkeletonRestaurantList(count: 3),
          ),
          error: (err, stack) => _Centered(
            child: _Message(
              icon: Icons.cloud_off_rounded,
              title: context.l10n.offersCouldNotLoad,
              subtitle: context.l10n.offersCheckConnection,
              onRetry: () => _refresh(ref),
            ),
          ),
          data: (list) {
            if (list.isEmpty) {
              return _Centered(
                child: _Message(
                  icon: Icons.local_offer_outlined,
                  title: context.l10n.offersNoneNow,
                  subtitle: context.l10n.offersCheckBackSoon,
                ),
              );
            }
            return ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              // Bottom inset keeps the last card clear of the nav bar.
              padding: EdgeInsets.fromLTRB(
                16,
                8,
                16,
                24 + MediaQuery.viewPaddingOf(context).bottom,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) => _OfferCard(offer: list[i]),
            );
          },
        ),
      ),
    );
  }
}

/// Centres a message but keeps it scrollable, so pull-to-refresh still works on
/// an empty or failed screen.
class _Centered extends StatelessWidget {
  const _Centered({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(child: child),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.primaryTintDark
                  : AppColors.primaryTintStrong,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 56, color: AppColors.primary),
          ),
          const SizedBox(height: 24),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: isDark ? Colors.white : AppColors.textPrimaryLight,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () {
                Haptics.light();
                onRetry!();
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 28,
                  vertical: 12,
                ),
              ),
              child: Text(
                context.l10n.offersTryAgain,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "5 Jan 2026" in English; month names follow the app language.
String _formatDate(DateTime d, String locale) =>
    DateFormat('d MMM y', locale).format(d);

String _rupees(double v) => '₹${v.toStringAsFixed(v % 1 == 0 ? 0 : 2)}';

/// A ticket: the discount on a brand-red stub, then who it applies to, its
/// conditions, and the code to copy.
class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.offer});

  final OfferItem offer;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : AppColors.textPrimaryLight;
    final mutedColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    // "20% OFF" -> big "20%" over a small "OFF"; anything else shown whole.
    final hasOff = offer.title.endsWith(' OFF');
    final headline = hasOff
        ? offer.title.substring(0, offer.title.length - 4)
        : offer.title;
    final words = headline.split(' ');
    final compact =
        words.length <= 2 && words.every((w) => w.characters.length <= 5);

    final conditions = [
      if (offer.minOrder > 0)
        context.l10n.offersMinOrder(_rupees(offer.minOrder)),
      if (offer.maxDiscount != null && offer.maxDiscount! > 0)
        context.l10n.offersUpToOff(_rupees(offer.maxDiscount!)),
      if (offer.firstOrderOnly) context.l10n.offersFirstOrderOnly,
    ];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: isDark ? Border.all(color: AppColors.borderDark) : null,
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 112,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(AppColors.primary, Colors.white, 0.06)!,
                    Color.lerp(AppColors.primary, Colors.black, 0.18)!,
                  ],
                ),
              ),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.15,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      headline,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: compact ? 26 : 18,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (hasOff)
                      Text(
                        context.l10n.offersOff,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      offer.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: textColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (conditions.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        conditions.join(' • '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: mutedColor,
                          fontSize: 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    _CodeBox(code: offer.code, isDark: isDark),
                    if (offer.validTill != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        context.l10n.offersValidTill(
                          _formatDate(
                            offer.validTill!,
                            context.l10n.localeName,
                          ),
                        ),
                        style: TextStyle(color: mutedColor, fontSize: 11.5),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({required this.code, required this.isDark});

  final String code;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(left: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.primaryTintDark : AppColors.primaryTint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryAlpha(0.35)),
      ),
      child: Row(
        children: [
          // Shrinks rather than truncates on 320dp / large text: a half-shown
          // code is useless to type at checkout.
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                code,
                maxLines: 1,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 14,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          InkWell(
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(10),
            ),
            onTap: () async {
              Haptics.light();
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) {
                AppSnackbar.success(
                  context,
                  context.l10n.offersCodeCopied(code),
                );
              }
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Text(
                context.l10n.offersCopy,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
