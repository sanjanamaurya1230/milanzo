import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/explore/repository/explore_option_repo.dart';
import 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';


final exploreOptionsRepositoryProvider = Provider<ExploreOptionsRepository>((ref) {
  return ExploreOptionsRepository(sl<ApiClient>());
});

final exploreGoalsProvider = FutureProvider<List<GoalOption>>((ref) async {
  final repo = ref.read(exploreOptionsRepositoryProvider);
  return repo.fetchLookingForOptions();
});