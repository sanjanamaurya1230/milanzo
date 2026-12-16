import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/swipe/model/match_model.dart';
import 'package:date_your_love/featured/swipe/repository/match_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

final matchesRepositoryProvider = Provider<MatchesRepository>((ref) {
  return MatchesRepository(sl<ApiClient>());
});

class MatchesNotifier extends AsyncNotifier<List<MatchUser>> {
  @override
  Future<List<MatchUser>> build() => _fetch();

  Future<List<MatchUser>> _fetch() async {
    final repo = ref.read(matchesRepositoryProvider);
    final response = await repo.fetchMatches();
    return response.matches;
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }


  Future<void> silentRefresh() async {
    final result = await AsyncValue.guard(_fetch);
    state = result;
  }
}

final matchesProvider = AsyncNotifierProvider<MatchesNotifier, List<MatchUser>>(
  MatchesNotifier.new,
);