import '../repository/wallet_repository.dart';
import '../../data/models/wallet_model.dart';

class WalletService {
  final WalletRepository _repository;

  const WalletService(this._repository);

  Future<WalletModel> fetchWalletData() => _repository.getWallet();

  Future<CashbackHistory> fetchCashbackHistory() =>
      _repository.getCashbackHistory();

  Future<RefundHistory> fetchRefundHistory() => _repository.getRefundHistory();

  Future<CashbackSettings> fetchCashbackSettings() =>
      _repository.getCashbackSettings();

  /// Business validation for top up amount.
  bool isValidTopupAmount(double amount) {
    return amount >= 10 && amount <= 50000;
  }

  Future<PayLaterAccount> fetchPayLaterAccount() =>
      _repository.getPayLaterAccount();

  Future<PayLaterAccount> repayPayLaterFromWallet() =>
      _repository.repayPayLaterFromWallet();

  Future<Map<String, dynamic>> startPayLaterRazorpayRepayment() =>
      _repository.startPayLaterRazorpayRepayment();

  Future<PayLaterAccount> verifyPayLaterRazorpayRepayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) => _repository.verifyPayLaterRazorpayRepayment(
    razorpayOrderId: razorpayOrderId,
    razorpayPaymentId: razorpayPaymentId,
    razorpaySignature: razorpaySignature,
  );
}
