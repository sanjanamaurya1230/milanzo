class PlanDuration {
  final int id;
  final String type;
  final int price;

  const PlanDuration({
    required this.id,
    required this.type,
    required this.price,
  });

  factory PlanDuration.fromJson(Map<String, dynamic> json) {
    return PlanDuration(
      id: (json['id'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? '',
      price: (json['price'] as num?)?.toInt() ?? 0,
    );
  }

  String get label {
    final parts = type.split('_');
    if (parts.length < 2) return type;
    final number = parts.first;
    final unit = parts.sublist(1).join(' ');
    final capitalUnit =
    unit.isEmpty ? '' : unit[0].toUpperCase() + unit.substring(1);
    return '$number $capitalUnit';
  }

  double get perWeekPrice {
    switch (type) {
      case '1_week':
        return price.toDouble();
      case '1_month':
        return price / 4.345;
      case '6_months':
        return price / (4.345 * 6);
      default:
        return price.toDouble();
    }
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

  factory Plan.fromJson(Map<String, dynamic> json) {
    final durationsJson = json['durations'] as List<dynamic>? ?? const [];
    final featuresJson = json['features'] as List<dynamic>? ?? const [];
    return Plan(
      planId: (json['plan_id'] as num?)?.toInt() ?? 0,
      planName: json['plan_name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      startingPrice: (json['starting_price'] as num?)?.toInt() ?? 0,
      durations: durationsJson
          .map((e) => PlanDuration.fromJson(e as Map<String, dynamic>))
          .toList(),
      features: featuresJson.map((e) => e.toString()).toList(),
    );
  }
}

class PlansResponse {
  final List<Plan> plans;

  const PlansResponse({required this.plans});

  factory PlansResponse.fromJson(Map<String, dynamic> json) {
    final list = json['plans'] as List<dynamic>? ?? const [];
    return PlansResponse(
      plans: list.map((e) => Plan.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}