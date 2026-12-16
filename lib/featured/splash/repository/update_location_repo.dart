import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';

class LocationUpdateResult {
  final String message;
  final double lat;
  final double lng;

  const LocationUpdateResult({
    required this.message,
    required this.lat,
    required this.lng,
  });

  factory LocationUpdateResult.fromJson(Map<String, dynamic> json) {
    return LocationUpdateResult(
      message: json['message'] as String? ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0,
    );
  }
}

class LocationRepository {
  final ApiClient _client;
  const LocationRepository(this._client);

  Future<LocationUpdateResult> updateLocation({
    required double lat,
    required double lng,
  }) async {
    final response = await _client.patch(
      ApiEndpoints.locationUpdateApiEndPoint,
      data: {
        'lat': lat,
        'lng': lng,
      },
    );

    final data = response.data as Map<String, dynamic>;
    return LocationUpdateResult.fromJson(data);
  }
}