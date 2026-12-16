import 'dart:convert';

class ActiveSubscription {
  final int planId;
  final String planName;
  final int durationId;
  final String durationLabel;
  final int price;
  final DateTime purchasedAt;
  final DateTime expiresAt;

  const ActiveSubscription({
    required this.planId,
    required this.planName,
    required this.durationId,
    required this.durationLabel,
    required this.price,
    required this.purchasedAt,
    required this.expiresAt,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  int get daysRemaining {
    final diff = expiresAt.difference(DateTime.now()).inHours;
    return (diff / 24).ceil().clamp(0, 999);
  }

  Map<String, dynamic> toJson() => {
    'planId': planId,
    'planName': planName,
    'durationId': durationId,
    'durationLabel': durationLabel,
    'price': price,
    'purchasedAt': purchasedAt.toIso8601String(),
    'expiresAt': expiresAt.toIso8601String(),
  };

  factory ActiveSubscription.fromJson(Map<String, dynamic> json) {
    return ActiveSubscription(
      planId: json['planId'] as int,
      planName: json['planName'] as String,
      durationId: json['durationId'] as int,
      durationLabel: json['durationLabel'] as String,
      price: json['price'] as int,
      purchasedAt: DateTime.parse(json['purchasedAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  String encode() => jsonEncode(toJson());
  factory ActiveSubscription.decode(String raw) =>
      ActiveSubscription.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}