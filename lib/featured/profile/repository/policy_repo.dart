import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/profile/model/policy_model.dart';

class PoliciesRepository {
  final ApiClient _client;

  const PoliciesRepository(this._client);

  Future<PoliciesModel> fetchPolicies() async {
    final response = await _client.get(ApiEndpoints.configApiEndPoint);
    return PoliciesModel.fromJson(response.data as Map<String, dynamic>);
  }
}