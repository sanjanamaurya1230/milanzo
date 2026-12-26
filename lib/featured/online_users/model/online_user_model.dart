class OnlineUser {
  final int id;
  final String userId;
  final String? mobile;
  final String? email;
  final String firstName;
  final String? about;
  final String? dob;
  final int? age;
  final String? gender;
  final String? pronouns;
  final List<String> interestedIn;
  final int? heightCm;
  final String? lookingFor;
  final String? relationshipType;
  final List<String> openTo;
  final String? moreAbout;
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
  final double? lat;
  final double? lng;
  final int? distancePreferred;
  final String? speechLanguage;
  final String? speechText;
  final String? speechAudio;
  final String? verificationSelfie;
  final int? minAge;
  final int? maxAge;
  final String? status;
  final bool isOnline;
  final bool isHost;
  final bool isAdminBlocked;
  final String? blockedReason;
  final String? blockedAt;
  final bool isActive;
  final List<String> images;

  const OnlineUser({
    required this.id,
    required this.userId,
    this.mobile,
    this.email,
    required this.firstName,
    this.about,
    this.dob,
    this.age,
    this.gender,
    this.pronouns,
    this.interestedIn = const [],
    this.heightCm,
    this.lookingFor,
    this.relationshipType,
    this.openTo = const [],
    this.moreAbout,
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
    this.lat,
    this.lng,
    this.distancePreferred,
    this.speechLanguage,
    this.speechText,
    this.speechAudio,
    this.verificationSelfie,
    this.minAge,
    this.maxAge,
    this.status,
    this.isOnline = true,
    this.isHost = false,
    this.isAdminBlocked = false,
    this.blockedReason,
    this.blockedAt,
    this.isActive = true,
    this.images = const [],
  });

  String? get avatarUrl => images.isNotEmpty ? images.first : null;
  bool get isVerified =>
      verificationSelfie != null && verificationSelfie!.trim().isNotEmpty;

  factory OnlineUser.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['userId'];
    final parsedId = int.tryParse(rawId?.toString() ?? '') ?? 0;

    return OnlineUser(
      id: parsedId,
      userId: (json['userId'] ?? parsedId).toString(),
      mobile: json['mobile']?.toString(),
      email: json['email']?.toString(),
      firstName: (json['first_name'] ?? json['firstName'] ?? 'User').toString(),
      about: _nonEmptyString(json['about']),
      dob: _nonEmptyString(json['dob']),
      age: _toInt(json['age']),
      gender: _nonEmptyString(json['gender']),
      pronouns: _nonEmptyString(json['pronouns']),
      interestedIn: _toStringList(json['interested_in']),
      heightCm: _toInt(json['height_cm']),
      lookingFor: _nonEmptyString(json['looking_for']),
      relationshipType: _nonEmptyString(json['relationship_type']),
      openTo: _toStringList(json['open_to']),
      moreAbout: _nonEmptyString(json['more_about']),
      religion: _nonEmptyString(json['religion']),
      zodiac: _nonEmptyString(json['zodiac']),
      education: _nonEmptyString(json['education']),
      familyPlan: _nonEmptyString(json['family_plan']),
      communicationStyle: _nonEmptyString(json['communication_style']),
      loveStyle: _nonEmptyString(json['love_style']),
      pets: _nonEmptyString(json['pets']),
      prompt: _nonEmptyString(json['prompt']),
      job: _nonEmptyString(json['job']),
      interests: _toStringList(json['interests']),
      languages: _toStringList(json['languages']),
      lifestyleSmoking: _nonEmptyString(json['lifestyle_smoking']),
      lifestyleDrinking: _nonEmptyString(json['lifestyle_drinking']),
      lifestyleWorkout: _nonEmptyString(json['lifestyle_workout']),
      diet: _nonEmptyString(json['diet']),
      lat: _toDouble(json['lat']),
      lng: _toDouble(json['lng']),
      distancePreferred: _toInt(json['distance_preferred']),
      speechLanguage: _nonEmptyString(json['speech_language']),
      speechText: _nonEmptyString(json['speech_text']),
      speechAudio: _nonEmptyString(json['speech_audio']),
      verificationSelfie: _nonEmptyString(json['verification_selfie']),
      minAge: _toInt(json['min_age']),
      maxAge: _toInt(json['max_age']),
      status: _nonEmptyString(json['status']),
      isOnline: (json['isOnline'] ?? json['is_online']) == true ||
          json['status'] == 'online',
      isHost: json['is_host'] == true || json['isHost'] == true,
      isAdminBlocked:
          json['is_admin_blocked'] == true || json['isAdminBlocked'] == true,
      blockedReason: _nonEmptyString(json['blocked_reason']),
      blockedAt: _nonEmptyString(json['blocked_at']),
      isActive: json['is_active'] != false,
      images: _toStringList(json['images']),
    );
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static int? _toInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    return int.tryParse(value.toString());
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static List<String> _toStringList(dynamic value) {
    if (value is List) {
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return const [];
  }
}

class OnlineUsersPayload {
  final int count;
  final List<OnlineUser> users;

  const OnlineUsersPayload({
    required this.count,
    required this.users,
  });

  factory OnlineUsersPayload.fromMap(Map<String, dynamic> map) {
    final rawUsers = map['users'];
    final list = <OnlineUser>[];
    if (rawUsers is List) {
      for (final item in rawUsers) {
        if (item is Map) {
          list.add(OnlineUser.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    final rawCount = map['count'];
    final parsedCount = rawCount is int
        ? rawCount
        : int.tryParse(rawCount?.toString() ?? '') ?? list.length;
    return OnlineUsersPayload(count: parsedCount, users: list);
  }
}
