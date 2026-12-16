import 'package:flutter/services.dart';

/// Typing filter for a person's name: letters and spaces only.
final List<TextInputFormatter> nameInputFormatters = [
  FilteringTextInputFormatter.allow(RegExp(r'[\p{L}\p{M} ]', unicode: true)),
  LengthLimitingTextInputFormatter(200),
];
