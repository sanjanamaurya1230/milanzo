import 'dart:convert';

class SwipeProfile {
  final String id;
  final String name;
  final int age;
  final String bio;
  final String imageUrl;
  final String tag;
  final List<String> relationshipGoal;
  final String job;
  final String heightLabel;
  final bool likesYou;
  final int photoCount;

  final String education;
  final String communicationStyle;
  final String loveStyle;
  final String zodiac;
  final String smokingHabit;
  final String drinkingHabit;
  final List<String> interests;

  final String gender;
  final String? pronouns;
  final List<String> interestedIn;
  final int? heightCm;
  final String? relationshipType;
  final List<String> openTo;
  final List<String> moreAbout;
  final String? religion;
  final String? familyPlan;
  final String? pets;
  final String? prompt;
  final List<String> languages;
  final String? lifestyleWorkout;
  final String? diet;
  final int? distancePreferred;
  final String? speechLanguage;
  final String? speechText;
  final String? speechAudio;
  final List<String> photos;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? distance;
  final int? distanceKm;
  final bool? isActive;
  final bool isOnline;
  final bool isVerified;

  // 🔑 NEW — from `is_block` / `is_report` on the feed response. Reflects
  // whether *I* have already blocked/reported this profile.
  final bool isBlocked;
  final bool isReported;

  const SwipeProfile({
    required this.id,
    required this.name,
    required this.age,
    required this.distance,
    required this.bio,
    required this.imageUrl,
    this.tag = 'Nearby',
    this.relationshipGoal = const [],
    this.job = '',
    this.heightLabel = '',
    this.likesYou = false,
    this.photoCount = 1,
    this.education = '',
    this.communicationStyle = '',
    this.loveStyle = '',
    this.zodiac = '',
    this.smokingHabit = '',
    this.drinkingHabit = '',
    this.interests = const [],
    this.gender = '',
    this.pronouns,
    this.interestedIn = const [],
    this.heightCm,
    this.relationshipType,
    this.openTo = const [],
    this.moreAbout = const [],
    this.religion,
    this.familyPlan,
    this.pets,
    this.prompt,
    this.languages = const [],
    this.lifestyleWorkout,
    this.diet,
    this.distancePreferred,
    this.speechLanguage,
    this.speechText,
    this.speechAudio,
    this.photos = const [],
    this.createdAt,
    this.updatedAt,
    this.distanceKm,
    this.isActive,
    this.isOnline = false,
    this.isVerified = false,
    this.isBlocked = false,
    this.isReported = false,
  });

  String get interestsText => interests.join(', ');
  String get moreAboutText => moreAbout.join(' • ');
  String get languagesText => languages.join(', ');

  /// NEW: true when within 10km — drives the "Nearby" badge in SwipeCard.
  bool get isNearby => distanceKm != null && distanceKm! <= 10;

  /// NEW: prefers the backend's [distance] string ("3 km away"); falls back
  /// to a label computed from [distanceKm] when [distance] is empty/null.
  String get distanceLabel {
    if (distance != null && distance!.trim().isNotEmpty) return distance!;
    if (distanceKm != null) {
      return distanceKm == 0 ? 'Less than 1 km away' : '$distanceKm km away';
    }
    return '';
  }

