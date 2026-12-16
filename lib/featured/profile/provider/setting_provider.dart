import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DiscoverySettings {
  final String phoneNumber;
  final String location;
  final double maxDistanceMi;
  final bool showFurtherIfEmpty;
  final String interestedIn;
  final RangeValues ageRange;
  final bool showOutOfRangeIfEmpty;

  const DiscoverySettings({
    this.phoneNumber = '918303503703',
    this.location = 'Malookpur, India',
    this.maxDistanceMi = 50,
    this.showFurtherIfEmpty = true,
    this.interestedIn = 'Men',
    this.ageRange = const RangeValues(18, 34),
    this.showOutOfRangeIfEmpty = true,
  });

  DiscoverySettings copyWith({
    String? phoneNumber,
    String? location,
    double? maxDistanceMi,
    bool? showFurtherIfEmpty,
    String? interestedIn,
    RangeValues? ageRange,
    bool? showOutOfRangeIfEmpty,
  }) {
    return DiscoverySettings(
      phoneNumber: phoneNumber ?? this.phoneNumber,
      location: location ?? this.location,
      maxDistanceMi: maxDistanceMi ?? this.maxDistanceMi,
      showFurtherIfEmpty: showFurtherIfEmpty ?? this.showFurtherIfEmpty,
      interestedIn: interestedIn ?? this.interestedIn,
      ageRange: ageRange ?? this.ageRange,
      showOutOfRangeIfEmpty: showOutOfRangeIfEmpty ?? this.showOutOfRangeIfEmpty,
    );
  }
}

class DiscoverySettingsNotifier extends Notifier<DiscoverySettings> {
  @override
  DiscoverySettings build() => const DiscoverySettings();

  void setMaxDistance(double v) => state = state.copyWith(maxDistanceMi: v);
  void setShowFurther(bool v) => state = state.copyWith(showFurtherIfEmpty: v);
  void setInterestedIn(String v) => state = state.copyWith(interestedIn: v);
  void setAgeRange(RangeValues v) => state = state.copyWith(ageRange: v);
  void setShowOutOfRange(bool v) => state = state.copyWith(showOutOfRangeIfEmpty: v);
  void setLocation(String v) => state = state.copyWith(location: v);
}

final discoverySettingsProvider =
NotifierProvider<DiscoverySettingsNotifier, DiscoverySettings>(
  DiscoverySettingsNotifier.new,
);