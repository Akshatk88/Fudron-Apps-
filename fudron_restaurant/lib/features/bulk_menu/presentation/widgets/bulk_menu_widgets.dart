import 'package:flutter/material.dart';
import 'package:food_user_application/config/theme/app_colors.dart';
import 'package:food_user_application/features/bulk_menu/domain/bulk_menu_models.dart';

bool _isDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color bulkSecondaryText(BuildContext context) => _isDark(context)
    ? AppColors.textSecondaryDark
    : AppColors.textSecondaryLight;

/// Rounded card matching the app's surfaces.
class BulkCard extends StatelessWidget {
  const BulkCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: dark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: child,
    );
  }
}

class BulkSectionTitle extends StatelessWidget {
  const BulkSectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Red (error), amber (warning) or neutral (info) message strip.
class BulkBanner extends StatelessWidget {
  const BulkBanner.error(this.message, {super.key, this.onClose})
    : color = AppColors.errorDeep,
      soft = AppColors.errorSoft,
      icon = Icons.error_outline_rounded;

  const BulkBanner.warning(this.message, {super.key, this.onClose})
    : color = AppColors.warning,
      soft = AppColors.warningSoft,
      icon = Icons.warning_amber_rounded;

  const BulkBanner.info(this.message, {super.key, this.onClose})
    : color = AppColors.brandNeutral,
      soft = AppColors.neutral100,
      icon = Icons.info_outline_rounded;

  final String message;
  final Color color;
  final Color soft;
  final IconData icon;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: dark ? color.withValues(alpha: 0.16) : soft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                message,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.35,
                  color: dark ? AppColors.textPrimaryDark : AppColors.textDark,
                ),
              ),
            ),
          ),
          if (onClose != null)
            InkWell(
              onTap: onClose,
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(Icons.close, size: 18, color: color),
              ),
            ),
        ],
      ),
    );
  }
}

/// A number with a label, used for the summary / result counters.
class BulkStatTile extends StatelessWidget {
  const BulkStatTile({
    super.key,
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: dark ? AppColors.darkContainer : AppColors.secondarySurfaceLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$value',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: c,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: bulkSecondaryText(context)),
          ),
        ],
      ),
    );
  }
}

/// A row of [BulkStatTile]s that share the width equally.
class BulkStatRow extends StatelessWidget {
  const BulkStatRow({super.key, required this.tiles});

  final List<BulkStatTile> tiles;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(child: tiles[i]),
        ],
      ],
    );
  }
}

({Color color, String label}) bulkRowBadge(BulkRow row) {
  switch (row.status) {
    case 'invalid':
      return (color: AppColors.errorDeep, label: 'Invalid');
    case 'failed':
      return (color: AppColors.errorDeep, label: 'Failed');
    case 'skipped':
      return (color: AppColors.warning, label: 'Skipped');
    case 'success':
      return (color: AppColors.successDeep, label: 'Imported');
    case 'processing':
      return (color: AppColors.brandNeutral, label: 'Importing');
  }
  if (row.isDuplicate) {
    return (color: AppColors.warning, label: 'Duplicate');
  }
  return (color: AppColors.successDeep, label: 'Valid');
}

/// One Excel row: code, name, row number and the server's error / warnings.
class BulkRowTile extends StatelessWidget {
  const BulkRowTile({super.key, required this.row});

  final BulkRow row;

  @override
  Widget build(BuildContext context) {
    final dark = _isDark(context);
    final badge = bulkRowBadge(row);
    final secondary = bulkSecondaryText(context);
    final showWarnings = row.warnings.isNotEmpty && !row.isInvalid;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: dark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
        border: Border(
          left: BorderSide(color: badge.color, width: 4),
          top: BorderSide(
            color: dark ? AppColors.borderDark : AppColors.borderLight,
          ),
          right: BorderSide(
            color: dark ? AppColors.borderDark : AppColors.borderLight,
          ),
          bottom: BorderSide(
            color: dark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  row.name.isNotEmpty ? row.name : '(no name)',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: badge.color.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge.label,
                  style: TextStyle(
                    color: badge.color,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              'Row ${row.rowNumber}',
              row.isAddon ? 'Add-on' : 'Food',
              if (row.code.isNotEmpty) 'Code ${row.code}',
            ].join('  ·  '),
            style: TextStyle(fontSize: 12, color: secondary),
          ),
          if (row.errorMessage.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              row.errorMessage,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.35,
                color: row.isSkipped ? AppColors.warning : AppColors.errorDeep,
              ),
            ),
          ],
          if (showWarnings)
            for (final w in row.warnings) ...[
              const SizedBox(height: 4),
              Text(
                w,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: AppColors.warning,
                ),
              ),
            ],
        ],
      ),
    );
  }
}
