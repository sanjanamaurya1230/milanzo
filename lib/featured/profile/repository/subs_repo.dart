import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/profile/model/paytm_response_model.dart';

class SubscriptionRepository {
  final ApiClient _client;

  const SubscriptionRepository(this._client);

  Future<PaytmInitiateResponse> subscribe(String planDurationId) async {
    final response = await _client.post(
      ApiEndpoints.subscribeApiEndPoint,
      data: {'plan_duration_id': planDurationId},
    );
    return PaytmInitiateResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}