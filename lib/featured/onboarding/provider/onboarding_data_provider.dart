import 'dart:io';
import 'package:date_your_love/featured/onboarding/models/onboarding_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OnboardingDataNotifier extends Notifier<OnboardingData> {
  @override
  OnboardingData build() => const OnboardingData();

  void updateEmail(String email) {
    state = state.copyWith(email: email);
  }

  void updateBasicInfo({required String firstName, String? about}) {
    state = state.copyWith(firstName: firstName, about: about ?? '');
  }

  void updateDob(DateTime dob) {
    state = state.copyWith(dob: dob);
  }

  void updateGender(String gender) {
    state = state.copyWith(gender: gender);
  }

  void updateInterestedIn(List<String> interestedIn) {
    state = state.copyWith(interestedIn: interestedIn);
  }

  void updateHeight(int heightCm) {
    state = state.copyWith(heightCm: heightCm);
  }

  void updateLookingFor(List<String> lookingFor) {
    state = state.copyWith(lookingFor: lookingFor);
  }

  void updateReligionLanguage({
    required String? religion,
    required List<String> languages,
  }) {
    state = state.copyWith(religion: religion, languages: languages);
  }

  void updateHabits({
    required String? smoking,
    required String? drinking,
    required String? workout,
    required String? diet,
  }) {
    state = state.copyWith(
      smoking: smoking,
      drinking: drinking,
      workout: workout,
      diet: diet,
    );
  }

  void updatePhotos(List<File> photos) {
    state = state.copyWith(photos: photos);
  }

  void updateVerificationSelfie(File selfie) {
    state = state.copyWith(verificationSelfie: selfie);
  }

  void updateAgePreference({required int minAge, required int maxAge}) {
    state = state.copyWith(minAge: minAge, maxAge: maxAge);
  }

  void updateVoice({
    File? voiceFile,
    required String voicePrompt,
    required String speechLanguage,
  }) {
    state = state.copyWith(
      voiceFile: voiceFile,
      voicePrompt: voicePrompt,
      speechLanguage: speechLanguage,
    );
  }

  void updateLocation({
    required double? lat,
    required double? lng,
    required double distancePreferredKm,
  }) {
    state = state.copyWith(
      lat: lat,
      lng: lng,
      distancePreferredKm: distancePreferredKm,
    );
  }

  void reset() {
    state = const OnboardingData();
  }
}

final onboardingDataProvider =
NotifierProvider<OnboardingDataNotifier, OnboardingData>(
  OnboardingDataNotifier.new,
);
