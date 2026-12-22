import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/swipe/model/banner_model.dart';

class BannerRepository {
  final ApiClient _client;

  const BannerRepository(this._client);

  Future<PromoBanner?> fetchActiveBanner() async {
    final response = await _client.get(
      ApiEndpoints.bannersApiEndPoint,
      queryParameters: const {'active': 1},
    );

    final body = response.data;
    if (body is! Map<String, dynamic>) return null;
    if (body['success'] == false) return null;

    final rawActive = body['activeBanner'];
    if (rawActive is Map<String, dynamic>) {
      final banner = PromoBanner.fromJson(rawActive);
      if (banner.isActive && banner.title.isNotEmpty) {
        return banner;
      }
    }

    final rawList = body['banners'];
    if (rawList is List) {
      for (final item in rawList) {
        if (item is Map<String, dynamic>) {
          final banner = PromoBanner.fromJson(item);
          if (banner.isActive && banner.title.isNotEmpty) {
            return banner;
          }
        }
      }
    }

    return null;
  }
}
