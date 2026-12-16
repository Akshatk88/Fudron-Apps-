import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/alert_permission_flow.dart';
import '../../theme/status_colors.dart';

/// Persistent notice of every permission the offer alert is still missing.
class AlertPermissionBanner extends ConsumerWidget {
  const AlertPermissionBanner({super.key, this.padding});

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final missing = ref.watch(alertPermissionControllerProvider).value;
    if (missing == null || missing.isEmpty) return const SizedBox.shrink();

    final critical = missing.where((p) => p.isCritical).toList();
    final isSevere = critical.isNotEmpty;
    // Amber dark enough to read as text on the light banner.
    final accent = isSevere ? const Color(0xFFE23744) : StatusColors.pending;

    return Padding(
      padding: padding ?? const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Container(
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accent.withValues(alpha: 0.35)),
        ),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  isSevere ? Icons.warning_amber_rounded : Icons.info_outline,
                  color: accent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isSevere
                        ? 'You may miss new orders'
                        : 'Order alerts are not fully set up',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                      color: accent,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            for (final permission in missing)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Icon(
                        Icons.radio_button_unchecked,
                        size: 14,
                        color: Theme.of(context).hintColor,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            permission.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            permission.description,
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.3,
                              color: Theme.of(context).hintColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => ref
                          .read(alertPermissionControllerProvider.notifier)
                          .fix(permission),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(0, 32),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        foregroundColor: accent,
                      ),
                      child: const Text('Fix'),
                    ),
                  ],
                ),
              ),

            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => ref
                    .read(alertPermissionControllerProvider.notifier)
                    .runSequentially(),
                style: FilledButton.styleFrom(backgroundColor: accent),
                child: const Text('Fix all, one at a time'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
