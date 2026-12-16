import 'dart:convert';

class LookingForOption {
  final int id;
  final String label;

  const LookingForOption({required this.id, required this.label});

  factory LookingForOption.fromJson(Map<String, dynamic> json) {
    return LookingForOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      label: (json['label'] ?? json['name'] ?? json['value'] ?? json['title'] ?? '')
          .toString(),
    );
  }
}

class ExplorePhoto {
  final int id;
  final String url;

  const ExplorePhoto({required this.id, required this.url});

  factory ExplorePhoto.fromJson(Map<String, dynamic> json) {
    return ExplorePhoto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      url: json['url'] as String? ?? '',
    );
  }
}

class ExploreUser {
  final String id;
  final String firstName;
  final String about;
  final int age;
  final String gender;
  final String? pronouns;
  final List<String> interestedIn;
  final int? heightCm;
  final List<String> lookingFor;
  final String? relationshipType;
  final List<String> openTo;
  final List<String> moreAbout;
  final String? religion;
  final String? zodiac;
  final String? education;
  final String? familyPlan;
  final String? communicationStyle;
  final String? loveStyle;
  final String? pets;
  final String? prompt;
  final String? job;
  final List<String> interests;
  final List<String> languages;
  final String? lifestyleSmoking;
  final String? lifestyleDrinking;
  final String? lifestyleWorkout;
  final String? diet;
  final int? distancePreferred;
  final List<ExplorePhoto> photos;
  final int matchScore;
  final List<String> matchedFields;
  final int? distanceKm;
  final String? distance;
  final bool? isActive;

  const ExploreUser({
    required this.id,
    required this.firstName,
    required this.about,
    required this.age,
    required this.gender,
    this.pronouns,
    this.interestedIn = const [],
    this.heightCm,
    this.lookingFor = const [],
    this.relationshipType,
    this.openTo = const [],
    this.moreAbout = const [],
    this.religion,
    this.zodiac,
    this.education,
    this.familyPlan,
    this.communicationStyle,
    this.loveStyle,
    this.pets,
    this.prompt,
    this.job,
    this.interests = const [],
    this.languages = const [],
    this.lifestyleSmoking,
    this.lifestyleDrinking,
    this.lifestyleWorkout,
    this.diet,
    this.distancePreferred,
    this.photos = const [],
    this.matchScore = 0,
    this.matchedFields = const [],
    this.distanceKm,
    this.distance, this.isActive,
  });

  String get primaryPhotoUrl => photos.isNotEmpty ? photos.first.url : '';
  String get lookingForText => lookingFor.join(', ');
  String get moreAboutText => moreAbout.join(' • ');
  String get languagesText => languages.join(', ');

  factory ExploreUser.fromJson(Map<String, dynamic> json) {
    return ExploreUser(
      id: json['id']?.toString() ?? '',
      firstName: json['first_name'] as String? ?? '',
      about: json['about'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      gender: json['gender'] as String? ?? '',
      pronouns: json['pronouns'] as String?,
      interestedIn: _stringList(json['interested_in']),
      heightCm: (json['height_cm'] as num?)?.toInt(),
      lookingFor: _flexibleStringList(json['looking_for']),
      relationshipType: json['relationship_type'] as String?,
      openTo: _stringList(json['open_to']),
      moreAbout: _flexibleStringList(json['more_about']),
      religion: json['religion'] as String?,
      zodiac: json['zodiac'] as String?,
      education: json['education'] as String?,
      familyPlan: json['family_plan'] as String?,
      communicationStyle: json['communication_style'] as String?,
      loveStyle: json['love_style'] as String?,
      pets: json['pets'] as String?,
      prompt: json['prompt'] as String?,
      job: json['job'] as String?,
      interests: _stringList(json['interests']),
      languages: _stringList(json['languages']),
      lifestyleSmoking: json['lifestyle_smoking'] as String?,
      lifestyleDrinking: json['lifestyle_drinking'] as String?,
      lifestyleWorkout: json['lifestyle_workout'] as String?,
      diet: json['diet'] as String?,
      distancePreferred: (json['distance_preferred'] as num?)?.toInt(),
      photos: (json['photos'] as List<dynamic>? ?? const [])
          .map((e) => ExplorePhoto.fromJson(e as Map<String, dynamic>))
          .toList(),
      matchScore: (json['matchScore'] as num?)?.toInt() ?? 0,
      matchedFields: _stringList(json['matchedFields']),
      distance: json['distance'] as String?,
      distanceKm: (json['distanceKm'] as num?)?.toInt() ?? 0,
      isActive: json['is_active'] as bool?,
    );
  }

  static List<String> _stringList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }

  static List<String> _flexibleStringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {
        // Not JSON — treat the whole string as one entry.
      }
      return [raw];
    }
    return const [];
  }
}

class ExploreResponse {
  final int count;
  final List<ExploreUser> users;

  const ExploreResponse({required this.count, required this.users});

  factory ExploreResponse.fromJson(Map<String, dynamic> json) {
    final usersJson = json['users'] as List<dynamic>? ?? const [];
    return ExploreResponse(
      count: (json['count'] as num?)?.toInt() ?? usersJson.length,
      users: usersJson
          .map((e) => ExploreUser.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}