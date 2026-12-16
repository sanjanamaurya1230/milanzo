import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/like/repository/like_user_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final likesRepositoryProvider = Provider<LikesRepository>((ref) {
  return LikesRepository(sl<ApiClient>());
});

final likesProvider = FutureProvider<LikesResponse>((ref) async {
  final repo = ref.read(likesRepositoryProvider);
  return repo.fetchLikes();
});