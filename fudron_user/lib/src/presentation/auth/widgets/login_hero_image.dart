import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/api_config.dart';
import '../../../di/network_providers.dart';
import '../../common_widgets/smart_image.dart';

/// Login banner the admin uploaded (Business Settings → login banner).
final _loginBannerProvider = FutureProvider<String>((ref) async {
  try {
    final data = await ref
        .watch(apiClientProvider)
        .get<Map<String, dynamic>>(
          ApiPaths.businessSettings,
          auth: false,
          cacheTtl: const Duration(minutes: 10),
        );
    final banner = data['loginBanner'];
    return ApiConfig.resolveMedia(
      (banner is Map ? banner['url'] : banner)?.toString(),
    );
  } catch (_) {
    return '';
  }
});

/// The picture on top of the login and OTP screens: the admin's login banner,
/// or a decorative food photo until one is uploaded.
class LoginHeroImage extends ConsumerWidget {
  const LoginHeroImage({super.key});

  static const _decorative = SmartImage(
    url:
        'https://images.unsplash.com/photo-1504674900247-0877df9cc836?auto=format&fit=crop&q=80&w=800',
    category: ImageCategory.food,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final banner = ref.watch(_loginBannerProvider).value ?? '';
    return banner.isEmpty
        ? _decorative
        : SmartImage(
            url: banner,
            category: ImageCategory.food,
            fallback: (_) => _decorative,
          );
  }
}
