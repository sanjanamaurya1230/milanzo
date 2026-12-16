import 'dart:io';
import 'package:date_your_love/featured/profile/model/profile_model.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class EditProfileState {
  final List<String?> photos;
  final List<String?> originalPhotoUrls;
  final List<int?> originalPhotoIds;
  final Set<int> removedPhotoIds;
  final String firstName;
  final String about;
  final DateTime? dob;
  final String gender;
  final List<String> interestedIn;
  final double? heightCm;
  final String relationshipGoal; // looking_for
  final String religion;
  final List<String> languages;
  final String drinking;
  final String smoking;
  final String workout;
  final String diet;

  final double? lat;
  final double? lng;
  final int? distancePreferred;

  final String? prompt;
  final List<String> interests;
  final String? pronouns;
  final String relationshipType;
  final List<String> openTo;
  final String? zodiac;
  final String? education;
  final String? familyPlans;
  final String? communicationStyle;
  final String? loveStyle;
  final String? pets;

  const EditProfileState({
    required this.photos,
    this.originalPhotoUrls = const [],
    this.originalPhotoIds = const [],
    this.removedPhotoIds = const {},
    this.firstName = '',
    this.about = '',
    this.dob,
    this.gender = '',
    this.interestedIn = const [],
    this.heightCm,
    this.relationshipGoal = 'Long-term partner',
    this.religion = '',
    this.languages = const [],
    this.drinking = '',
    this.smoking = '',
    this.workout = '',
    this.diet = '',
    this.lat,
    this.lng,
    this.distancePreferred,
    this.prompt,
    this.interests = const [],
    this.pronouns,
    this.relationshipType = 'Open to...',
    this.openTo = const [],
    this.zodiac,
    this.education,
    this.familyPlans,
    this.communicationStyle,
    this.loveStyle,
    this.pets,
  });

  int get completionPercent {
    double score = 0;
    final filledPhotos = photos.where((p) => p != null).length;
    score += (filledPhotos / 3).clamp(0, 1) * 40;
    if (prompt != null && prompt!.isNotEmpty) score += 20;
    if (interests.isNotEmpty) score += 10;
    if (pronouns != null && pronouns!.isNotEmpty) score += 10;
    if (heightCm != null) score += 10;
    if (languages.isNotEmpty) score += 10;
    return score.clamp(0, 100).round();
  }

  List<File> get photosToAddFiles => photos
      .whereType<String>()
      .where((p) => !p.startsWith('http'))
      .map((p) => File(p))
      .toList();

  EditProfileState copyWith({
    List<String?>? photos,
    List<String?>? originalPhotoUrls,
    List<int?>? originalPhotoIds,
    Set<int>? removedPhotoIds,
    String? firstName,
    String? about,
    DateTime? dob,
    String? gender,
    List<String>? interestedIn,
    double? heightCm,
    String? relationshipGoal,
    String? religion,
    List<String>? languages,
    String? drinking,
    String? smoking,
    String? workout,
    String? diet,
    double? lat,
    double? lng,
    int? distancePreferred,
    String? prompt,
    List<String>? interests,
    String? pronouns,
    String? relationshipType,
    List<String>? openTo,
    String? zodiac,
    String? education,
    String? familyPlans,
    String? communicationStyle,
    String? loveStyle,
    String? pets,
  }) {
    return EditProfileState(
      photos: photos ?? this.photos,
      originalPhotoUrls: originalPhotoUrls ?? this.originalPhotoUrls,
      originalPhotoIds: originalPhotoIds ?? this.originalPhotoIds,
      removedPhotoIds: removedPhotoIds ?? this.removedPhotoIds,
      firstName: firstName ?? this.firstName,
      about: about ?? this.about,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      interestedIn: interestedIn ?? this.interestedIn,
      heightCm: heightCm ?? this.heightCm,
      relationshipGoal: relationshipGoal ?? this.relationshipGoal,
      religion: religion ?? this.religion,
      languages: languages ?? this.languages,
      drinking: drinking ?? this.drinking,
      smoking: smoking ?? this.smoking,
      workout: workout ?? this.workout,
      diet: diet ?? this.diet,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      distancePreferred: distancePreferred ?? this.distancePreferred,
      prompt: prompt ?? this.prompt,
      interests: interests ?? this.interests,
      pronouns: pronouns ?? this.pronouns,
      relationshipType: relationshipType ?? this.relationshipType,
      openTo: openTo ?? this.openTo,
      zodiac: zodiac ?? this.zodiac,
      education: education ?? this.education,
      familyPlans: familyPlans ?? this.familyPlans,
      communicationStyle: communicationStyle ?? this.communicationStyle,
      loveStyle: loveStyle ?? this.loveStyle,
      pets: pets ?? this.pets,
    );
  }
}

class EditProfileNotifier extends Notifier<EditProfileState> {
  @override
  EditProfileState build() {
    final profileAsync = ref.watch(profileProvider);
    return _fromProfile(profileAsync.value);
  }

