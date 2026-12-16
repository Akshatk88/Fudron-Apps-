import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/api_config.dart';
import '../../di/network_providers.dart';

/// The support phone and email the admin set in the admin panel (Business
/// Settings → company phone and email).
class SupportContactInfo {
  const SupportContactInfo({
    required this.countryCode,
    required this.phone,
    required this.email,
  });

  final String countryCode;
  final String phone;
  final String email;
}

/// Loads the admin's support phone and email from the public business settings
/// (admin panel → Business Settings → company phone and email).
final supportContactProvider = FutureProvider<SupportContactInfo>((ref) async {
  try {
    final data = await ref
        .watch(apiClientProvider)
        .get<Map<String, dynamic>>(
          ApiPaths.businessSettings,
          auth: false,
          cacheTtl: const Duration(minutes: 10),
        );
    final phone = data['phone'];
    final number = (phone is Map ? phone['number'] : phone)?.toString().trim();
    final code = (phone is Map ? phone['countryCode'] : null)
        ?.toString()
        .trim();
    final email = data['email']?.toString().trim();
    return SupportContactInfo(
      countryCode: code ?? '',
      phone: number ?? '',
      email: email ?? '',
    );
  } catch (_) {
    return SupportContact.none;
  }
});

/// Support contact shown on Help & Support, About, Privacy Policy and Terms.
class SupportContact {
  const SupportContact._();

  static const none = SupportContactInfo(countryCode: '', phone: '', email: '');

  static SupportContactInfo _current = none;

  static String get countryCode => _current.countryCode;
  static String get phone => _current.phone;
  static String get email => _current.email;

  static bool get hasPhone => phone.isNotEmpty;
  static bool get hasEmail => email.isNotEmpty;
  static bool get isEmpty => !hasPhone && !hasEmail;

  static void watch(WidgetRef ref) {
    _current = ref.watch(supportContactProvider).value ?? _current;
  }
}
