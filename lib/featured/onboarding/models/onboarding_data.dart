import 'dart:io';

class OnboardingData {
  final String? email;
  final String? firstName;
  final String? about;
  final DateTime? dob;
  final String? gender;
  final List<String> interestedIn;
  final int? heightCm;
  final List<String> lookingFor;
  final String? religion;
  final List<String> languages;
  final String? smoking;
  final String? drinking;
  final String? workout;
  final String? diet;
  final double? lat;
  final double? lng;
  final double? distancePreferredKm;
  final List<File> photos;
  final List<String> moreAbout;
  final File? voiceFile;
  final String? voicePrompt;
  final String? speechLanguage;
  final File? verificationSelfie;
  final int? minAge;
  final int? maxAge;

  const OnboardingData({
    this.email,
    this.firstName,
    this.about,
    this.dob,
    this.gender,
    this.interestedIn = const [],
    this.heightCm,
    this.lookingFor = const [],
    this.religion,
    this.languages = const [],
    this.smoking,
    this.drinking,
    this.workout,
    this.diet,
    this.lat,
    this.lng,
    this.distancePreferredKm,
    this.photos = const [],
    this.moreAbout = const [],
    this.voiceFile,
    this.voicePrompt,
    this.speechLanguage,
    this.verificationSelfie,
    this.minAge,
    this.maxAge,
  });

  OnboardingData copyWith({
    String? email,
    String? firstName,
    String? about,
    DateTime? dob,
    String? gender,
    List<String>? interestedIn,
    int? heightCm,
    List<String>? lookingFor,
    String? religion,
    List<String>? languages,
    String? smoking,
    String? drinking,
    String? workout,
    String? diet,
    double? lat,
    double? lng,
    double? distancePreferredKm,
    List<File>? photos,
    List<String>? moreAbout,
    File? voiceFile,
    String? voicePrompt,
    String? speechLanguage,
    File? verificationSelfie,
    int? minAge,
    int? maxAge,
  }) {
    return OnboardingData(
      email: email ?? this.email,
      firstName: firstName ?? this.firstName,
      about: about ?? this.about,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      interestedIn: interestedIn ?? this.interestedIn,
      heightCm: heightCm ?? this.heightCm,
      lookingFor: lookingFor ?? this.lookingFor,
      religion: religion ?? this.religion,
      languages: languages ?? this.languages,
      smoking: smoking ?? this.smoking,
      drinking: drinking ?? this.drinking,
      workout: workout ?? this.workout,
      diet: diet ?? this.diet,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      distancePreferredKm: distancePreferredKm ?? this.distancePreferredKm,
      photos: photos ?? this.photos,
      moreAbout: moreAbout ?? this.moreAbout,
      voiceFile: voiceFile ?? this.voiceFile,
      voicePrompt: voicePrompt ?? this.voicePrompt,
      speechLanguage: speechLanguage ?? this.speechLanguage,
      verificationSelfie: verificationSelfie ?? this.verificationSelfie,
      minAge: minAge ?? this.minAge,
      maxAge: maxAge ?? this.maxAge,
    );
  }
}