  /// Returns a copy with the block/report flags flipped — used for
  /// instant, optimistic UI updates right after a block/unblock/report
  /// action succeeds, without needing to refetch the whole feed.
  SwipeProfile copyWithFlags({bool? isBlocked, bool? isReported}) {
    return SwipeProfile(
      id: id,
      name: name,
      age: age,
      distance: distance,
      bio: bio,
      imageUrl: imageUrl,
      tag: tag,
      relationshipGoal: relationshipGoal,
      job: job,
      heightLabel: heightLabel,
      likesYou: likesYou,
      photoCount: photoCount,
      education: education,
      communicationStyle: communicationStyle,
      loveStyle: loveStyle,
      zodiac: zodiac,
      smokingHabit: smokingHabit,
      drinkingHabit: drinkingHabit,
      interests: interests,
      gender: gender,
      pronouns: pronouns,
      interestedIn: interestedIn,
      heightCm: heightCm,
      relationshipType: relationshipType,
      openTo: openTo,
      moreAbout: moreAbout,
      religion: religion,
      familyPlan: familyPlan,
      pets: pets,
      prompt: prompt,
      languages: languages,
      lifestyleWorkout: lifestyleWorkout,
      diet: diet,
      distancePreferred: distancePreferred,
      speechLanguage: speechLanguage,
      speechText: speechText,
      speechAudio: speechAudio,
      photos: photos,
      createdAt: createdAt,
      updatedAt: updatedAt,
      distanceKm: distanceKm,
      isActive: isActive,
      isOnline: isOnline,
      isVerified: isVerified,
      isBlocked: isBlocked ?? this.isBlocked,
      isReported: isReported ?? this.isReported,
    );
  }

  /// Parses the shape returned by GET /swipe/feed.
  factory SwipeProfile.fromJson(Map<String, dynamic> json) {
    final imageUrl = json['imageUrl'] as String? ?? '';
    final photos = _stringList(json['photos']);

    return SwipeProfile(
      id: json['id']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      distance: json['distance'] as String? ?? '',
      bio: json['bio'] as String? ?? '',
      imageUrl: imageUrl,
      tag: json['tag'] as String? ?? 'Nearby',
      relationshipGoal: _flexibleStringList(json['relationshipGoal']),
      job: json['job'] as String? ?? '',
      heightLabel: json['heightLabel'] as String? ?? '',
      likesYou: json['likesYou'] as bool? ?? false,
      photoCount: (json['photoCount'] as num?)?.toInt() ??
          (photos.isNotEmpty ? photos.length : (imageUrl.isNotEmpty ? 1 : 0)),
      education: json['education'] as String? ?? '',
      communicationStyle: json['communicationStyle'] as String? ?? '',
      loveStyle: json['loveStyle'] as String? ?? '',
      zodiac: json['zodiac'] as String? ?? '',
      smokingHabit: json['smokingHabit'] as String? ?? '',
      drinkingHabit: json['drinkingHabit'] as String? ?? '',
      interests: _stringList(json['interests']),
      gender: json['gender'] as String? ?? '',
      pronouns: json['pronouns'] as String?,
      interestedIn: _stringList(json['interested_in']),
      heightCm: (json['height_cm'] as num?)?.toInt(),
      relationshipType: json['relationship_type'] as String?,
      openTo: _stringList(json['open_to']),
      moreAbout: _flexibleStringList(json['more_about']),
      religion: json['religion'] as String?,
      familyPlan: json['family_plan'] as String?,
      pets: json['pets'] as String?,
      prompt: json['prompt'] as String?,
      languages: _stringList(json['languages']),
      lifestyleWorkout: json['lifestyle_workout'] as String?,
      diet: json['diet'] as String?,
      distancePreferred: (json['distance_preferred'] as num?)?.toInt(),
      speechLanguage: _nonEmptyString(json['speech_language']),
      speechText: _nonEmptyString(json['speech_text']),
      speechAudio: _nonEmptyString(json['speech_audio']),
      photos: photos.isNotEmpty ? photos : (imageUrl.isNotEmpty ? [imageUrl] : []),
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      // FIX: no more `?? 0` default — that made every profile "Nearby".
      distanceKm: (json['distanceKm'] as num?)?.toInt(),
      isActive: _toBool(json['is_active']),
      isOnline: _toBool(json['is_online']) || _toBool(json['isOnline']),
      isVerified: _toBool(json['is_verified']) || _toBool(json['isVerified']),
      isBlocked: _toBool(json['is_block']),
      isReported: _toBool(json['is_report']),
    );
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

  factory SwipeProfile.fromExploreJson(Map<String, dynamic> json) {
    final photosJson = json['photos'] as List<dynamic>? ?? const [];
    final photos = photosJson
        .map((e) => (e as Map)['url']?.toString() ?? '')
        .where((url) => url.isNotEmpty)
        .toList();
    final imageUrl = photos.isNotEmpty ? photos.first : '';
    final heightCm = (json['height_cm'] as num?)?.toInt();

    return SwipeProfile(
      id: json['id']?.toString() ?? '',
      name: json['first_name'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      distance: json['distance'] as String? ?? '',
      bio: json['about'] as String? ?? '',
      imageUrl: imageUrl,
      tag: 'Nearby',
      relationshipGoal: _flexibleStringList(json['relationshipGoal']),
      job: json['job'] as String? ?? '',
      heightLabel: heightCm != null ? _cmToHeightLabel(heightCm) : '',
      likesYou: false,
      photoCount: photos.length,
      education: json['education'] as String? ?? '',
      communicationStyle: json['communication_style'] as String? ?? '',
      loveStyle: json['love_style'] as String? ?? '',
      zodiac: json['zodiac'] as String? ?? '',
      smokingHabit: json['lifestyle_smoking'] as String? ?? '',
      drinkingHabit: json['lifestyle_drinking'] as String? ?? '',
      interests: _stringList(json['interests']),
      gender: json['gender'] as String? ?? '',
      pronouns: json['pronouns'] as String?,
      interestedIn: _stringList(json['interested_in']),
      heightCm: heightCm,
      relationshipType: json['relationship_type'] as String?,
      openTo: _stringList(json['open_to']),
      moreAbout: _flexibleStringList(json['more_about']),
      religion: json['religion'] as String?,
      familyPlan: json['family_plan'] as String?,
      pets: json['pets'] as String?,
      prompt: json['prompt'] as String?,
      languages: _stringList(json['languages']),
      lifestyleWorkout: json['lifestyle_workout'] as String?,
      diet: json['diet'] as String?,
      distancePreferred: (json['distance_preferred'] as num?)?.toInt(),
      speechLanguage: _nonEmptyString(json['speech_language']),
      speechText: _nonEmptyString(json['speech_text']),
      speechAudio: _nonEmptyString(json['speech_audio']),
      photos: photos,
      createdAt: _parseDate(json['created_at']),
      updatedAt: _parseDate(json['updated_at']),
      distanceKm: (json['distanceKm'] as num?)?.toInt(),
      isActive: _toBool(json['is_active']),
      isOnline: _toBool(json['is_online']) || _toBool(json['isOnline']),
      isVerified: _toBool(json['is_verified']) || _toBool(json['isVerified']),
      isBlocked: _toBool(json['is_block']),
      isReported: _toBool(json['is_report']),
    );
  }

  static String? _nonEmptyString(dynamic value) {
    if (value == null) return null;
    final str = value.toString().trim();
    return str.isEmpty ? null : str;
  }

  static bool _toBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final v = value.trim().toLowerCase();
      return v == 'true' || v == '1' || v == 'yes';
    }
    return false;
  }