  EditProfileState _fromProfile(ProfileModel? profile) {
    final photoSlots = List<String?>.filled(9, null);
    final idSlots = List<int?>.filled(9, null);

    if (profile == null) {
      return EditProfileState(photos: photoSlots, originalPhotoIds: idSlots);
    }

    for (var i = 0; i < profile.photos.length && i < photoSlots.length; i++) {
      photoSlots[i] = profile.photos[i].fullUrl;
      idSlots[i] = profile.photos[i].id;
    }

    return EditProfileState(
      photos: photoSlots,
      originalPhotoUrls: List<String?>.from(photoSlots),
      originalPhotoIds: idSlots,
      firstName: profile.firstName ?? '',
      about: profile.about ?? '',
      dob: profile.dob,
      gender: profile.gender ?? '',
      interestedIn: profile.interestedIn,
      heightCm: profile.heightCm?.toDouble(),
      relationshipGoal: profile.lookingFor?.isNotEmpty == true
          ? profile.lookingFor!
          : 'Long-term partner',
      religion: profile.religion ?? '',
      languages: profile.languages,
      drinking: profile.lifestyleDrinking ?? '',
      smoking: profile.lifestyleSmoking ?? '',
      workout: profile.lifestyleWorkout ?? '',
      diet: profile.diet ?? '',
      lat: profile.lat,
      lng: profile.lng,
      distancePreferred: profile.distancePreferred,
      prompt: profile.prompt,
      interests: profile.moreAbout,
      pronouns: profile.pronouns,
      relationshipType: profile.relationshipType?.isNotEmpty == true
          ? profile.relationshipType!
          : 'Open to...',
      openTo: profile.openTo,
      zodiac: profile.zodiac,
      education: profile.education,
      familyPlans: profile.familyPlan,
      communicationStyle: profile.communicationStyle,
      loveStyle: profile.loveStyle,
      pets: profile.pets,
    );
  }

  void setPhoto(int index, File file) {
    final updated = List<String?>.of(state.photos);
    updated[index] = file.path;
    state = state.copyWith(photos: updated);
  }

  void removePhoto(int index) {
    final updated = List<String?>.of(state.photos);
    final removedIds = Set<int>.of(state.removedPhotoIds);

    final wasOriginal = index < state.originalPhotoUrls.length &&
        state.originalPhotoUrls[index] != null &&
        state.photos[index] == state.originalPhotoUrls[index];

    if (wasOriginal) {
      final id = index < state.originalPhotoIds.length
          ? state.originalPhotoIds[index]
          : null;
      if (id != null) removedIds.add(id);
    }

    updated[index] = null;
    state = state.copyWith(photos: updated, removedPhotoIds: removedIds);
  }

  void setFirstName(String value) => state = state.copyWith(firstName: value);
  void setAbout(String value) => state = state.copyWith(about: value);
  void setPrompt(String value) => state = state.copyWith(prompt: value);
  void setInterests(List<String> value) => state = state.copyWith(interests: value);
  void setRelationshipGoal(String value) => state = state.copyWith(relationshipGoal: value);
  void setPronouns(String value) => state = state.copyWith(pronouns: value);
  void setHeight(double value) => state = state.copyWith(heightCm: value);
  void setRelationshipType(String value) => state = state.copyWith(relationshipType: value);
  void setOpenTo(List<String> value) => state = state.copyWith(openTo: value);
  void setLanguages(List<String> value) => state = state.copyWith(languages: value);
  void setZodiac(String value) => state = state.copyWith(zodiac: value);
  void setEducation(String value) => state = state.copyWith(education: value);
  void setFamilyPlans(String value) => state = state.copyWith(familyPlans: value);
  void setCommunicationStyle(String value) => state = state.copyWith(communicationStyle: value);
  void setLoveStyle(String value) => state = state.copyWith(loveStyle: value);
  void setPets(String value) => state = state.copyWith(pets: value);
  void setDrinking(String value) => state = state.copyWith(drinking: value);
  void setSmoking(String value) => state = state.copyWith(smoking: value);
  void setWorkout(String value) => state = state.copyWith(workout: value);
  void setDiet(String value) => state = state.copyWith(diet: value);
  void setReligion(String value) => state = state.copyWith(religion: value);
  void setInterestedIn(List<String> value) => state = state.copyWith(interestedIn: value);
  void setDistancePreferred(int value) => state = state.copyWith(distancePreferred: value);
  Future<void> save() async {
    final s = state;
    await ref.read(profileProvider.notifier).profileUpdate(
      firstName: s.firstName,
      about: s.about,
      dob: s.dob,
      gender: s.gender,
      interestedIn: s.interestedIn,
      heightCm: s.heightCm?.round(),
      lookingFor: s.relationshipGoal,
      moreAbout: s.interests.join(', '),
      religion: s.religion,
      languages: s.languages,
      lifestyleSmoking: s.smoking,
      lifestyleDrinking: s.drinking,
      lifestyleWorkout: s.workout,
      diet: s.diet,
      lat: s.lat,
      lng: s.lng,
      distancePreferred: s.distancePreferred,
      pronouns: s.pronouns ?? '',
      relationshipType: s.relationshipType,
      openTo: s.openTo,
      zodiac: s.zodiac ?? '',
      education: s.education ?? '',
      familyPlan: s.familyPlans ?? '',
      communicationStyle: s.communicationStyle ?? '',
      loveStyle: s.loveStyle ?? '',
      pets: s.pets ?? '',
      prompts: s.prompt ?? '',
      photosToAdd: s.photosToAddFiles,
      photosRemoveIds: s.removedPhotoIds.toList(),
    );
  }
}

final editProfileProvider = NotifierProvider<EditProfileNotifier, EditProfileState>(
  EditProfileNotifier.new,
);

class EditProfileTabNotifier extends Notifier<int> {
  @override
  int build() => 0; // 0 = Edit, 1 = Preview
  void select(int i) => state = i;
}

final editProfileTabProvider = NotifierProvider<EditProfileTabNotifier, int>(
  EditProfileTabNotifier.new,
);