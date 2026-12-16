import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/explore/repository/explore_repo.dart';
import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/featured/swipe/repository/swipe_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final exploreRepositoryProvider = Provider<ExploreRepository>((ref) {
  return ExploreRepository(sl<ApiClient>());
});

class ExploreDeckState {
  final List<SwipeProfile> deck;
  final List<SwipeProfile> history;

  const ExploreDeckState({
    this.deck = const [],
    this.history = const [],
  });

  ExploreDeckState copyWith({
    List<SwipeProfile>? deck,
    List<SwipeProfile>? history,
  }) {
    return ExploreDeckState(
      deck: deck ?? this.deck,
      history: history ?? this.history,
    );
  }
}

class ExploreDeckNotifier
    extends StateNotifier<AsyncValue<ExploreDeckState>> {
  final Ref ref;
  final int goalId;

  ExploreDeckNotifier(
      this.ref,
      this.goalId,
      ) : super(const AsyncValue.loading()) {
    _fetch();
  }

  Future<void> _fetch() async {
    state = const AsyncValue.loading();

    try {
      final repo = ref.read(exploreRepositoryProvider);

      final response = await repo.fetchExplore(
        lookingFor: [goalId],
      );

      state = AsyncValue.data(
        ExploreDeckState(
          deck: response.users,
        ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> refreshDeck() => _fetch();

  SwipeProfile? _consumeTop() {
    final current = state.asData?.value;

    if (current == null || current.deck.isEmpty) {
      return null;
    }

    final top = current.deck.first;
    final remaining = current.deck.sublist(1);

    state = AsyncValue.data(
      current.copyWith(
        deck: remaining,
        history: [
          ...current.history,
          top,
        ],
      ),
    );

    return top;
  }

  void rewind() {
    final current = state.asData?.value;

    if (current == null || current.history.isEmpty) {
      return;
    }

    final last = current.history.last;

    final newHistory = current.history.sublist(
      0,
      current.history.length - 1,
    );

    state = AsyncValue.data(
      current.copyWith(
        deck: [
          last,
          ...current.deck,
        ],
        history: newHistory,
      ),
    );
  }

  Future<SwipeActionOutcome> reject() async {
    final top = _consumeTop();

    if (top == null) {
      return const SwipeActionOutcome(
        SwipeActionStatus.error,
      );
    }

    return _sendStatus(top, 'unlike');
  }

  Future<SwipeActionOutcome> like() async {
    final globalState = ref.read(swipeProvider).value;

    if (globalState != null && !globalState.canLike) {
      return const SwipeActionOutcome(
        SwipeActionStatus.limitReached,
      );
    }

    final top = _consumeTop();

    if (top == null) {
      return const SwipeActionOutcome(
        SwipeActionStatus.error,
      );
    }

    return _sendStatus(top, 'like');
  }

  Future<SwipeActionOutcome> superlike() async {
    final globalState = ref.read(swipeProvider).value;

    if (globalState != null && !globalState.canSuperlike) {
      return const SwipeActionOutcome(
        SwipeActionStatus.limitReached,
      );
    }

    final top = _consumeTop();

    if (top == null) {
      return const SwipeActionOutcome(
        SwipeActionStatus.error,
      );
    }

    return _sendStatus(top, 'superlike');
  }

  Future<SwipeActionOutcome> _sendStatus(
      SwipeProfile profile,
      String status,
      ) async {
    try {
      final repo = ref.read(swipeRepositoryProvider);

      final result = await repo.sendSwipeAction(
        likeeId: profile.id,
        status: status,
      );

      ref
          .read(swipeProvider.notifier)
          .applyLimitInfo(result.limitInfo);

      if (result.matched) {
        ref.read(matchesProvider.notifier).silentRefresh();

        return SwipeActionOutcome(
          SwipeActionStatus.matched,
          matchedProfile: profile,
        );
      }

      return const SwipeActionOutcome(
        SwipeActionStatus.success,
      );
    } on SwipeLimitReachedException catch (e) {
      ref
          .read(swipeProvider.notifier)
          .applyLimitInfo(e.limitInfo);

      return const SwipeActionOutcome(
        SwipeActionStatus.limitReached,
      );
    } catch (_) {
      return const SwipeActionOutcome(
        SwipeActionStatus.error,
      );
    }
  }
}

final exploreDeckProvider = StateNotifierProvider.family<
    ExploreDeckNotifier,
    AsyncValue<ExploreDeckState>,
    int>((ref, goalId) {
  return ExploreDeckNotifier(ref, goalId);
});