  static String _cmToHeightLabel(int cm) {
    final totalInches = (cm / 2.54).round();
    final feet = totalInches ~/ 12;
    final inches = totalInches % 12;
    return inches == 0 ? '${feet}ft height' : '${feet}ft ${inches}in height';
  }

  /// FIX: now handles a real List, a JSON-encoded String (this was the bug —
  /// old version only accepted `List` and silently dropped a String,
  /// so on Home feed (which sends interests as an encoded string) nothing
  /// parsed correctly), and a plain single string wrapped as 1-item list.
  static List<String> _stringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) {
      return raw
          .map((e) {
            if (e is Map) return e['url']?.toString() ?? e['fullUrl']?.toString() ?? e.values.first?.toString() ?? '';
            return e.toString();
          })
          .where((s) => s.trim().isNotEmpty)
          .toList();
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .map((e) {
                if (e is Map) return e['url']?.toString() ?? e['fullUrl']?.toString() ?? e.values.first?.toString() ?? '';
                return e.toString();
              })
              .where((s) => s.trim().isNotEmpty)
              .toList();
        }
      } catch (_) {}
      return [raw];
    }
    return const [];
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }
}

class SwipeLimitInfo {
  final bool isSubscribed;
  final int maxDailyLikes;
  final int maxDailySuperlikes;
  final int likesToday;
  final int superlikesToday;
  final bool canLike;
  final bool canSuperlike;
  final int likesRemaining;
  final int superlikesRemaining;

