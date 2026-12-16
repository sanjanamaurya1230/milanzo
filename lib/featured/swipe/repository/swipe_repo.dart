import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart';
import 'package:dio/dio.dart';

class SwipeLimitReachedException implements Exception {
  final String message;
  final SwipeLimitInfo limitInfo;
  const SwipeLimitReachedException(this.message, this.limitInfo);
}

class SwipeRepository {
  final ApiClient _client;

  const SwipeRepository(this._client);

  Future<SwipeFeedResponse> fetchSwipeFeed() async {
    final response = await _client.get(ApiEndpoints.swipeApiEndPoint);
    return SwipeFeedResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<SwipeActionResponse> sendSwipeAction({
    required String likeeId,
    required String status,
  }) async {
    try {
      final response = await _client.post(
        ApiEndpoints.swipeLikeApiEndPoint,
        data: {
          'likee_id': int.tryParse(likeeId) ?? 0,
          'status': status,
        },
      );
      return SwipeActionResponse.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      final limitException = _tryExtractLimitException(e);
      if (limitException != null) throw limitException;
      rethrow;
    }
  }

  SwipeLimitReachedException? _tryExtractLimitException(Object e) {
    int? statusCode;
    Map<String, dynamic>? body;

    // Try our own AppException-family shape: `.statusCode` and `.data`.
    try {
      final dynamic err = e;
      final dynamic sc = err.statusCode;
      if (sc is int) statusCode = sc;
    } catch (_) {}

    try {
      final dynamic err = e;
      final dynamic rawData = err.data;
      if (rawData is Map) body = rawData.cast<String, dynamic>();
    } catch (_) {}

    // Fallback: raw DioException, in case it wasn't wrapped.
    if ((statusCode == null || body == null) && e is DioException) {
      statusCode ??= e.response?.statusCode;
      final rawData = e.response?.data;
      if (rawData is Map) body ??= rawData.cast<String, dynamic>();
    }

    if (statusCode != 403 || body == null) return null;

    final code = body['code'] as String?;
    final limitInfoJson = (body['limitInfo'] as Map?)?.cast<String, dynamic>();
    if (limitInfoJson == null) return null;

    if (code == 'LIKE_LIMIT_REACHED' || code == 'SUPERLIKE_LIMIT_REACHED') {
      return SwipeLimitReachedException(
        body['message'] as String? ?? 'Daily limit reached',
        SwipeLimitInfo.fromJson(limitInfoJson),
      );
    }
    return null;
  }
}