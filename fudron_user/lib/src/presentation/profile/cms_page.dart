import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../core/config/api_config.dart';
import '../../core/error/failures.dart';
import '../../core/utils/localizations.dart';
import '../../di/network_providers.dart';
import '../branding/app_colors.dart';

/// A page the admin writes in the admin panel (terms, privacy, support…).
class CmsPage {
  const CmsPage({this.content = '', this.faqs = const []});

  /// The page text, already converted from the admin editor's HTML.
  final String content;
  final List<CmsFaq> faqs;

  factory CmsPage.fromApi(Map<String, dynamic> json) => CmsPage(
    content: htmlToPlainText((json['content'] ?? '').toString()),
    faqs: CmsFaq.listFrom(json['faqs']),
  );
}

class CmsFaq {
  const CmsFaq({required this.question, required this.answer});

  final String question;
  final String answer;

  static List<CmsFaq> listFrom(Object? raw) => [
    if (raw is List)
      for (final e in raw)
        if (e is Map)
          if ((e['question'] ?? '').toString().trim() case final q
              when q.isNotEmpty)
            CmsFaq(
              question: q,
              answer: htmlToPlainText((e['answer'] ?? '').toString()),
            ),
  ];
}

/// `GET /food/pages/<key>?role=user`.
final cmsPageProvider = FutureProvider.family<CmsPage?, String>((
  ref,
  key,
) async {
  try {
    final data = await ref
        .watch(apiClientProvider)
        .get<Map<String, dynamic>?>(
          ApiPaths.cmsPage(key),
          query: const {'role': 'user'},
          auth: false,
          cacheTtl: const Duration(minutes: 10),
        );
    return data == null ? null : CmsPage.fromApi(data);
  } on NotFoundFailure {
    return null;
  }
});

/// The public marketing page: holds the general FAQs and the company stats the
/// admin publishes on the website.
final marketingPageProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  try {
    return await ref
            .watch(apiClientProvider)
            .get<Map<String, dynamic>?>(
              ApiPaths.marketingPage,
              auth: false,
              cacheTtl: const Duration(minutes: 10),
            ) ??
        const {};
  } catch (_) {
    return const {};
  }
});

/// FAQs from the admin's support page, else the ones on the public website.
final faqsProvider = FutureProvider<List<CmsFaq>>((ref) async {
  try {
    final support = await ref.watch(cmsPageProvider('support').future);
    if (support != null && support.faqs.isNotEmpty) return support.faqs;
  } catch (_) {
    // Fall through to the website's FAQs.
  }
  return CmsFaq.listFrom(
    (await ref.watch(marketingPageProvider.future))['faqs'],
  );
});

/// The admin editor saves HTML; the app shows it as text with line breaks and
/// bullets kept.
String htmlToPlainText(String html) {
  const entities = {
    'nbsp': ' ',
    'lt': '<',
    'gt': '>',
    'quot': '"',
    'apos': "'",
    'rsquo': '’',
    'lsquo': '‘',
    'rdquo': '”',
    'ldquo': '“',
    'ndash': '–',
    'mdash': '—',
    'bull': '•',
    'hellip': '…',
    'copy': '©',
    'amp': '&',
  };
  return html
      .replaceAll(
        RegExp(r'<(style|script)[^>]*>[\s\S]*?</\1>', caseSensitive: false),
        '',
      )
      .replaceAll(RegExp(r'<li[^>]*>', caseSensitive: false), '\n• ')
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(
        RegExp(r'</(p|div|h[1-6]|ul|ol|tr)>', caseSensitive: false),
        '\n\n',
      )
      .replaceAll(RegExp(r'<[a-zA-Z/!][^>]*>'), '')
      .replaceAllMapped(RegExp(r'&(#x?[0-9a-fA-F]+|[a-z]+);'), (m) {
        final name = m[1]!;
        if (!name.startsWith('#')) return entities[name] ?? m[0]!;
        final code = name.startsWith('#x')
            ? int.tryParse(name.substring(2), radix: 16)
            : int.tryParse(name.substring(1));
        return code == null || code > 0x10FFFF
            ? m[0]!
            : String.fromCharCode(code);
      })
      .replaceAll(RegExp(r'[ \t\u00A0]+'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
}

/// The admin's text for [pageKey] in a card, with loading, failure and "not
/// written yet" states.
class CmsPageCard extends ConsumerWidget {
  const CmsPageCard({super.key, required this.pageKey});

  final String pageKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(cmsPageProvider(pageKey));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary = isDark
        ? AppColors.textSecondaryDark
        : AppColors.textSecondaryLight;
    final bodyStyle = TextStyle(
      fontSize: 12.5.sp,
      height: 1.5,
      color: secondary,
    );

    final Widget child;
    if (page.hasValue) {
      final content = page.value?.content ?? '';
      child = content.isEmpty
          ? Text(
              context.l10n.cmsNoContent,
              textAlign: TextAlign.center,
              style: bodyStyle,
            )
          : SelectableText(content, style: bodyStyle);
    } else if (page.hasError) {
      child = Column(
        children: [
          Text(
            context.l10n.somethingWentWrong,
            textAlign: TextAlign.center,
            style: bodyStyle,
          ),
          TextButton(
            onPressed: () => ref.invalidate(cmsPageProvider(pageKey)),
            child: Text(context.l10n.retry),
          ),
        ],
      );
    } else {
      child = const Center(child: CircularProgressIndicator());
    }

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(16.r),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isDark ? AppColors.borderDark : const Color(0xFFEEEEEE),
        ),
      ),
      child: child,
    );
  }
}
