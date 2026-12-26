import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/like/repository/like_user_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final likesRepositoryProvider = Provider<LikesRepository>((ref) {
  return LikesRepository(sl<ApiClient>());
});

class LikesNotifier extends AsyncNotifier<LikesResponse> {
  @override
  Future<LikesResponse> build() => _fetch();

  Future<LikesResponse> _fetch() {
    final repo = ref.read(likesRepositoryProvider);
    return repo.fetchLikes();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> silentRefresh() async {
    final result = await AsyncValue.guard(_fetch);
    if (result.hasValue) {
      state = result;
    } else if (!state.hasValue) {
      state = result;
    }
  }
}

final likesProvider = AsyncNotifierProvider<LikesNotifier, LikesResponse>(
  LikesNotifier.new,
);