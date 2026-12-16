import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/like/model/liked_user_model.dart';

class LikesResponse {
  final List<LikedUser> likedUsers;
  final bool isPlanActive;
  const LikesResponse({required this.likedUsers, required this.isPlanActive});

  factory LikesResponse.fromJson(Map<String, dynamic> json) {
    final raw = json['likedUsers'] as List? ?? const [];
    return LikesResponse(
      likedUsers: raw
          .whereType<Map>()
          .map((e) => LikedUser.fromJson(e.cast<String, dynamic>()))
          .toList(),
      isPlanActive: json['isPlanActive'] as bool? ?? false,
    );
  }
}

class LikesRepository {
  final ApiClient _client;
  const LikesRepository(this._client);

  Future<LikesResponse> fetchLikes() async {
    final response = await _client.get(ApiEndpoints.likeListApiEndPoint);
    final body = response.data as Map<String, dynamic>;
    return LikesResponse.fromJson(body);
  }
}