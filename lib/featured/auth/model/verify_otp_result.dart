class VerifyOtpResult {
  final String message;
  final bool isRegistered;
  final String? action;
  final String? userId;
  final String? authToken;
  final List<String> requiredFields;

  const VerifyOtpResult({
    required this.message,
    required this.isRegistered,
    this.action,
    this.userId,
    this.authToken,
    this.requiredFields = const [],
  });

  factory VerifyOtpResult.fromJson(Map<String, dynamic> json) {
    return VerifyOtpResult(
      message: json['message']?.toString() ?? '',
      isRegistered: json['isRegistered'] as bool? ?? true,
      action: json['action']?.toString(),
      userId: json['user_id']?.toString() ?? json['userId']?.toString(),
      authToken: json['token']?.toString() ??
          json['auth_token']?.toString() ??
          json['access_token']?.toString(),
      requiredFields: (json['requiredFields'] as List?)
          ?.map((e) => e.toString())
          .toList() ??
          const [],
    );
  }
}