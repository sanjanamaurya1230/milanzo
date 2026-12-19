import 'dart:async';
import 'dart:io';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/featured/profile/model/profile_model.dart';
import 'package:date_your_love/featured/profile/repository/profile_repository.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  return ProfileRepository(sl<ApiClient>());
});

class ProfileNotifier extends AsyncNotifier<ProfileModel?> {
  @override
  FutureOr<ProfileModel?> build() => _fetch();

  Future<ProfileModel?> _fetch() {
    final repo = ref.read(profileRepositoryProvider);
    return repo.fetchProfile();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_fetch);
  }

  Future<void> silentRefresh() async {
    final result = await AsyncValue.guard(_fetch);
    if (result.hasValue) {
      state = result;
    }
  }

  /// PATCHes the profile and, on success, replaces state with the fresh
  /// server copy (so EditProfileNotifier — which watches this provider —
  /// re-hydrates from the real saved values, not stale local state).
  /// Throws on failure so the screen can show an error toast; state is
  /// left untouched on failure (no optimistic overwrite).
  Future<void> profileUpdate({
    required String firstName,
    required String about,
    required DateTime? dob,
    required String gender,
    required List<String> interestedIn,
    required int? heightCm,
    required String lookingFor,
    required String moreAbout,
    required String religion,
    required List<String> languages,
    required String lifestyleSmoking,
    required String lifestyleDrinking,
    required String lifestyleWorkout,
    required String diet,
    required double? lat,
    required double? lng,
    required int? distancePreferred,
    required String pronouns,
    required String relationshipType,
    required List<String> openTo,
    required String zodiac,
    required String education,
    required String familyPlan,
    required String communicationStyle,
    required String loveStyle,
    required String pets,
    required String prompts,
    List<File> photosToAdd = const [],
    List<int> photosRemoveIds = const [],
  }) async {
    final repo = ref.read(profileRepositoryProvider);
    final updated = await repo.updateProfile(
      firstName: firstName,
      about: about,
      dob: dob,
      gender: gender,
      interestedIn: interestedIn,
      heightCm: heightCm,
      lookingFor: lookingFor,
      moreAbout: moreAbout,
      religion: religion,
      languages: languages,
      lifestyleSmoking: lifestyleSmoking,
      lifestyleDrinking: lifestyleDrinking,
      lifestyleWorkout: lifestyleWorkout,
      diet: diet,
      lat: lat,
      lng: lng,
      distancePreferred: distancePreferred,
      pronouns: pronouns,
      relationshipType: relationshipType,
      openTo: openTo,
      zodiac: zodiac,
      education: education,
      familyPlan: familyPlan,
      communicationStyle: communicationStyle,
      loveStyle: loveStyle,
      pets: pets,
      prompts: prompts,
      photosToAdd: photosToAdd,
      photosRemoveIds: photosRemoveIds,
    );
    state = AsyncData(updated);
  }

  void decrementFreeMessages() {
    final current = state.asData?.value;
    if (current == null || current.isActivePlan) return;
    if (current.freeMessagesRemaining <= 0) return;
    state = AsyncData(
      current.copyWith(
        freeMessagesRemaining: current.freeMessagesRemaining - 1,
      ),
    );
  }

  void markFreeMessagesExhausted() {
    final current = state.asData?.value;
    if (current == null || current.isActivePlan) return;
    if (current.freeMessagesRemaining == 0) return;
    state = AsyncData(current.copyWith(freeMessagesRemaining: 0));
  }

  Future<BlueTickVerifyResponse> submitBlueTickVerify({
    required String aadhaarNumber,
    required File aadhaarFront,
    required File aadhaarBack,
  }) async {
    final repo = ref.read(profileRepositoryProvider);
    final res = await repo.submitBlueTickVerify(
      aadhaarNumber: aadhaarNumber,
      aadhaarFront: aadhaarFront,
      aadhaarBack: aadhaarBack,
    );
    final current = state.asData?.value;
    if (current != null) {
      state = AsyncData(
        current.copyWith(
          isVerified: res.isVerified,
          verificationStatus: res.verificationStatus,
          clearRejectReason: true,
          aadhaarNumberMasked: res.aadhaarNumberMasked,
        ),
      );
    }
    return res;
  }
}

final profileProvider = AsyncNotifierProvider<ProfileNotifier, ProfileModel?>(
  ProfileNotifier.new,
);