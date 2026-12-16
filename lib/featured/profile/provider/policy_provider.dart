import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/profile/model/policy_model.dart';
import 'package:date_your_love/featured/profile/repository/policy_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final policiesRepositoryProvider = Provider<PoliciesRepository>((ref) {
  return PoliciesRepository(sl<ApiClient>());
});

final policiesProvider = FutureProvider<PoliciesModel>((ref) async {
  final repo = ref.read(policiesRepositoryProvider);
  return repo.fetchPolicies();
});