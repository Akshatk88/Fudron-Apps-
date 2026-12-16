/// Turns the internal order ids some server texts carry into something a
/// restaurant can read.
library;

/// "order" (optionally "order id"), an optional "#", then a 24-hex Mongo id.
final RegExp _orderMention = RegExp(
  r'\b(order)(\s+id)?(\s*#\s*|\s+)([0-9a-fA-F]{24})\b',
  caseSensitive: false,
);

/// A 24-hex Mongo id on its own, optionally behind a "#".
final RegExp _bareMongoId = RegExp(r'#?\b([0-9a-fA-F]{24})\b');

/// Every 24-hex id in [text], lower-cased.
Set<String> mongoIdsIn(String text) =>
    _bareMongoId.allMatches(text).map((m) => m.group(1)!.toLowerCase()).toSet();

/// [text] with every order id replaced by the order's code from [codeFor]
/// ("Order #FOD-123456 …").
String humanizeOrderReferences(
  String text, {
  String? Function(String mongoId)? codeFor,
}) {
  if (text.isEmpty) return text;
  String? code(String id) {
    final value = codeFor?.call(id.toLowerCase())?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  var out = text.replaceAllMapped(_orderMention, (m) {
    final known = code(m.group(4)!);
    if (known != null) {
      final label = known.startsWith('#') ? known : '#$known';
      return '${m.group(1)}${m.group(2) ?? ''} $label';
    }
    return _startsSentence(text, m.start) ? 'Your order' : 'your order';
  });

  out = out.replaceAllMapped(_bareMongoId, (m) {
    final known = code(m.group(1)!);
    if (known == null) return m.group(0)!;
    return known.startsWith('#') ? known : '#$known';
  });
  return out;
}

bool _startsSentence(String text, int index) {
  final before = text.substring(0, index).trimRight();
  if (before.isEmpty) return true;
  final last = before[before.length - 1];
  return last == '.' ||
      last == '!' ||
      last == '?' ||
      last == ':' ||
      text.substring(0, index).endsWith('\n');
}

/// Order codes (`#FOD-…`) already learnt this session, by lower-case Mongo id.
class OrderCodeCache {
  OrderCodeCache._();

  static final Map<String, String> _codes = {};

  static String? lookup(String mongoId) {
    final code = _codes[mongoId.toLowerCase()];
    return (code == null || code.isEmpty) ? null : code;
  }

  static void remember(String mongoId, String code) {
    final id = mongoId.trim().toLowerCase();
    final value = code.trim();
    if (id.length != 24 || value.isEmpty) return;
    _codes[id] = value;
  }

  /// For tests.
  static void clear() => _codes.clear();
}
