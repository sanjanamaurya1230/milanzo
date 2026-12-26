import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/storage/seen_msg_Storage.dart';
import 'package:date_your_love/featured/like/provider/liked_user_provider.dart';
import 'package:date_your_love/featured/splash/provider/update_location_provider.dart';
import 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
import 'package:date_your_love/featured/swipe/repository/swipe_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart'
    show SwipeProfile, SwipeFeedResponse, SwipeLimitInfo;

final swipeRepositoryProvider = Provider<SwipeRepository>((ref) {
  return SwipeRepository(sl<ApiClient>());
});

enum SwipeActionStatus { success, matched, limitReached, error }

class SwipeActionOutcome {
  final SwipeActionStatus status;
  final SwipeProfile? matchedProfile;
  const SwipeActionOutcome(this.status, {this.matchedProfile});
}

class SwipeState {
  final List<SwipeProfile> deck;
  final List<SwipeProfile> history;
  final int radiusKm;
  final int likesToday;
  final int superlikesToday;
  final SwipeLimitInfo? limitInfo;

  const SwipeState({
    required this.deck,
    this.history = const [],
    this.radiusKm = 0,
    this.likesToday = 0,
    this.superlikesToday = 0,
    this.limitInfo,
  });

  bool get isSubscribed => limitInfo?.isSubscribed ?? false;
  bool get canLike => limitInfo?.canLike ?? true;
  bool get canSuperlike => limitInfo?.canSuperlike ?? true;

  SwipeState copyWith({
    List<SwipeProfile>? deck,
    List<SwipeProfile>? history,
    int? radiusKm,
    int? likesToday,
    int? superlikesToday,
    SwipeLimitInfo? limitInfo,
  }) {
    return SwipeState(
      deck: deck ?? this.deck,
      history: history ?? this.history,
      radiusKm: radiusKm ?? this.radiusKm,
      likesToday: likesToday ?? this.likesToday,
      superlikesToday: superlikesToday ?? this.superlikesToday,
      limitInfo: limitInfo ?? this.limitInfo,
    );
  }
}

class SwipeNotifier extends AsyncNotifier<SwipeState> {
  @override
  Future<SwipeState> build() => _fetchNearbyProfiles();

  Future<SwipeState> _fetchNearbyProfiles() async {
    // Wait briefly if location permission / lat-lng sync is currently in flight
    // so first-time Home load doesn't fail with a false "Try Again" error.
    if (ref.read(locationSyncProvider).isLoading) {
      try {
        await ref
            .read(locationSyncProvider.future)
            .timeout(const Duration(seconds: 6));
      } catch (_) {}
    }
    final repo = ref.read(swipeRepositoryProvider);
    final response = await repo.fetchSwipeFeed();
    return SwipeState(
      deck: response.users,
      radiusKm: response.radiusKm,
      likesToday: response.likesToday,
      superlikesToday: response.superlikesToday,
      limitInfo: response.limitInfo,
    );
  }

  Future<void> refreshDeck() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(_fetchNearbyProfiles);
  }

  SwipeProfile? _consumeTop() {
    final current = state.asData?.value;
    if (current == null || current.deck.isEmpty) return null;

    final top = current.deck.first;
    final remaining = current.deck.sublist(1);

    state = AsyncValue.data(
      current.copyWith(deck: remaining, history: [...current.history, top]),
    );
    return top;
  }

  void rewind() {
    final current = state.asData?.value;
    if (current == null || current.history.isEmpty) return;

    final last = current.history.last;
    final newHistory = current.history.sublist(0, current.history.length - 1);

    state = AsyncValue.data(
      current.copyWith(deck: [last, ...current.deck], history: newHistory),
    );
  }

  void removeProfileFromDeck(String profileId) {
    final current = state.asData?.value;
    if (current == null) return;
    final newDeck = current.deck.where((p) => p.id != profileId).toList();
    if (newDeck.length == current.deck.length) return; // nothing removed
    state = AsyncValue.data(current.copyWith(deck: newDeck));
  }

  Future<SwipeActionOutcome> reject() async {
    final top = _consumeTop();
    if (top == null) return const SwipeActionOutcome(SwipeActionStatus.error);
    return _sendSwipeStatus(top, 'unlike');
  }

  Future<SwipeActionOutcome> like() async {
    final current = state.asData?.value;
    if (current == null || current.deck.isEmpty) {
      return const SwipeActionOutcome(SwipeActionStatus.error);
    }
    if (!current.canLike) return const SwipeActionOutcome(SwipeActionStatus.limitReached);

    final top = _consumeTop();
    if (top == null) return const SwipeActionOutcome(SwipeActionStatus.error);
    return _sendSwipeStatus(top, 'like');
  }

  Future<SwipeActionOutcome> superlike() async {
    final current = state.asData?.value;
    if (current == null || current.deck.isEmpty) {
      return const SwipeActionOutcome(SwipeActionStatus.error);
    }
    if (!current.canSuperlike) return const SwipeActionOutcome(SwipeActionStatus.limitReached);

    final top = _consumeTop();
    if (top == null) return const SwipeActionOutcome(SwipeActionStatus.error);
    return _sendSwipeStatus(top, 'superlike');
  }

  Future<SwipeActionOutcome> _sendSwipeStatus(SwipeProfile profile, String status) async {
    try {
      final repo = ref.read(swipeRepositoryProvider);
      final result = await repo.sendSwipeAction(likeeId: profile.id, status: status);

      final current = state.asData?.value;
      if (current != null) {
        state = AsyncValue.data(current.copyWith(limitInfo: result.limitInfo));
      }

      if (status == 'like' || status == 'superlike') {
        ref.read(likesProvider.notifier).silentRefresh();
      }

      if (result.matched) {
        SeenMatchesStorage.markSeen([profile.id]);
        ref.read(matchesProvider.notifier).refresh();
        return SwipeActionOutcome(SwipeActionStatus.matched, matchedProfile: profile);
      }
      return const SwipeActionOutcome(SwipeActionStatus.success);
    } on SwipeLimitReachedException catch (e) {
      final current = state.asData?.value;
      if (current != null) {
        state = AsyncValue.data(current.copyWith(limitInfo: e.limitInfo));
      }
      return const SwipeActionOutcome(SwipeActionStatus.limitReached);
    } catch (_) {
      return const SwipeActionOutcome(SwipeActionStatus.error);
    }
  }

  void applyLimitInfo(SwipeLimitInfo info) {
    final current = state.asData?.value;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(limitInfo: info));
  }

  void refreshLimitsAfterSubscription() {
    applyLimitInfo(const SwipeLimitInfo(
      isSubscribed: true,
      canLike: true,
      canSuperlike: true,
    ));
  }
}

final swipeProvider = AsyncNotifierProvider<SwipeNotifier, SwipeState>(
  SwipeNotifier.new,
);