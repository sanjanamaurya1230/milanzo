class PaytmInitiateResponse {
  final String message;
  final String orderId;
  final String mid;
  final String txnAmount;
  final String custId;
  final String callbackUrl;
  final String checksum;
  final String paytmUrl;
  final String txnToken;

  const PaytmInitiateResponse({
    required this.message,
    required this.orderId,
    required this.mid,
    required this.txnAmount,
    required this.custId,
    required this.callbackUrl,
    required this.checksum,
    required this.paytmUrl,
    required this.txnToken,
  });

  factory PaytmInitiateResponse.fromJson(Map<String, dynamic> json) {
    final paytmRequest =
        (json['paytmRequest'] as Map?)?.cast<String, dynamic>() ?? const {};
    final txnAmountMap =
        (paytmRequest['txnAmount'] as Map?)?.cast<String, dynamic>() ?? const {};
    final userInfo =
        (paytmRequest['userInfo'] as Map?)?.cast<String, dynamic>() ?? const {};
    final head = (json['head'] as Map?)?.cast<String, dynamic>() ?? const {};

    return PaytmInitiateResponse(
      message: json['message'] as String? ?? '',
      orderId: json['orderId'] as String? ??
          paytmRequest['orderId'] as String? ??
          '',
      mid: paytmRequest['mid'] as String? ?? '',
      txnAmount: txnAmountMap['value']?.toString() ?? '0',
      custId: userInfo['custId']?.toString() ?? '',
      callbackUrl: paytmRequest['callbackUrl'] as String? ?? '',
      checksum: head['signature'] as String? ?? '',
      paytmUrl: json['paytmUrl'] as String? ?? '',
      txnToken: json['txnToken'] as String? ?? '',
    );
  }
}