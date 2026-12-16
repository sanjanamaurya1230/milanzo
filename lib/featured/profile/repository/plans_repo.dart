import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';

class PlansRepository {
  final ApiClient _client;

  const PlansRepository(this._client);


  Future<List<Plan>> fetchPlans() async {
    final response = await _client.get(ApiEndpoints.plansListApiEndPoint);
    final parsed = PlansResponse.fromJson(response.data as Map<String, dynamic>);
    return parsed.plans;
  }
}