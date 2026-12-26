class OptionItem {
  final int id;
  final String title;

  const OptionItem({required this.id, required this.title});

  factory OptionItem.fromJson(Map<String, dynamic> json) {
    return OptionItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id'].toString()) ?? 0,
      title: json['title']?.toString() ?? '',
    );
  }
}


class OnboardingOptions {
  final List<OptionItem> lookingFor;
  final List<OptionItem> religions;
  final List<OptionItem> languages;
  final List<OptionItem> smoking;
  final List<OptionItem> drinking;
  final List<OptionItem> workout;
  final List<OptionItem> diet;
  final List<OptionItem> zodiac;
  final List<OptionItem> familyPlan;
  final List<OptionItem> loveStyle;
  final List<OptionItem> pets;
  final List<OptionItem> interests;
  final List<OptionItem> education;
  final List<OptionItem> relationshipType;
  final int maxDistancePreferred;

  const OnboardingOptions({
    this.lookingFor = const [],
    this.religions = const [],
    this.languages = const [],
    this.smoking = const [],
    this.drinking = const [],
    this.workout = const [],
    this.diet = const [],
    this.zodiac = const [],
    this.familyPlan = const [],
    this.loveStyle = const [],
    this.pets = const [],
    this.interests = const [],
    this.education = const [],
    this.relationshipType = const [],
    this.maxDistancePreferred = 100,
  });

  factory OnboardingOptions.fromJson(Map<String, dynamic> json) {
    List<OptionItem> parseList(String key) {
      final raw = json[key];
      if (raw is! List) return const [];
      return raw
          .whereType<Map>()
          .map((e) => OptionItem.fromJson(e.cast<String, dynamic>()))
          .toList();
    }

    final rawMaxDistance = json['maxDistancePreferred'];
    final parsedMaxDistance = rawMaxDistance is num
        ? rawMaxDistance.toInt()
        : int.tryParse(rawMaxDistance?.toString() ?? '');
    final maxDistancePreferred =
        (parsedMaxDistance != null && parsedMaxDistance >= 1)
            ? parsedMaxDistance
            : 100;

    return OnboardingOptions(
      lookingFor: parseList('lookingFor'),
      religions: parseList('religions'),
      languages: parseList('languages'),
      smoking: parseList('smoking'),
      drinking: parseList('drinking'),
      workout: parseList('workout'),
      diet: parseList('diet'),
      zodiac: parseList('zodiac'),
      familyPlan: parseList('familyPlan'),
      loveStyle: parseList('loveStyle'),
      pets: parseList('pets'),
      interests: parseList('interests'),
      education: parseList('education'),
      relationshipType: parseList('relationshipType'),
      maxDistancePreferred: maxDistancePreferred,
    );
  }
}