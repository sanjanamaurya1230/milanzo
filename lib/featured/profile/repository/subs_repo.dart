import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/featured/profile/model/paytm_response_model.dart';
import 'package:flutter/foundation.dart';

class SubscriptionRepository {
  final ApiClient _client;

  const SubscriptionRepository(this._client);

  Future<PaytmInitiateResponse> subscribe(String planDurationId) async {
    final response = await _client.post(
      ApiEndpoints.subscribeApiEndPoint,
      data: {'plan_duration_id': planDurationId},
    );
    AppLogger.info('SUBSCRIBE API [${response.statusCode}]: ${response.data}');
    debugPrint('SUBSCRIBE API [${response.statusCode}]: ${response.data}');
    return PaytmInitiateResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}