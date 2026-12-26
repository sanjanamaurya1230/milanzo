import 'dart:convert';

import 'package:date_your_love/dev/env.dart';

class ProfilePhotoRef {
  final int? id;
  final String url;

  const ProfilePhotoRef({this.id, required this.url});

  factory ProfilePhotoRef.fromJson(dynamic raw) {
    if (raw is Map) {
      final map = raw.cast<String, dynamic>();
      final rawId = map['id'];
      return ProfilePhotoRef(
        id: rawId is int ? rawId : int.tryParse(rawId?.toString() ?? ''),
        url: map['url']?.toString() ?? '',
      );
    }
    return ProfilePhotoRef(url: raw?.toString() ?? '');
  }

  String get fullUrl => ProfileModel.resolvePhotoUrl(url);
}

class ProfileModel {
  final int id;
  final String mobile;
  final String? email;
  final String? firstName;
  final String? about;
  final DateTime? dob;
  final int? age;
  final String? gender;
  final List<String> interestedIn;
  final int? heightCm;
  final String? lookingFor;
  final List<String> moreAbout;
  final String? religion;
  final List<String> languages;
  final String? lifestyleSmoking;
  final String? lifestyleDrinking;
  final String? lifestyleWorkout;
  final String? diet;
  final double? lat;
  final double? lng;
  final int? distancePreferred;
  final List<ProfilePhotoRef> photos;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int? distanceKm;
  final String? distance;
  final bool? isActive;

  // Extra edit-profile fields.
  final String? pronouns;
  final String? relationshipType;
  final List<String> openTo;
  final String? zodiac;
  final String? education;
  final String? familyPlan;
  final String? communicationStyle;
  final String? loveStyle;
  final String? pets;
  final String? job;
  final List<String> interests;
  final String? prompt;
  final bool isBlocked;
  final bool isReported;
  final bool isActivePlan;
  final int freeMessagesRemaining;
  final bool isVerified;
  final bool isHost;
  final bool isOnline;
  final bool isAdminBlocked;
  final String? blockedReason;
  final DateTime? blockedAt;
  final String? verificationStatus;
  final String? verificationRejectReason;
  final String? aadhaarNumberMasked;

  const ProfileModel({
    required this.id,
    required this.mobile,
    this.email,
    this.firstName,
    this.about,
    this.dob,
    this.age,
    this.gender,
    this.interestedIn = const [],
    this.heightCm,
    this.lookingFor,
    this.moreAbout = const [],
    this.religion,
    this.languages = const [],
    this.lifestyleSmoking,
    this.lifestyleDrinking,
    this.lifestyleWorkout,
    this.diet,
    this.lat,
    this.lng,
    this.distancePreferred,
    this.photos = const [],
    this.createdAt,
    this.updatedAt,
    this.pronouns,
    this.relationshipType,
    this.openTo = const [],
    this.zodiac,
    this.education,
    this.familyPlan,
    this.communicationStyle,
    this.loveStyle,
    this.pets,
    this.job,
    this.interests = const [],
    this.prompt,
    this.distanceKm,
    this.distance,
    this.isActive,
    this.isBlocked = false,
    this.isReported = false,
    this.isActivePlan = true,
    this.freeMessagesRemaining = 0,
    this.isVerified = false,
    this.isHost = false,
    this.isOnline = false,
    this.isAdminBlocked = false,
    this.blockedReason,
    this.blockedAt,
    this.verificationStatus,
    this.verificationRejectReason,
    this.aadhaarNumberMasked,
  });

  bool get canSendMessage => isHost || isActivePlan || freeMessagesRemaining > 0;

  ProfileModel copyWith({
    bool? isActivePlan,
    int? freeMessagesRemaining,
    bool? isVerified,
    bool? isHost,
    String? verificationStatus,
    String? verificationRejectReason,
    bool clearRejectReason = false,
    String? aadhaarNumberMasked,
  }) {
    return ProfileModel(
      id: id,
      mobile: mobile,
      email: email,
      firstName: firstName,
      about: about,
      dob: dob,
      age: age,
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
      photos: photos,
      createdAt: createdAt,
      updatedAt: updatedAt,
      pronouns: pronouns,
      relationshipType: relationshipType,
      openTo: openTo,
      zodiac: zodiac,
      education: education,
      familyPlan: familyPlan,
      communicationStyle: communicationStyle,
      loveStyle: loveStyle,
      pets: pets,
      job: job,
      interests: interests,
      prompt: prompt,
      distanceKm: distanceKm,
      distance: distance,
      isActive: isActive,
      isBlocked: isBlocked,
      isReported: isReported,
      isActivePlan: isActivePlan ?? this.isActivePlan,
      freeMessagesRemaining:
          freeMessagesRemaining ?? this.freeMessagesRemaining,
      isVerified: isVerified ?? this.isVerified,
      isHost: isHost ?? this.isHost,
      isOnline: isOnline,
      isAdminBlocked: isAdminBlocked,
      blockedReason: blockedReason,
      blockedAt: blockedAt,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      verificationRejectReason: clearRejectReason
          ? null
          : (verificationRejectReason ?? this.verificationRejectReason),
      aadhaarNumberMasked: aadhaarNumberMasked ?? this.aadhaarNumberMasked,
    );
  }

