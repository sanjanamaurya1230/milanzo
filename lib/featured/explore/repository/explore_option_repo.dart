import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart';

class ExploreOptionsRepository {
  final ApiClient _client;
  const ExploreOptionsRepository(this._client);

  Future<List<GoalOption>> fetchLookingForOptions() async {
    final response = await _client.get(ApiEndpoints.chooseListApiEndPoint);
    final data = response.data as Map<String, dynamic>;
    final list = data['lookingFor'] as List<dynamic>? ?? const [];
    return list.map((e) => GoalOption.fromJson(e as Map<String, dynamic>)).toList();
  }
}