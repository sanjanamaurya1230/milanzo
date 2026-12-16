/// ─────────────────────────────────────────────────────────
///  LOCATION RESULT — lat/lng plus the reverse-geocoded
///  address pieces (city/state/country) in one immutable model.
/// ─────────────────────────────────────────────────────────
class LocationResult {
  final double latitude;
  final double longitude;
  final String? city;
  final String? state;
  final String? country;
  final String? postalCode;
  final String formattedAddress;

  const LocationResult({
    required this.latitude,
    required this.longitude,
    required this.formattedAddress,
    this.city,
    this.state,
    this.country,
    this.postalCode,
  });

  /// Short, user-facing label — falls back gracefully if a
  /// geocoding field wasn't returned by the platform.
  String get displayLabel {
    if (city != null && city!.isNotEmpty) {
      return state != null && state!.isNotEmpty ? '$city, $state' : city!;
    }
    return formattedAddress;
  }

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'city': city,
        'state': state,
        'country': country,
        'postal_code': postalCode,
        'formatted_address': formattedAddress,
      };

  @override
  String toString() => 'LocationResult($formattedAddress, $latitude, $longitude)';
}
