import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/onboarding/models/onboarding_options.dart';
import 'package:date_your_love/featured/onboarding/repository/onboarding_options_repository.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final onboardingOptionsRepositoryProvider =
Provider<OnboardingOptionsRepository>((ref) {
  return OnboardingOptionsRepository(sl<ApiClient>());
});

final onboardingOptionsProvider = FutureProvider<OnboardingOptions>((
    ref,
    ) async {
  final repo = ref.read(onboardingOptionsRepositoryProvider);
  return repo.fetchOptions();
});