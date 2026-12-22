import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/dev/env.dart';
import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
import 'package:date_your_love/featured/like/provider/liked_user_provider.dart';
import 'package:date_your_love/featured/profile/model/active_subs_model.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/provider/active_sub_provider.dart';
import 'package:date_your_love/featured/profile/provider/plans_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/profile/repository/subs_repo.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:paytmpayments_allinonesdk/paytmpayments_allinonesdk.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>((ref) {
  return SubscriptionRepository(sl<ApiClient>());
});

enum SubscribeStatus {
  idle,
  initiating,
  launchingPaytm,
  success,
  failure,
}

class SubscribeState {
  final SubscribeStatus status;
  final String? errorMessage;

  const SubscribeState({
    this.status = SubscribeStatus.idle,
    this.errorMessage,
  });

  bool get isBusy =>
      status == SubscribeStatus.initiating || status == SubscribeStatus.launchingPaytm;

  SubscribeState copyWith({
    SubscribeStatus? status,
    String? errorMessage,
  }) {
    return SubscribeState(
      status: status ?? this.status,
      errorMessage: errorMessage,
    );
  }
}

class SubscriptionNotifier extends Notifier<SubscribeState> {
  @override
  SubscribeState build() => const SubscribeState();

  Future<bool> subscribeAndPay(Plan plan, PlanDuration duration) async {
    state = state.copyWith(status: SubscribeStatus.initiating, errorMessage: null);

    try {
      final repo = ref.read(subscriptionRepositoryProvider);
      final initiate = await repo.subscribe(duration.id.toString());

      if (initiate.txnToken.isEmpty || initiate.mid.isEmpty || initiate.orderId.isEmpty) {
        state = state.copyWith(
          status: SubscribeStatus.failure,
          errorMessage: 'Payment could not be initiated. Please try again.',
        );
        return false;
      }

      state = state.copyWith(status: SubscribeStatus.launchingPaytm, errorMessage: null);

      final isStaging = initiate.paytmUrl.isNotEmpty
          ? initiate.paytmUrl.toLowerCase().contains('stage')
          : !AppEnv.isProd;
      final restrictAppInvoke = isStaging;

      AppLogger.info(
        'PAYTM START TXN: orderId=${initiate.orderId}, mid=${initiate.mid}, '
        'amount=${initiate.txnAmount}, isStaging=$isStaging, '
        'restrictAppInvoke=$restrictAppInvoke, paytmUrl=${initiate.paytmUrl}',
      );

      final result = await PaytmPaymentsAllinonesdk().startTransaction(
        initiate.mid,
        initiate.orderId,
        initiate.txnAmount,
        initiate.txnToken,
        initiate.callbackUrl,
        isStaging,
        restrictAppInvoke,
      );

      AppLogger.info('PAYTM TXN RESULT: $result');
      debugPrint('PAYTM TXN RESULT: $result');

      final status = result?['STATUS']?.toString().toUpperCase();
      final isSuccess = status == 'TXN_SUCCESS';

      state = state.copyWith(
        status: isSuccess ? SubscribeStatus.success : SubscribeStatus.failure,
        errorMessage: isSuccess ? null : 'Payment was not completed (status: $status).',
      );

      if (isSuccess) {
        final now = DateTime.now();
        final validDuration = duration.durationDays > 0
            ? Duration(days: duration.durationDays)
            : _durationToDays(duration.type);
        await ref.read(activeSubscriptionProvider.notifier).setActive(
          ActiveSubscription(
            planId: plan.planId,
            planName: plan.planName,
            durationId: duration.id,
            durationLabel: duration.label,
            price: duration.price,
            purchasedAt: now,
            expiresAt: now.add(validDuration),
          ),
        );

        ref.read(swipeProvider.notifier).refreshLimitsAfterSubscription();
        ref.read(swipeProvider.notifier).refreshDeck();
        ref.read(profileProvider.notifier).refresh();
        ref.read(chatRoomsProvider.notifier).refresh();
        ref.invalidate(likesProvider);
        ref.invalidate(plansProvider);
      }

      return isSuccess;
    } on PlatformException catch (e) {
      state = state.copyWith(
        status: SubscribeStatus.failure,
        errorMessage: e.message ?? 'Payment was cancelled.',
      );
      return false;
    } catch (e) {
      state = state.copyWith(status: SubscribeStatus.failure, errorMessage: e.toString());
      return false;
    }
  }

  Duration _durationToDays(String type) {
    final parts = type.split('_');
    if (parts.length < 2) return const Duration(days: 30);

    final count = int.tryParse(parts.first) ?? 1;
    final unit = parts.sublist(1).join('_');

    if (unit.startsWith('week')) return Duration(days: 7 * count);
    if (unit.startsWith('month')) return Duration(days: 30 * count);
    if (unit.startsWith('year')) return Duration(days: 365 * count);
    if (unit.startsWith('day')) return Duration(days: count);
    return const Duration(days: 30);
  }

  void reset() {
    state = const SubscribeState();
  }
}

final subscriptionProvider = NotifierProvider<SubscriptionNotifier, SubscribeState>(
  SubscriptionNotifier.new,
);