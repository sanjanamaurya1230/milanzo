import 'dart:async';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/dio_provider.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/utils/session_reset.dart';
import 'package:date_your_love/featured/onboarding/models/register_result.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/featured/onboarding/repository/register_repository.dart';
import 'package:date_your_love/services/notification_service.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final registerRepositoryProvider = Provider<RegisterRepository>((ref) {
  return RegisterRepository(ref.watch(apiClientProvider));
});

class RegisterNotifier extends AsyncNotifier<RegisterResult?> {
  @override
  FutureOr<RegisterResult?> build() => null;

  Future<void> register() async {
    state = const AsyncLoading();

    try {
      final repo = ref.read(registerRepositoryProvider);
      final data = ref.read(onboardingDataProvider);
      final mobile = LocalStorage.getMobile() ?? '';
      final fcmToken = await ref.read(notificationServiceProvider).getToken();

      final result = await repo.register(
        data,
        mobile: mobile,
        fcmToken: fcmToken ?? '',
      );

      if (result.userId != null) {
        await LocalStorage.saveUserId(result.userId!);
      }
      if (result.authToken != null) {
        await LocalStorage.saveAuthToken(result.authToken!);
      }
      await LocalStorage.saveHasSeenChatSafetyTips(false);

      if (result.authToken != null) {
        sl<ApiClient>().setAuthToken(result.authToken!);
      }

      invalidateUserScopedProviders(ref);

      ref.read(onboardingDataProvider.notifier).reset();
      state = AsyncData(result);
    } catch (error, stackTrace) {
      state = AsyncError(error, stackTrace);
    }
  }

  void reset() {
    state = const AsyncData(null);
  }
}

final registerProvider = AsyncNotifierProvider<RegisterNotifier, RegisterResult?>(
  RegisterNotifier.new,
);