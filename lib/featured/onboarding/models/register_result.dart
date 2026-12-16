class RegisterResult {
  final String message;
  final String? userId;
  final String? authToken;

  const RegisterResult({
    required this.message,
    this.userId,
    this.authToken,
  });

  factory RegisterResult.fromJson(Map<String, dynamic> json) {
    return RegisterResult(
      message: json['message']?.toString() ?? 'Registered successfully',
      userId: json['user_id']?.toString() ?? json['userId']?.toString(),
      authToken: json['token']?.toString() ??
          json['auth_token']?.toString() ??
          json['access_token']?.toString(),
    );
  }
}