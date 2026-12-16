import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/api_config.dart';
import '../../../core/constants/app_constants.dart';
import '../../../data/models/wallet_model.dart';
import '../../../di/account_providers.dart';
import '../../../di/network_providers.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

/// Referral stats and invite history from `GET /food/user/referrals/details`.
final referralDetailsProvider = FutureProvider.autoDispose<ReferralDetails>((
  ref,
) async {
  final account = ref.watch(accountRemoteDataSourceProvider);
  return account.getReferralDetails();
});

/// What the admin pays for a referral: [referrer] to the user who invites,
/// [referee] to the friend who joins. 0 when not set or not loaded, and then no
/// amount is shown.
typedef ReferralRewards = ({double referrer, double referee});

final referralRewardsProvider = FutureProvider<ReferralRewards>((ref) async {
  double amount(Object? v) => double.tryParse('${v ?? ''}') ?? 0;
  try {
    final data = await ref
        .watch(apiClientProvider)
        .get<Map<String, dynamic>?>(
          ApiPaths.referralSettings,
          auth: false,
          cacheTtl: const Duration(minutes: 10),
        );
    final settings = data?['referralSettings'];
    final user = settings is Map ? settings['user'] : null;
    if (user is! Map) return (referrer: 0.0, referee: 0.0);
    return (
      referrer: amount(user['referrerReward']),
      referee: amount(user['refereeReward']),
    );
  } catch (_) {
    return (referrer: 0.0, referee: 0.0);
  }
});

/// The share link carries the user's referralCode as `ref`, which verify-otp
/// credits on brand-new accounts only.
final referralShareLinkProvider = Provider<String>((ref) {
  final code = ref.watch(authViewModelProvider).value?.referralCode ?? '';
  if (code.isEmpty) return '';
  return '${AppConstants.hostUrl}/invite?ref=$code';
});
