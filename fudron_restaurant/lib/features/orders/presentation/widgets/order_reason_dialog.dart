import 'package:flutter/material.dart';
import 'package:food_user_application/config/theme/app_colors.dart';

const _otherReason = 'Other reason';

const orderRejectReasons = [
  'Restaurant is too busy',
  'Item not available',
  'Outside delivery area',
  'Kitchen closing soon',
  'Technical issue',
  _otherReason,
];

/// Asks the restaurant why it is rejecting / cancelling an order.
Future<String?> showOrderReasonDialog(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String dismissLabel = 'Cancel',
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _OrderReasonDialog(
      title: title,
      confirmLabel: confirmLabel,
      dismissLabel: dismissLabel,
    ),
  );
}

class _OrderReasonDialog extends StatefulWidget {
  const _OrderReasonDialog({
    required this.title,
    required this.confirmLabel,
    required this.dismissLabel,
  });

  final String title;
  final String confirmLabel;
  final String dismissLabel;

  @override
  State<_OrderReasonDialog> createState() => _OrderReasonDialogState();
}

class _OrderReasonDialogState extends State<_OrderReasonDialog> {
  final _controller = TextEditingController();
  String? _selected;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _isOther => _selected == _otherReason;

  String? get _reason {
    if (_selected == null) return null;
    if (!_isOther) return _selected;
    final typed = _controller.text.trim();
    return typed.isEmpty ? null : typed;
  }

  @override
  Widget build(BuildContext context) {
    final reason = _reason;
    return AlertDialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      scrollable: true,
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'The customer will be notified and refunded per policy.',
            ),
            const SizedBox(height: 12),
            RadioGroup<String>(
              groupValue: _selected,
              onChanged: (v) => setState(() => _selected = v),
              child: Column(
                children: [
                  for (final r in orderRejectReasons)
                    RadioListTile<String>(
                      value: r,
                      title: Text(r),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                ],
              ),
            ),
            if (_isOther)
              TextField(
                controller: _controller,
                autofocus: true,
                minLines: 2,
                maxLines: 4,
                maxLength: 300,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Tell the customer why',
                  border: OutlineInputBorder(),
                  // Overrides the theme's pill-shaped borderless default, which
                  // clips the corners of a multi-line field.
                  enabledBorder: OutlineInputBorder(),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(widget.dismissLabel),
        ),
        TextButton(
          onPressed: reason == null
              ? null
              : () => Navigator.pop(context, reason),
          child: Text(
            widget.confirmLabel,
            style: TextStyle(color: reason == null ? null : AppColors.error),
          ),
        ),
      ],
    );
  }
}
