class PolicyItem {
  final int id;
  final String type;
  final String name;
  final String content;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const PolicyItem({
    required this.id,
    required this.type,
    required this.name,
    required this.content,
    this.createdAt,
    this.updatedAt,
  });

  factory PolicyItem.fromJson(Map<String, dynamic> json) {
    final type = json['type']?.toString() ?? '';
    var name = json['name']?.toString() ?? '';
    if (name.trim().isEmpty && type.isNotEmpty) {
      name = type
          .replaceAll('_', ' ')
          .split(' ')
          .map((w) => w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : '')
          .join(' ');
    }
    return PolicyItem(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '') ?? 0,
      type: type,
      name: name,
      content: json['content']?.toString() ?? '',
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'].toString()) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'].toString()) : null,
    );
  }
}

class PoliciesModel {
  final PolicyItem? childPolicy;
  final PolicyItem? privacyPolicy;
  final PolicyItem? termsAndConditions;
  final PolicyItem? refundPolicy;
  final PolicyItem? communityGuideline;
  final PolicyItem? reportSafetyPolicy;
  final PolicyItem? contactUs;
  final PolicyItem? disclaimer;
  final PolicyItem? accountDeletionPolicy;
  final List<PolicyItem> items;

  const PoliciesModel({
    this.childPolicy,
    this.privacyPolicy,
    this.termsAndConditions,
    this.refundPolicy,
    this.communityGuideline,
    this.reportSafetyPolicy,
    this.contactUs,
    this.disclaimer,
    this.accountDeletionPolicy,
    this.items = const [],
  });

  factory PoliciesModel.fromJson(Map<String, dynamic> json) {
    PolicyItem? parse(String key) {
      final raw = json[key];
      if (raw is Map<String, dynamic>) return PolicyItem.fromJson(raw);
      if (raw is Map) return PolicyItem.fromJson(raw.cast<String, dynamic>());
      return null;
    }

    final parsedItems = <PolicyItem>[];
    json.forEach((key, val) {
      if (val is Map) {
        final map = val.cast<String, dynamic>();
        if (map.containsKey('name') || map.containsKey('content') || map.containsKey('type') || map.containsKey('id')) {
          final item = PolicyItem.fromJson(map);
          if (item.name.isNotEmpty || item.content.isNotEmpty) {
            parsedItems.add(item);
          }
        }
      }
    });

    final fallbackItems = [
      ?parse('terms_and_conditions'),
      ?parse('privacy_policy'),
      ?parse('refund_policy'),
      ?parse('child_policy'),
      ?parse('community_guideline'),
      ?parse('report_safety_policy'),
      ?parse('contact_us'),
      ?parse('disclaimer'),
      ?parse('account_deletion_policy'),
    ];

    return PoliciesModel(
      childPolicy: parse('child_policy'),
      privacyPolicy: parse('privacy_policy'),
      termsAndConditions: parse('terms_and_conditions'),
      refundPolicy: parse('refund_policy'),
      communityGuideline: parse('community_guideline'),
      reportSafetyPolicy: parse('report_safety_policy') ?? parse('report_safety'),
      contactUs: parse('contact_us'),
      disclaimer: parse('disclaimer'),
      accountDeletionPolicy: parse('account_deletion_policy') ?? parse('account_deletion'),
      items: parsedItems.isNotEmpty ? parsedItems : fallbackItems,
    );
  }
}