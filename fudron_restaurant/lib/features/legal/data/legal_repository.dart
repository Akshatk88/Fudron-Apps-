import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/dio_client.dart';

/// The admin's page text (`GET /food/pages/:key?role=restaurant`, public, the
/// same call as the web restaurant panel) as plain text.
final legalPageProvider = FutureProvider.autoDispose.family<String, String>((
  ref,
  key,
) async {
  final response = await ref
      .read(dioProvider)
      .get('/food/pages/$key', queryParameters: {'role': 'restaurant'});
  final body = response.data;
  // The client leaves `{success, data: null}` as null for an unwritten page.
  return body is Map ? htmlToPlainText((body['content'] ?? '').toString()) : '';
});

/// The editor's simple HTML (headings, paragraphs, lists) as readable text.
String htmlToPlainText(String html) {
  return html
      .replaceAll(RegExp(r'\s+'), ' ')
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '• ')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(r'</(p|div|h[1-6]|li|ul|ol)>', caseSensitive: false),
        '\n',
      )
      .replaceAll(RegExp(r'<[^>]+>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&#39;', "'")
      .replaceAll('&amp;', '&')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}
