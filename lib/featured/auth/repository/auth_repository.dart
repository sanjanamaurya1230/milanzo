import 'package:date_your_love/core/errors/app_exception.dart';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/auth/model/verify_otp_result.dart';


class AuthRepository {
  final ApiClient _client;

  const AuthRepository(this._client);
  Future<String> sendOtp(String mobile) async {
    final response = await _client.post(
      ApiEndpoints.sendOtpApiEndPoint,
      data: {'mobile': mobile},
    );
    final body = response.data;
    return (body is Map && body['message'] != null)
        ? body['message'].toString()
        : 'OTP sent successfully';
  }

  Future<VerifyOtpResult> verifyOtp({
    required String mobile,
    required String otp,
    required String fcmToken,
  }) async {
    try {
      final response = await _client.post(
        ApiEndpoints.verifyOtpApiEndPoint,
        data: {
          'mobile': mobile,
          'otp': otp,
          'fcm_token': fcmToken,
        },
      );
      return VerifyOtpResult.fromJson(response.data as Map<String, dynamic>);
    } on AppException catch (e) {
      final body = e.data;
      if (body is Map<String, dynamic> && body.containsKey('isRegistered')) {
        return VerifyOtpResult.fromJson(body);
      }
      rethrow;
    }
  }
}