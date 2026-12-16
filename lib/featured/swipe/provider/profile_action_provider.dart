import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/swipe/repository/profile_action_repo.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final profileActionsRepositoryProvider = Provider<ProfileActionsRepository>((ref) {
  return ProfileActionsRepository(sl<ApiClient>());
});

enum ProfileActionType { block, unblock, report }

class ProfileActionState {
  final bool isLoading;
  final ProfileActionType? activeAction;
  final String? errorMessage;

  const ProfileActionState({
    this.isLoading = false,
    this.activeAction,
    this.errorMessage,
  });

  ProfileActionState copyWith({
    bool? isLoading,
    ProfileActionType? activeAction,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProfileActionState(
      isLoading: isLoading ?? this.isLoading,
      activeAction: activeAction ?? this.activeAction,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ProfileActionsNotifier extends StateNotifier<ProfileActionState> {
  final ProfileActionsRepository _repo;
  ProfileActionsNotifier(this._repo) : super(const ProfileActionState());
  void _safeSetState(ProfileActionState next) {
    if (!mounted) return;
    state = next;
  }

  Future<bool> block(String targetUserId) async {
    _safeSetState(
      state.copyWith(
        isLoading: true,
        activeAction: ProfileActionType.block,
        clearError: true,
      ),
    );
    try {
      final ok = await _repo.blockUser(targetUserId);
      _safeSetState(state.copyWith(isLoading: false));
      return ok;
    } catch (_) {
      _safeSetState(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Could not block user. Please try again.',
        ),
      );
      return false;
    }
  }

  Future<bool> unblock(String targetUserId) async {
    _safeSetState(
      state.copyWith(
        isLoading: true,
        activeAction: ProfileActionType.unblock,
        clearError: true,
      ),
    );
    try {
      final ok = await _repo.unblockUser(targetUserId);
      _safeSetState(state.copyWith(isLoading: false));
      return ok;
    } catch (_) {
      _safeSetState(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Could not unblock user. Please try again.',
        ),
      );
      return false;
    }
  }

  Future<bool> report({
    required String targetUserId,
    required String reason,
    String? details,
  }) async {
    _safeSetState(
      state.copyWith(
        isLoading: true,
        activeAction: ProfileActionType.report,
        clearError: true,
      ),
    );
    try {
      final reportId = await _repo.reportUser(
        targetUserId: targetUserId,
        reason: reason,
        details: details,
      );
      _safeSetState(state.copyWith(isLoading: false));
      return reportId != null;
    } catch (_) {
      _safeSetState(
        state.copyWith(
          isLoading: false,
          errorMessage: 'Could not submit report. Please try again.',
        ),
      );
      return false;
    }
  }

  void reset() => _safeSetState(const ProfileActionState());
}

final profileActionsProvider =
StateNotifierProvider<ProfileActionsNotifier, ProfileActionState>(
      (ref) => ProfileActionsNotifier(ref.read(profileActionsRepositoryProvider)),
);