import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/swipe/model/match_model.dart';

class MatchesRepository {
  final ApiClient _client;
  const MatchesRepository(this._client);

  Future<MatchesResponse> fetchMatches() async {
    final response = await _client.get(ApiEndpoints.matchesApiEndPoint);
    return MatchesResponse.fromJson(response.data as Map<String, dynamic>);
  }
}