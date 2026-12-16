import 'package:flutter/material.dart';

/// Owns a [TextEditingController] for exactly as long as the widget below it
/// exists, then disposes it.
class ControllerScope extends StatefulWidget {
  const ControllerScope({super.key, this.text, required this.builder});

  /// Initial text of the controller.
  final String? text;

  final Widget Function(BuildContext context, TextEditingController controller)
  builder;

  @override
  State<ControllerScope> createState() => _ControllerScopeState();
}

class _ControllerScopeState extends State<ControllerScope> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.text,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _controller);
}
