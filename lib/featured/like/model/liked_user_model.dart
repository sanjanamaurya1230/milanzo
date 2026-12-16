import 'dart:convert';
import 'package:date_your_love/featured/profile/model/profile_model.dart';
import 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart';

class LikedUser {
  final int id;
  final String firstName;
  final int? age;
  final String bio;
  final List<String> lookingFor;
  final String education;
  final String communicationStyle;
  final String loveStyle;
  final String zodiac;
  final String smokingHabit;
  final String drinkingHabit;
  final List<String> interests;
  final List<ProfilePhotoRef> photos;
  final int? distanceKm;
  final String? distance;
  final bool? isActive;
  final bool isBlocked;
  final bool isBlockedByOther;

  const LikedUser({
    required this.id,
    required this.firstName,
    required this.photos,
    this.age,
    this.bio = '',
    this.lookingFor = const [],
    this.education = '',
    this.communicationStyle = '',
    this.loveStyle = '',
    this.zodiac = '',
    this.smokingHabit = '',
    this.drinkingHabit = '',
    this.interests = const [],
    this.distanceKm,
    this.distance,
    this.isActive,
    this.isBlocked = false,
    this.isBlockedByOther = false,
  });

  String get displayPhotoUrl => photos.isNotEmpty ? photos.first.fullUrl : '';
  bool get isNearby => distanceKm != null && distanceKm! <= 10;

  String get distanceLabel {
    if (distance != null && distance!.trim().isNotEmpty) return distance!;
    if (distanceKm != null) {
      return distanceKm == 0 ? 'Less than 1 km away' : '$distanceKm km away';
    }
    return '';
  }

  static String _s(dynamic v) => v?.toString() ?? '';

  static bool _toBool(dynamic raw, {bool defaultValue = false}) {
    if (raw == null) return defaultValue;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final str = raw.toString().trim().toLowerCase();
    return str == 'yes' || str == 'true' || str == '1';
  }

  static List<String> _parseStringList(dynamic raw) {
    if (raw == null) return const [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) return decoded.map((e) => e.toString()).toList();
      } catch (_) {}
    }
    return const [];
  }

  static int? _toInt(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw.toString());
  }

  static List<ProfilePhotoRef> _photoList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => ProfilePhotoRef.fromJson(e)).toList();
  }

  factory LikedUser.fromJson(Map<String, dynamic> json) {
    return LikedUser(
      id: _toInt(json['id']) ?? 0,
      firstName: _s(json['first_name']),
      age: _toInt(json['age']),
      bio: _s(json['about']),
      lookingFor: _flexibleStringList(json['looking_for']),
      education: _s(json['education']),
      communicationStyle: _s(json['communication_style']),
      loveStyle: _s(json['love_style']),
      zodiac: _s(json['zodiac']),
      smokingHabit: _s(json['lifestyle_smoking']),
      drinkingHabit: _s(json['lifestyle_drinking']),
      interests: _parseStringList(json['interests']),
      photos: _photoList(json['photos']),
      distanceKm: _toInt(json['distanceKm']),
      distance: json['distance'] as String?,
      isActive: json['is_active'] as bool?,
      isBlocked: _toBool(json['is_block'] ?? json['useris_blocked'] ?? json['isBlock'] ?? json['is_blocked']),
      isBlockedByOther: _toBool(json['is_blockedbyother'] ?? json['isBlockedByOther'] ?? json['is_blocked_by_other'] ?? json['is_block_from_other']),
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

  SwipeProfile toSwipeProfile() {
    return SwipeProfile(
      id: id.toString(),
      name: firstName,
      age: age ?? 0,
      imageUrl: displayPhotoUrl,
      bio: bio,
      education: education,
      communicationStyle: communicationStyle,
      loveStyle: loveStyle,
      zodiac: zodiac,
      smokingHabit: smokingHabit,
      drinkingHabit: drinkingHabit,
      interests: interests,
      relationshipGoal: lookingFor,
      photoCount: photos.isEmpty ? 1 : photos.length,
      distance: distance,
      distanceKm: distanceKm,
      isActive: isActive,
      isBlocked: isBlocked,
    );
  }
}