import 'dart:async';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/utils/session_reset.dart';
import 'package:date_your_love/featured/auth/model/verify_otp_result.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:date_your_love/featured/auth/repository/auth_repository.dart';
import 'package:date_your_love/services/notification_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(sl<ApiClient>());
});

class SendOtpNotifier extends AsyncNotifier<String?> {
  @override
  FutureOr<String?> build() => null;

  Future<void> sendOtp(String mobile) async {
    state = const AsyncLoading();
    final repo = ref.read(authRepositoryProvider);
    state = await AsyncValue.guard(() async {
      final message = await repo.sendOtp(mobile);
      await LocalStorage.saveMobile(mobile);
      return message;
    });
  }

  void reset() => state = const AsyncData(null);
}

final sendOtpProvider = AsyncNotifierProvider<SendOtpNotifier, String?>(
  SendOtpNotifier.new,
);

class VerifyOtpNotifier extends AsyncNotifier<VerifyOtpResult?> {
  @override
  FutureOr<VerifyOtpResult?> build() => null;

  Future<void> verifyOtp({required String mobile, required String otp}) async {
    state = const AsyncLoading();
    final repo = ref.read(authRepositoryProvider);
    final fcmToken = await ref.read(notificationServiceProvider).getToken();

    state = await AsyncValue.guard(
          () => repo.verifyOtp(mobile: mobile, otp: otp, fcmToken: fcmToken ?? ''),
    );

    final result = state.value;
    if (result != null && result.isRegistered) {
      // 1. Persist to disk first.
      if (result.userId != null) {
        await LocalStorage.saveUserId(result.userId!);
      }
      if (result.authToken != null) {
        await LocalStorage.saveAuthToken(result.authToken!);
      }
      await LocalStorage.saveHasSeenChatSafetyTips(true);

      if (result.authToken != null) {
        sl<ApiClient>().setAuthToken(result.authToken!);
      }

      invalidateUserScopedProviders(ref, includeAuth: false);
    }
  }

  void reset() => state = const AsyncData(null);
}

final verifyOtpProvider = AsyncNotifierProvider<VerifyOtpNotifier, VerifyOtpResult?>(
  VerifyOtpNotifier.new,
);