  const SwipeLimitInfo({
    this.isSubscribed = false,
    this.maxDailyLikes = 0,
    this.maxDailySuperlikes = 0,
    this.likesToday = 0,
    this.superlikesToday = 0,
    this.canLike = true,
    this.canSuperlike = true,
    this.likesRemaining = 0,
    this.superlikesRemaining = 0,
  });

  factory SwipeLimitInfo.fromJson(Map<String, dynamic> json) {
    return SwipeLimitInfo(
      isSubscribed: json['isSubscribed'] as bool? ?? false,
      maxDailyLikes: (json['maxDailyLikes'] as num?)?.toInt() ?? 0,
      maxDailySuperlikes: (json['maxDailySuperlikes'] as num?)?.toInt() ?? 0,
      likesToday: (json['likesToday'] as num?)?.toInt() ?? 0,
      superlikesToday: (json['superlikesToday'] as num?)?.toInt() ?? 0,
      canLike: json['canLike'] as bool? ?? true,
      canSuperlike: json['canSuperlike'] as bool? ?? true,
      likesRemaining: (json['likesRemaining'] as num?)?.toInt() ?? 0,
      superlikesRemaining: (json['superlikesRemaining'] as num?)?.toInt() ?? 0,
    );
  }
}

class SwipeActionResponse {
  final String message;
  final bool matched;
  final SwipeLimitInfo limitInfo;

  const SwipeActionResponse({
    required this.message,
    required this.matched,
    required this.limitInfo,
  });

  factory SwipeActionResponse.fromJson(Map<String, dynamic> json) {
    return SwipeActionResponse(
      message: json['message'] as String? ?? '',
      matched: json['matched'] as bool? ?? false,
      limitInfo: SwipeLimitInfo.fromJson(
        (json['limitInfo'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
    );
  }
}

class SwipeFeedResponse {
  final int radiusKm;
  final int count;
  final int likesToday;
  final int superlikesToday;
  final List<SwipeProfile> users;
  final SwipeLimitInfo? limitInfo;

  const SwipeFeedResponse({
    required this.radiusKm,
    required this.count,
    required this.users,
    this.likesToday = 0,
    this.superlikesToday = 0,
    this.limitInfo,
  });

  factory SwipeFeedResponse.fromJson(Map<String, dynamic> json) {
    final usersJson = json['users'] as List<dynamic>? ?? const [];
    final limitJson = json['limitInfo'] as Map<String, dynamic>?;
    return SwipeFeedResponse(
      radiusKm: (json['radiusKm'] as num?)?.toInt() ?? 0,
      count: (json['count'] as num?)?.toInt() ?? usersJson.length,
      likesToday: (json['likesToday'] as num?)?.toInt() ?? 0,
      superlikesToday: (json['superlikesToday'] as num?)?.toInt() ?? 0,
      users: usersJson
          .map((e) => SwipeProfile.fromJson(e as Map<String, dynamic>))
          .toList(),
      limitInfo: limitJson != null ? SwipeLimitInfo.fromJson(limitJson) : null,
    );
  }
}

class ExploreFeedResponse {
  final int count;
  final List<SwipeProfile> users;

  const ExploreFeedResponse({required this.count, required this.users});

  factory ExploreFeedResponse.fromJson(Map<String, dynamic> json) {
    final usersJson = json['users'] as List<dynamic>? ?? const [];
    final users = usersJson
        .map((e) => SwipeProfile.fromExploreJson(e as Map<String, dynamic>))
        .toList();
    return ExploreFeedResponse(
      count: (json['count'] as num?)?.toInt() ?? users.length,
      users: users,
    );
  }
}

class GoalOption {
  final int id;
  final String title;

  const GoalOption({required this.id, required this.title});

  factory GoalOption.fromJson(Map<String, dynamic> json) {
    return GoalOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
    );
  }
}