  static final String _mediaHost = AppEnv.baseUrl;

  static String resolvePhotoUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$_mediaHost$path';
  }

  List<String> get photoUrls => photos.map((p) => p.fullUrl).toList();

  static List<String> _stringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {
        return [raw];
      }
    }
    return const [];
  }

  static List<ProfilePhotoRef> _photoList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => ProfilePhotoRef.fromJson(e)).toList();
  }

  static double? _toDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  static int? _toInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw.toString());
  }

  static DateTime? _toDate(dynamic raw) {
    if (raw == null) return null;
    return DateTime.tryParse(raw.toString());
  }

  static bool _toBool(dynamic raw, {bool defaultValue = false}) {
    if (raw == null) return defaultValue;
    if (raw is bool) return raw;
    return raw.toString().trim().toLowerCase() == 'yes' ||
        raw.toString().trim().toLowerCase() == 'true';
  }

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    final userJson = (json['user'] as Map?)?.cast<String, dynamic>() ?? json;

    return ProfileModel(
      id: _toInt(userJson['id']) ?? 0,
      mobile: userJson['mobile']?.toString() ?? '',
      email: userJson['email']?.toString(),
      firstName: userJson['first_name']?.toString(),
      about: userJson['about']?.toString(),
      dob: _toDate(userJson['dob']),
      age: _toInt(userJson['age']),
      gender: userJson['gender']?.toString(),
      interestedIn: _stringList(userJson['interested_in']),
      heightCm: _toInt(userJson['height_cm']),
      lookingFor: userJson['looking_for']?.toString(),
      moreAbout: _stringList(userJson['more_about']),
      religion: userJson['religion']?.toString(),
      languages: _stringList(userJson['languages']),
      lifestyleSmoking: userJson['lifestyle_smoking']?.toString(),
      lifestyleDrinking: userJson['lifestyle_drinking']?.toString(),
      lifestyleWorkout: userJson['lifestyle_workout']?.toString(),
      diet: userJson['diet']?.toString(),
      lat: _toDouble(userJson['lat']),
      lng: _toDouble(userJson['lng']),
      distancePreferred: _toInt(userJson['distance_preferred']),
      photos: _photoList(userJson['photos']),
      createdAt: _toDate(userJson['created_at']),
      updatedAt: _toDate(userJson['updated_at']),
      pronouns: userJson['pronouns']?.toString(),
      relationshipType: userJson['relationship_type']?.toString(),
      openTo: _stringList(userJson['open_to']),
      zodiac: userJson['zodiac']?.toString(),
      education: userJson['education']?.toString(),
      familyPlan: userJson['family_plan']?.toString(),
      communicationStyle: userJson['communication_style']?.toString(),
      loveStyle: userJson['love_style']?.toString(),
      pets: userJson['pets']?.toString(),
      job: userJson['job']?.toString(),
      interests: _stringList(userJson['interests']),
      prompt: userJson['prompt']?.toString(),
      distance: userJson['distance']?.toString(),
      distanceKm: _toInt(userJson['distanceKm']),
      isActive: userJson['is_active'] as bool?,
      isBlocked: _toBool(json['is_block'] ?? userJson['is_block']),
      isReported: _toBool(json['is_report'] ?? userJson['is_report']),
      isActivePlan: _toBool(
        json['is_activeplan'] ?? userJson['is_activeplan'],
        defaultValue: true,
      ),
      freeMessagesRemaining:
          _toInt(userJson['free_messages_remaining']) ??
          _toInt(json['free_messages_remaining']) ??
          0,
      isVerified: _toBool(json['is_verified'] ?? userJson['is_verified']),
      isHost: _toBool(json['is_host'] ?? userJson['is_host']),
      isOnline: _toBool(
        json['is_online'] ?? json['isOnline'] ?? userJson['is_online'] ?? userJson['isOnline'],
      ),
      isAdminBlocked: _toBool(
        json['is_admin_blocked'] ?? userJson['is_admin_blocked'],
      ),
      blockedReason: (json['blocked_reason'] ?? userJson['blocked_reason'])
          ?.toString(),
      blockedAt: _toDate(json['blocked_at'] ?? userJson['blocked_at']),
      verificationStatus: (json['verification_status'] ??
              userJson['verification_status'])
          ?.toString(),
      verificationRejectReason: (json['verification_reject_reason'] ??
              userJson['verification_reject_reason'])
          ?.toString(),
      aadhaarNumberMasked: (json['aadhaar_number_masked'] ??
              userJson['aadhaar_number_masked'])
          ?.toString(),
    );
  }
}