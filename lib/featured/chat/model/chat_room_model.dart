import 'package:date_your_love/featured/call/model/video_call_log_model.dart';
import 'package:date_your_love/featured/swipe/model/swipe_profile_model.dart';

class ChatRoomUser {
  final int id;
  final String? mobile;
  final String? email;
  final String firstName;
  final String? about;
  final int? age;
  final String? gender;
  final List<String> interestedIn;
  final List<String> openTo;
  final List<String> interests;
  final List<String> languages;
  final List<String> photos;
  final Map<String, dynamic> rawJson;

  const ChatRoomUser({
    required this.id,
    this.mobile,
    this.email,
    required this.firstName,
    this.about,
    this.age,
    this.gender,
    this.interestedIn = const [],
    this.openTo = const [],
    this.interests = const [],
    this.languages = const [],
    this.photos = const [],
    this.rawJson = const {},
  });

  String? get avatarUrl => photos.isNotEmpty ? photos.first : null;

  SwipeProfile toSwipeProfile({
    bool isOnline = false,
    bool isBlocked = false,
    bool isReported = false,
  }) {
    if (rawJson.isNotEmpty) {
      final parsed = SwipeProfile.fromJson(rawJson);
      final resolvedPhotos = parsed.photos.isNotEmpty ? parsed.photos : photos;
      final resolvedImage =
          parsed.imageUrl.isNotEmpty ? parsed.imageUrl : (avatarUrl ?? '');
      return SwipeProfile(
        id: parsed.id.isNotEmpty ? parsed.id : id.toString(),
        name: parsed.name.isNotEmpty
            ? parsed.name
            : (firstName.isNotEmpty ? firstName : 'Match'),
        age: parsed.age > 0 ? parsed.age : (age ?? 0),
        distance: parsed.distance,
        bio: parsed.bio.isNotEmpty ? parsed.bio : (about ?? ''),
        imageUrl: resolvedImage,
        tag: parsed.tag,
        relationshipGoal: parsed.relationshipGoal,
        job: parsed.job,
        heightLabel: parsed.heightLabel,
        likesYou: parsed.likesYou,
        photoCount: resolvedPhotos.isEmpty ? 1 : resolvedPhotos.length,
        education: parsed.education,
        communicationStyle: parsed.communicationStyle,
        loveStyle: parsed.loveStyle,
        zodiac: parsed.zodiac,
        smokingHabit: parsed.smokingHabit,
        drinkingHabit: parsed.drinkingHabit,
        interests: parsed.interests.isNotEmpty ? parsed.interests : interests,
        gender: parsed.gender.isNotEmpty ? parsed.gender : (gender ?? ''),
        pronouns: parsed.pronouns,
        interestedIn: parsed.interestedIn.isNotEmpty
            ? parsed.interestedIn
            : interestedIn,
        heightCm: parsed.heightCm,
        relationshipType: parsed.relationshipType,
        openTo: parsed.openTo.isNotEmpty ? parsed.openTo : openTo,
        moreAbout: parsed.moreAbout,
        religion: parsed.religion,
        familyPlan: parsed.familyPlan,
        pets: parsed.pets,
        prompt: parsed.prompt,
        languages: parsed.languages.isNotEmpty ? parsed.languages : languages,
        lifestyleWorkout: parsed.lifestyleWorkout,
        diet: parsed.diet,
        distancePreferred: parsed.distancePreferred,
        photos: resolvedPhotos,
        createdAt: parsed.createdAt,
        updatedAt: parsed.updatedAt,
        distanceKm: parsed.distanceKm,
        isActive: parsed.isActive,
        isOnline: isOnline,
        isVerified: parsed.isVerified,
        isBlocked: isBlocked,
        isReported: isReported,
      );
    }

    return SwipeProfile(
      id: id.toString(),
      name: firstName.isNotEmpty ? firstName : 'Match',
      age: age ?? 0,
      distance: null,
      bio: about ?? '',
      imageUrl: avatarUrl ?? '',
      gender: gender ?? '',
      interestedIn: interestedIn,
      openTo: openTo,
      interests: interests,
      languages: languages,
      photos: photos,
      photoCount: photos.isEmpty ? 1 : photos.length,
      isOnline: isOnline,
      isBlocked: isBlocked,
      isReported: isReported,
    );
  }

  factory ChatRoomUser.fromJson(Map<String, dynamic> json) {
    return ChatRoomUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      mobile: json['mobile'] as String?,
      email: json['email'] as String?,
      firstName: json['first_name'] as String? ?? '',
      about: json['about'] as String?,
      age: (json['age'] as num?)?.toInt(),
      gender: json['gender'] as String?,
      interestedIn: _stringList(json['interested_in']),
      openTo: _stringList(json['open_to']),
      interests: _stringList(json['interests']),
      languages: _stringList(json['languages']),
      photos: _stringList(json['images'] ?? json['photos']),
      rawJson: Map<String, dynamic>.from(json),
    );
  }
  static List<String> _stringList(dynamic raw) {
    if (raw is List) return raw.map((e) => e.toString()).toList();
    return const [];
  }
}


