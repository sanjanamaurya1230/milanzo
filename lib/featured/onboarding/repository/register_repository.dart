import 'dart:convert';
import 'dart:io';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/onboarding/models/onboarding_data.dart';
import 'package:date_your_love/featured/onboarding/models/register_result.dart';
import 'package:dio/dio.dart';

class RegisterRepository {
  final ApiClient _client;

  const RegisterRepository(this._client);
  static const List<String> _defaultMoreAbout = [
    'Looking forward to meeting new people',
    'Open to new experiences',
  ];

  Future<RegisterResult> register(
      OnboardingData data, {
        required String mobile,
        required String fcmToken,
      }) async {
    final formData = FormData();

    void addField(String key, dynamic value) {
      if (value == null) return;
      final stringValue = value.toString();
      if (stringValue.trim().isEmpty) return;
      formData.fields.add(MapEntry(key, stringValue));
    }

    addField('mobile', mobile);
    addField('email', data.email);
    addField('first_name', data.firstName);
    addField('about', data.about);
    if (data.dob != null) {
      addField('dob', _formatDate(data.dob!));
    }
    addField('gender', _genderSlug(data.gender));
    addField('interested_in', jsonEncode(_interestedInSlugs(data.interestedIn)));
    addField('height_cm', data.heightCm);
    addField('looking_for', jsonEncode(data.lookingFor));
    final moreAbout = data.moreAbout.isNotEmpty ? data.moreAbout : _defaultMoreAbout;
    addField('more_about', jsonEncode(moreAbout));
    addField('religion', data.religion);
    addField('languages', jsonEncode(data.languages));
    addField('lifestyle_smoking', data.smoking);
    addField('lifestyle_drinking', data.drinking);
    addField('lifestyle_workout', data.workout);
    addField('diet', data.diet);
    addField('lat', data.lat);
    addField('lng', data.lng);
    addField('distance_preferred', data.distancePreferredKm?.round());
    addField('fcm_token', fcmToken);
    await _addPhotos(formData, data.photos);
    final response = await _client.post(
      ApiEndpoints.registerApiEndPoint,
      data: formData,
      isFormData: true,
    );

    return RegisterResult.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> _addPhotos(FormData formData, List<File> photos) async {
    for (final file in photos) {
      if (!await file.exists()) continue;
      formData.files.add(
        MapEntry('photos', await MultipartFile.fromFile(file.path)),
      );
    }
  }


  String? _genderSlug(String? label) {
    switch (label) {
      case 'Man':
        return 'male';
      case 'Woman':
        return 'female';
      case 'Non-binary':
        return 'other';
      default:
        return label;
    }
  }

  List<String> _interestedInSlugs(List<String> labels) {
    if (labels.contains('Everyone')) return const ['male', 'female'];
    return labels.map((label) {
      switch (label) {
        case 'Men':
          return 'male';
        case 'Women':
          return 'female';
        default:
          return label;
      }
    }).toList();
  }

  String _formatDate(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}