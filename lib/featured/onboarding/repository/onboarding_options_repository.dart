import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/onboarding/models/onboarding_options.dart';

class OnboardingOptionsRepository {
  final ApiClient _client;

  const OnboardingOptionsRepository(this._client);

  Future<OnboardingOptions> fetchOptions() async {
    final response = await _client.get(ApiEndpoints.chooseListApiEndPoint);
    return OnboardingOptions.fromJson(response.data as Map<String, dynamic>);
  }
}