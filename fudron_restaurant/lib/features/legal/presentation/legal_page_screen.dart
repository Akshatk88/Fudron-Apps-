import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:food_user_application/core/network/api_exception.dart';
import 'package:food_user_application/core/utils/responsive.dart';
import 'package:food_user_application/features/legal/data/legal_repository.dart';

/// Terms of Use / Privacy Policy, written by the admin.
class LegalPageScreen extends ConsumerWidget {
  const LegalPageScreen({
    super.key,
    required this.pageKey,
    required this.title,
  });

  /// `terms` or `privacy`.
  final String pageKey;
  final String title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(legalPageProvider(pageKey));
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: page.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  apiErrorMessage(error, 'Failed to load this page.'),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => ref.invalidate(legalPageProvider(pageKey)),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (text) => text.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    '$title has not been published yet.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : SingleChildScrollView(
                child: ResponsiveCenter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(text, style: const TextStyle(height: 1.5)),
                  ),
                ),
              ),
      ),
    );
  }
}