bool _yesNoFlag(dynamic raw, {bool defaultValue = false}) {
  if (raw == null) return defaultValue;
  if (raw is bool) return raw;
  return raw.toString().trim().toLowerCase() == 'yes';
}

class ChatRoom {
  final String roomId;
  final ChatRoomUser otherUser;
  final bool canReply;
  final bool otherUserCanReply;
  final bool isOnline;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? lastMessagePreview;
  final DateTime? lastMessageAt;
  final int unreadCount;
  final VideoCallLog? lastVideoCall;
  final bool isBlocked;
  final bool isBlockedByOther;
  final bool isReported;
  final bool hasActivePlan;

  const ChatRoom({
    required this.roomId,
    required this.otherUser,
    this.canReply = true,
    this.otherUserCanReply = true,
    this.isOnline = false,
    this.createdAt,
    this.updatedAt,
    this.lastMessagePreview,
    this.lastMessageAt,
    this.unreadCount = 0,
    this.lastVideoCall,
    this.isBlocked = false,
    this.isBlockedByOther = false,
    this.isReported = false,
    this.hasActivePlan = true,
  });

  bool get callIsMostRecentActivity {
    final callTime = lastVideoCall?.sortTime;
    if (callTime == null) return false;
    if (lastMessageAt == null) return true;
    return callTime.isAfter(lastMessageAt!);
  }

  factory ChatRoom.fromJson(Map<String, dynamic> json) {
    final lastMsgJson = (json['lastMessage'] as Map?)?.cast<String, dynamic>();
    String? preview;
    DateTime? at;
    if (lastMsgJson != null) {
      final imageUrl = lastMsgJson['image_url'] as String?;
      final audioUrl = lastMsgJson['audio_url'] as String?;
      final text = lastMsgJson['message'] as String?;
      preview = (imageUrl != null && imageUrl.isNotEmpty)
          ? '📷 Photo'
          : (audioUrl != null && audioUrl.isNotEmpty)
              ? '🎤 Voice message'
              : (text ?? '');
      at = _parseDate(lastMsgJson['created_at']);
    }

    final lastCallJson = (json['lastVideoCall'] as Map?)?.cast<String, dynamic>();

    return ChatRoom(
      roomId: json['roomId']?.toString() ?? '',
      otherUser: ChatRoomUser.fromJson(
        (json['otherUser'] as Map?)?.cast<String, dynamic>() ?? const {},
      ),
      canReply: json['canReply'] as bool? ?? true,
      otherUserCanReply: json['otherUserCanReply'] as bool? ?? true,
      isOnline: json['isOnline'] as bool? ?? false,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
      lastMessagePreview: preview,
      lastMessageAt: at,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      lastVideoCall: lastCallJson != null ? VideoCallLog.fromJson(lastCallJson) : null,
      isBlocked: _yesNoFlag(json['useris_blocked']),
      isBlockedByOther: _yesNoFlag(json['isBlockedByOther']),
      isReported: _yesNoFlag(json['is_report']),
      hasActivePlan: _yesNoFlag(json['active_plan'], defaultValue: true),
    );
  }

  static DateTime? _parseDate(dynamic raw) {
    if (raw is! String || raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  ChatRoom copyWith({
    ChatRoomUser? otherUser,
    bool? isOnline,
    String? lastMessagePreview,
    DateTime? lastMessageAt,
    int? unreadCount,
    VideoCallLog? lastVideoCall,
    bool? isBlocked,
    bool? isBlockedByOther,
    bool? isReported,
    bool? hasActivePlan,
  }) {
    return ChatRoom(
      roomId: roomId,
      otherUser: otherUser ?? this.otherUser,
      canReply: canReply,
      otherUserCanReply: otherUserCanReply,
      isOnline: isOnline ?? this.isOnline,
      createdAt: createdAt,
      updatedAt: updatedAt,
      lastMessagePreview: lastMessagePreview ?? this.lastMessagePreview,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      lastVideoCall: lastVideoCall ?? this.lastVideoCall,
      isBlocked: isBlocked ?? this.isBlocked,
      isBlockedByOther: isBlockedByOther ?? this.isBlockedByOther,
      isReported: isReported ?? this.isReported,
      hasActivePlan: hasActivePlan ?? this.hasActivePlan,
    );
  }
}

class ChatRoomsResponse {
  final int count;
  final List<ChatRoom> rooms;

  const ChatRoomsResponse({required this.count, required this.rooms});

  factory ChatRoomsResponse.fromJson(Map<String, dynamic> json) {
    final roomsJson = json['rooms'] as List<dynamic>? ?? const [];
    final rooms = roomsJson
        .map((e) => ChatRoom.fromJson(e as Map<String, dynamic>))
        .toList();
    return ChatRoomsResponse(
      count: (json['count'] as num?)?.toInt() ?? rooms.length,
      rooms: rooms,
    );
  }
}