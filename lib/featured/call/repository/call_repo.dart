import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/call/model/call_model.dart';
import 'package:dio/dio.dart';

class CallRepository {
  final ApiClient _client;
  const CallRepository(this._client);

  Future<CallRequestResult> requestCall({required int calleeId}) async {
    try {
      final response = await _client.post(
        ApiEndpoints.callRequestApiEndPoint,
        data: {'calleeId': calleeId},
      );
      return CallRequestResult.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      if (_isStatus(e, 409)) throw const CalleeBusyException();
      rethrow;
    }
  }

  /// action: 'accept' | 'decline'
  Future<CallRespondResult?> respondCall({
    required String callId,
    required String action,
  }) async {
    final response = await _client.post(
      ApiEndpoints.callRespondApiEndPoint,
      data: {'callId': callId, 'action': action},
    );
    final data = response.data as Map<String, dynamic>;
    if (action == 'accept') return CallRespondResult.fromJson(data);
    return null;
  }

  Future<void> endCall({required String callId}) async {
    await _client.post(
      ApiEndpoints.callEndApiEndPoint,
      data: {'callId': callId},
    );
  }

  bool _isStatus(Object e, int status) {
    try {
      final dynamic err = e;
      if (err.statusCode == status) return true;
    } catch (_) {}
    if (e is DioException && e.response?.statusCode == status) return true;
    return false;
  }
}