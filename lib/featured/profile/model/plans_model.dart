class PlanDuration {
  final int id;
  final int planId;
  final String type;
  final String title;
  final int durationDays;
  final int price;

  const PlanDuration({
    required this.id,
    this.planId = 0,
    required this.type,
    this.title = '',
    this.durationDays = 0,
    required this.price,
  });

  factory PlanDuration.fromJson(Map<String, dynamic> json) {
    final type = json['type'] as String? ?? '';
    final rawDays = (json['duration_days'] as num?)?.toInt() ?? 0;
    return PlanDuration(
      id: (json['id'] as num?)?.toInt() ?? 0,
      planId: (json['plan_id'] as num?)?.toInt() ?? 0,
      type: type,
      title: json['title'] as String? ?? '',
      durationDays: rawDays > 0 ? rawDays : _inferDaysFromType(type),
      price: (json['price'] as num?)?.toInt() ?? 0,
    );
  }

  static int _inferDaysFromType(String type) {
    final parts = type.split('_');
    if (parts.length < 2) return 1;
    final count = int.tryParse(parts.first) ?? 1;
    final unit = parts.sublist(1).join('_').toLowerCase();
    if (unit.startsWith('day')) return count;
    if (unit.startsWith('week')) return count * 7;
    if (unit.startsWith('month')) return count * 30;
    if (unit.startsWith('year')) return count * 365;
    return 1;
  }

  String get label {
    if (title.trim().isNotEmpty) return title.trim();
    final parts = type.split('_');
    if (parts.length < 2) return type;
    final number = parts.first;
    final unit = parts.sublist(1).join(' ');
    final capitalUnit =
        unit.isEmpty ? '' : unit[0].toUpperCase() + unit.substring(1);
    return '$number $capitalUnit';
  }

  double get perDayPrice {
    final days = durationDays > 0 ? durationDays : _inferDaysFromType(type);
    return days > 0 ? price / days : price.toDouble();
  }

  double get perWeekPrice {
    final days = durationDays > 0 ? durationDays : _inferDaysFromType(type);
    if (days > 0) return (price / days) * 7;
    return price.toDouble();
  }

  int savingsPercent(double baseDailyRate) {
    if (baseDailyRate <= 0 || durationDays <= 1) return 0;
    final pct = ((1 - (perDayPrice / baseDailyRate)) * 100).round();
    return pct > 0 ? pct : 0;
  }
}

class Plan {
  final int planId;
  final String planName;
  final String description;
  final int startingPrice;
  final List<PlanDuration> durations;
  final List<String> features;

  const Plan({
    required this.planId,
    required this.planName,
    required this.description,
    required this.startingPrice,
    required this.durations,
    required this.features,
  });

  factory Plan.fromJson(
    Map<String, dynamic> json, {
    List<PlanDuration> fallbackDurations = const [],
  }) {
    final durationsJson = json['durations'] as List<dynamic>? ?? const [];
    final featuresJson = json['features'] as List<dynamic>? ?? const [];
    final planId = (json['plan_id'] as num?)?.toInt() ?? 0;
    final parsedDurations = durationsJson
        .map((e) => PlanDuration.fromJson(e as Map<String, dynamic>))
        .toList();

    final effectiveDurations = parsedDurations.isNotEmpty
        ? parsedDurations
        : fallbackDurations.where((d) => d.planId == planId).toList();

    return Plan(
      planId: planId,
      planName: json['plan_name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      startingPrice: (json['starting_price'] as num?)?.toInt() ?? 0,
      durations: effectiveDurations,
      features: featuresJson.map((e) => e.toString()).toList(),
    );
  }
}

class PlansResponse {
  final String subscriptionMode;
  final bool allAccess;
  final List<PlanDuration> durations;
  final List<Plan> plans;

  const PlansResponse({
    this.subscriptionMode = 'paid',
    this.allAccess = false,
    this.durations = const [],
    required this.plans,
  });

  factory PlansResponse.fromJson(Map<String, dynamic> json) {
    final durationsList = json['durations'] as List<dynamic>? ?? const [];
    final parsedDurations = durationsList
        .map((e) => PlanDuration.fromJson(e as Map<String, dynamic>))
        .toList();

    final list = json['plans'] as List<dynamic>? ?? const [];
    return PlansResponse(
      subscriptionMode: json['subscription_mode'] as String? ?? 'paid',
      allAccess: json['all_access'] as bool? ?? false,
      durations: parsedDurations,
      plans: list
          .map(
            (e) => Plan.fromJson(
              e as Map<String, dynamic>,
              fallbackDurations: parsedDurations,
            ),
          )
          .toList(),
    );
  }
}
