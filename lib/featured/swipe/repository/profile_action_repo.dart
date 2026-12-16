import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';

class ProfileActionsRepository {
  final ApiClient _client;
  const ProfileActionsRepository(this._client);

  Future<bool> blockUser(String targetUserId) async {
    final response = await _client.post(
      ApiEndpoints.profileBlockApiEndPoint,
      data: {'targetUserId': targetUserId},
    );
    final data = response.data as Map<String, dynamic>;
    return data['blocked'] == true;
  }

  Future<bool> unblockUser(String targetUserId) async {
    final response = await _client.post(
      ApiEndpoints.profileUnblockApiEndPoint,
      data: {'targetUserId': targetUserId},
    );
    final data = response.data as Map<String, dynamic>;
    return data['blocked'] == false;
  }

  Future<int?> reportUser({
    required String targetUserId,
    required String reason,
    String? details,
  }) async {
    final response = await _client.post(
      ApiEndpoints.profileReportApiEndPoint,
      data: {
        'targetUserId': targetUserId,
        'reason': reason,
        if (details != null && details.trim().isNotEmpty)
          'details': details.trim(),
      },
    );
    final data = response.data as Map<String, dynamic>;
    return data['reportId'] as int?;
  }
}