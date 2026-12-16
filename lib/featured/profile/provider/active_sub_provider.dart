import 'package:date_your_love/core/storage/active_subs_storage.dart';
import 'package:date_your_love/featured/profile/model/active_subs_model.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ActiveSubscriptionNotifier extends AsyncNotifier<ActiveSubscription?> {
  @override
  Future<ActiveSubscription?> build() async {
    final profile = await ref.watch(profileProvider.future);
    final cached = await ActiveSubscriptionStorage.get();
    if (profile?.isActivePlan != true) {
      if (cached != null) {
        await ActiveSubscriptionStorage.clear();
      }
      return null;
    }
    return cached;
  }

  Future<void> setActive(ActiveSubscription sub) async {
    await ActiveSubscriptionStorage.save(sub);
    state = AsyncValue.data(sub);
  }

  Future<void> clear() async {
    await ActiveSubscriptionStorage.clear();
    state = const AsyncValue.data(null);
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(build);
  }
}

final activeSubscriptionProvider =
AsyncNotifierProvider<ActiveSubscriptionNotifier, ActiveSubscription?>(
  ActiveSubscriptionNotifier.new,
);