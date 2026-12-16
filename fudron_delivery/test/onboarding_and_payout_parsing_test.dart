import 'package:flutter_test/flutter_test.dart';
import 'package:food_user_application/features/auth/data/models/auth_verify_result.dart';
import 'package:food_user_application/features/wallet/data/models/withdrawal_record.dart';

void main() {
  group('AuthVerifyResult (POST /food/auth/delivery/verify-otp)', () {
    test(
      'rejected partner carries partnerId, date and the previous snapshot',
      () {
        final r = AuthVerifyResult.fromJson({
          'pendingApproval': true,
          'isRejected': true,
          'rejectionReason': 'Aadhaar photo blurry',
          'rejectedAt': '2026-12-05T10:00:00.000Z',
          'rejectedBy': null,
          'partnerId': '665f00000000000000000001',
          'phone': '9999999999',
          'latestSubmissionId': '665f00000000000000000002',
          'rejectedSubmission': {
            'submissionId': '665f00000000000000000002',
            'submissionNumber': 1,
            'snapshot': {
              'name': 'Ravi',
              'zoneId': '665f00000000000000000003',
              'serviceAreaId': '',
              'profilePhoto': '/uploads/food/delivery/profile/a.webp',
              'driverVehicles': [
                {
                  'id': 'v1',
                  'vehicleName': 'Bike',
                  'vehicleNumber': 'MH12AB1234',
                },
              ],
            },
          },
          'message': 'Your application was rejected.',
        });
        expect(r.isRejected, isTrue);
        expect(r.pendingApproval, isTrue);
        expect(r.isLoggedIn, isFalse);
        expect(r.partnerId, '665f00000000000000000001');
        expect(r.rejectedAt, DateTime.utc(2026, 12, 5, 10).toLocal());
        expect(r.rejectedSnapshot?['zoneId'], '665f00000000000000000003');
        expect((r.rejectedSnapshot?['driverVehicles'] as List).length, 1);
      },
    );

    test('rejected without a submission and the under-review branch', () {
      final rejected = AuthVerifyResult.fromJson({
        'pendingApproval': true,
        'isRejected': true,
        'rejectedAt': null,
        'partnerId': '',
        'rejectedSubmission': null,
      });
      expect(rejected.rejectedSnapshot, isNull);
      expect(rejected.rejectedAt, isNull);
      expect(rejected.partnerId, isNull);

      final pending = AuthVerifyResult.fromJson({
        'pendingApproval': true,
        'isRejected': false,
        'rejectionReason': null,
        'rejectedAt': null,
      });
      expect(pending.isRejected, isFalse);
      expect(pending.rejectedSnapshot, isNull);
    });
  });

  group('WithdrawalRecord (GET /food/delivery/wallet?type=withdrawal)', () {
    Map<String, dynamic> data(List<Map<String, dynamic>> txs) => {
      'wallet': {'pocketBalance': 10, 'transactions': txs},
    };

    test('approved with proof, rejected with reason, pending', () {
      final list = WithdrawalRecord.listFromWalletData(
        data([
          {
            'id': 'w1',
            '_id': 'w1',
            'type': 'withdrawal',
            'amount': 500,
            'status': 'Completed',
            'date': '2026-12-01T08:00:00.000Z',
            'createdAt': '2026-12-01T08:00:00.000Z',
            'processedAt': '2026-12-02T09:30:00.000Z',
            'rejectionReason': '',
            'paymentProof': '/uploads/food/withdrawals/proof/x.webp',
            'description': 'Withdrawal Request - bank_transfer',
          },
          {
            'id': 'w2',
            'type': 'rejection',
            'amount': 120.5,
            'status': 'Rejected',
            'createdAt': '2026-11-20T08:00:00.000Z',
            'processedAt': '2026-11-21T08:00:00.000Z',
            'rejectionReason': 'Bank details mismatch',
            'paymentProof': '',
          },
          {
            'id': 'w3',
            'amount': '75',
            'status': 'Pending',
            'createdAt': '2026-12-06T08:00:00.000Z',
            'processedAt': null,
            'rejectionReason': '',
            'paymentProof': '',
          },
        ]),
      );
      expect(list, hasLength(3));

      expect(list[0].isCompleted, isTrue);
      expect(list[0].amount, 500);
      expect(list[0].hasPaymentProof, isTrue);
      expect(list[0].paymentProof, '/uploads/food/withdrawals/proof/x.webp');
      expect(list[0].processedAt, DateTime.utc(2026, 12, 2, 9, 30).toLocal());

      expect(list[1].isRejected, isTrue);
      expect(list[1].rejectionReason, 'Bank details mismatch');
      expect(list[1].hasPaymentProof, isFalse);
      expect(list[1].date, DateTime.utc(2026, 11, 20, 8).toLocal());

      expect(list[2].isPending, isTrue);
      expect(list[2].amount, 75);
      expect(list[2].processedAt, isNull);
    });

    test('older rows without the new fields and an empty list', () {
      final list = WithdrawalRecord.listFromWalletData(
        data([
          {
            '_id': 'old',
            'amount': 10,
            'status': 'Completed',
            'createdAt': '2026-01-01T00:00:00Z',
          },
        ]),
      );
      expect(list.single.id, 'old');
      expect(list.single.hasPaymentProof, isFalse);
      expect(list.single.rejectionReason, '');

      expect(
        WithdrawalRecord.listFromWalletData({
          'wallet': {'transactions': []},
        }),
        isEmpty,
      );
      expect(WithdrawalRecord.listFromWalletData({'wallet': {}}), isEmpty);
    });
  });
}
