class MatchPhoto {
  final int id;
  final String url;

  const MatchPhoto({required this.id, required this.url});

  factory MatchPhoto.fromJson(Map<String, dynamic> json) {
    return MatchPhoto(
      id: (json['id'] as num?)?.toInt() ?? 0,
      url: json['url'] as String? ?? '',
    );
  }
}

class MatchUser {
  final int id;
  final String firstName;
  final int age;
  final String? gender;
  final String? about;
  final List<MatchPhoto> photos;

  const MatchUser({
    required this.id,
    required this.firstName,
    required this.age,
    this.gender,
    this.about,
    this.photos = const [],
  });

  String? get avatarUrl => photos.isNotEmpty ? photos.first.url : null;

  factory MatchUser.fromJson(Map<String, dynamic> json) {
    final photosJson = json['photos'] as List<dynamic>? ?? const [];
    return MatchUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firstName: json['first_name'] as String? ?? '',
      age: (json['age'] as num?)?.toInt() ?? 0,
      gender: json['gender'] as String?,
      about: json['about'] as String?,
      photos: photosJson
          .map((e) => MatchPhoto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class MatchesResponse {
  final int count;
  final List<MatchUser> matches;

  const MatchesResponse({required this.count, required this.matches});

  factory MatchesResponse.fromJson(Map<String, dynamic> json) {
    final matchesJson = json['matches'] as List<dynamic>? ?? const [];
    final matches =
    matchesJson.map((e) => MatchUser.fromJson(e as Map<String, dynamic>)).toList();
    return MatchesResponse(
      count: (json['count'] as num?)?.toInt() ?? matches.length,
      matches: matches,
    );
  }
}