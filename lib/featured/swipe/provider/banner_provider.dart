import 'package:date_your_love/core/network/dio_provider.dart';
import 'package:date_your_love/featured/swipe/model/banner_model.dart';
import 'package:date_your_love/featured/swipe/repository/banner_repo.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final bannerRepositoryProvider = Provider<BannerRepository>((ref) {
  return BannerRepository(ref.watch(apiClientProvider));
});

class ActiveBannerNotifier extends AsyncNotifier<PromoBanner?> {
  @override
  Future<PromoBanner?> build() async {
    try {
      return await ref.read(bannerRepositoryProvider).fetchActiveBanner();
    } catch (_) {
      return null;
    }
  }

  void dismiss() {
    state = const AsyncData(null);
  }

  Future<void> refresh() async {
    ref.invalidateSelf();
  }
}

final activeBannerProvider =
    AsyncNotifierProvider<ActiveBannerNotifier, PromoBanner?>(
  ActiveBannerNotifier.new,
);
