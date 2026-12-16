import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/profile/model/plans_model.dart';
import 'package:date_your_love/featured/profile/repository/plans_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final plansRepositoryProvider = Provider<PlansRepository>((ref) {
  return PlansRepository(sl<ApiClient>());
});

class PlansNotifier extends AsyncNotifier<List<Plan>> {
  @override
  Future<List<Plan>> build() => _fetch();

  Future<List<Plan>> _fetch() {
    final repo = ref.read(plansRepositoryProvider);
    return repo.fetchPlans();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }
}

final plansProvider = AsyncNotifierProvider<PlansNotifier, List<Plan>>(
  PlansNotifier.new,
);