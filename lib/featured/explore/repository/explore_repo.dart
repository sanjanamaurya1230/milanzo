import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart';

class ExploreRepository {
  final ApiClient _client;
  const ExploreRepository(this._client);

  Future<ExploreFeedResponse> fetchExplore({
    required List<int> lookingFor,
    int limit = 10,
    int offset = 0,
  }) async {
    final response = await _client.post(
      ApiEndpoints.exploreApiEndPoint,
      data: {
        'looking_for': lookingFor,
        'limit': limit,
        'offset': offset,
      },
    );
    return ExploreFeedResponse.fromJson(response.data as Map<String, dynamic>);
  }
}