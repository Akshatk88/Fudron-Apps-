import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/haptics.dart';
import '../../../core/utils/localizations.dart';
import '../../../data/models/address_model.dart';
import '../../branding/app_colors.dart';
import '../../common_widgets/app_snackbar.dart';
import '../../location/delivery_location.dart';
import '../../location/live_location_viewmodel.dart';
import '../../location/location_text.dart';
import '../../navigation/route_names.dart';
import '../screens/add_address_screen.dart';
import '../viewmodels/address_viewmodel.dart';

/// "Select delivery address": use the live location, pick one of the saved
/// addresses, or add a new one.
class AddressSelectionSheet extends ConsumerStatefulWidget {
  const AddressSelectionSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      // Keeps the sheet clear of the status bar / notch at the top.
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddressSelectionSheet(),
    );
  }

  @override
  ConsumerState<AddressSelectionSheet> createState() =>
      _AddressSelectionSheetState();
}

class _AddressSelectionSheetState extends ConsumerState<AddressSelectionSheet> {
  /// The address currently being switched to, so its row can show progress and
  /// a second tap is ignored.
  String? _busyId;

  Future<void> _selectSaved(AddressModel address) async {
    if (_busyId != null) return;
    Haptics.light();

    final notifier = ref.read(addressViewModelProvider.notifier);
    if (!address.isDefault) {
      setState(() => _busyId = address.id);
      final ok = await notifier.setDefaultAddress(address.id);
      if (!mounted) return;
      setState(() => _busyId = null);
      if (!ok) {
        Haptics.error();
        AppSnackbar.error(
          context,
          notifier.error ?? context.l10n.addressCouldNotSwitch,
        );
        return;
      }
    }

    await ref
        .read(deliveryLocationSourceProvider.notifier)
        .set(DeliveryLocationSource.saved);
    if (!mounted) return;
    Haptics.success();
    Navigator.of(context).pop();
  }

  Future<void> _useCurrentLocation() async {
    if (_busyId != null) return;
    Haptics.light();

    // Taken before the sheet closes — the sheet's own `ref` is gone after.
    final source = ref.read(deliveryLocationSourceProvider.notifier);
    final live = ref.read(liveLocationProvider.notifier);
    final status = ref.read(liveLocationProvider).status;

    await source.set(DeliveryLocationSource.live);
    if (!mounted) return;
    Navigator.of(context).pop();

    // Re-ask for permission / open the right setting when location is off,
    // otherwise just take a fresh fix.
    final blocked =
        status == LiveLocationStatus.permissionDenied ||
        status == LiveLocationStatus.permissionBlocked ||
        status == LiveLocationStatus.serviceOff;
    unawaited(blocked ? live.resolve() : live.refresh(userInitiated: true));
  }

  Future<void> _addNewAddress() async {
    if (_busyId != null) return;
    Haptics.light();

    final container = ProviderScope.containerOf(context);
    final router = GoRouter.of(context);
    Navigator.of(context).pop();

    final result = await router.push<dynamic>(
      RouteNames.addAddress,
      extra: AddAddressScreen.returnResultExtra,
    );
    if (result == null) return; // backed out without saving

    // The add screen has already saved it.
    final notifier = container.read(addressViewModelProvider.notifier);
    final saved = container.read(addressViewModelProvider);
    final newestId =
        notifier.lastAddedId ?? (saved.isEmpty ? null : saved.last.id);
    if (newestId == null) return;
    final ok = await notifier.setDefaultAddress(newestId);
    if (ok) {
      await container
          .read(deliveryLocationSourceProvider.notifier)
          .set(DeliveryLocationSource.saved);
    }
  }

  IconData _iconFor(AddressModel a) {
    switch (a.type.toLowerCase()) {
      case 'home':
        return Icons.home_rounded;
      case 'office':
      case 'work':
        return Icons.work_rounded;
      default:
        return Icons.location_on_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final media = MediaQuery.of(context);
    final textColor = isDark ? Colors.white : const Color(0xFF1E1E1E);
    final mutedColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    final addresses = ref.watch(addressViewModelProvider);
    final source = ref.watch(deliveryLocationSourceProvider);
    final live = ref.watch(liveLocationProvider);
    final liveText = LocationText.forLive(live);

    final usingLive =
        source == DeliveryLocationSource.live || addresses.isEmpty;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + media.viewPadding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.borderDark
                      : const Color(0xFFDDDDDD),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.addressSelectDeliveryAddress,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: textColor,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.close_rounded, color: mutedColor),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 8),

            _OptionTile(
              icon: Icons.my_location_rounded,
              title: context.l10n.addressUseCurrentLocationLower,
              subtitle: liveText.title == context.l10n.locationLocatingYou
                  ? liveText.subtitle
                  : '${liveText.title} · ${liveText.subtitle}',
              selected: usingLive,
              isDark: isDark,
              onTap: _useCurrentLocation,
            ),

            const SizedBox(height: 16),
            Text(
              context.l10n.addressSavedAddressesCaps,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: mutedColor,
              ),
            ),
            const SizedBox(height: 8),

            Flexible(
              child: addresses.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        context.l10n.addressNoSavedAddresses,
                        style: TextStyle(fontSize: 14, color: mutedColor),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: EdgeInsets.zero,
                      itemCount: addresses.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final a = addresses[i];
                        final selected =
                            source == DeliveryLocationSource.saved &&
                            a.isDefault;
                        return _OptionTile(
                          icon: _iconFor(a),
                          title: a.title.isNotEmpty ? a.title : a.type,
                          subtitle: a.fullAddress,
                          selected: selected,
                          busy: _busyId == a.id,
                          isDark: isDark,
                          onTap: () => _selectSaved(a),
                        );
                      },
                    ),
            ),

            const SizedBox(height: 14),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: double.infinity,
                minHeight: 50,
              ),
              child: OutlinedButton.icon(
                onPressed: _addNewAddress,
                icon: Icon(Icons.add_rounded, color: AppColors.primary),
                label: Text(
                  context.l10n.addressAddNewAddress,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.primary, width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One selectable row: icon, title, address text, and a radio on the right.
class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.isDark,
    required this.onTap,
    this.busy = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool busy;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : const Color(0xFF1E1E1E);
    final mutedColor = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;

    return Material(
      color: selected
          ? (isDark ? AppColors.primaryTintDark : AppColors.primaryTint)
          : (isDark ? AppColors.cardDark : const Color(0xFFF7F7F8)),
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: busy ? null : onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? AppColors.primary : Colors.transparent,
              width: 1.4,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: isDark ? AppColors.surfaceDark : Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        color: mutedColor,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 24,
                height: 24,
                child: busy
                    ? const Padding(
                        padding: EdgeInsets.all(3),
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Icon(
                        selected
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked_rounded,
                        color: selected ? AppColors.primary : mutedColor,
                        size: 24,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
