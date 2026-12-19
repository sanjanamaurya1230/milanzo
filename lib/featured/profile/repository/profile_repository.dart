import 'dart:io';
import 'dart:convert';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/featured/profile/model/profile_model.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class BlueTickVerifyResponse {
  final bool success;
  final String message;
  final bool isVerified;
  final String? verificationStatus;
  final String? aadhaarNumberMasked;

  const BlueTickVerifyResponse({
    required this.success,
    required this.message,
    required this.isVerified,
    this.verificationStatus,
    this.aadhaarNumberMasked,
  });

  factory BlueTickVerifyResponse.fromJson(Map<String, dynamic> json) {
    return BlueTickVerifyResponse(
      success: json['success'] == true,
      message: json['message']?.toString() ?? 'Verification submitted.',
      isVerified: json['is_verified'] == true,
      verificationStatus: json['verification_status']?.toString(),
      aadhaarNumberMasked: json['aadhaar_number_masked']?.toString(),
    );
  }
}

class ProfileRepository {
  final ApiClient _client;

  const ProfileRepository(this._client);

  Future<ProfileModel> fetchProfile() async {
    final response = await _client.get(ApiEndpoints.profileApiEndPoint);
    final body = response.data as Map<String, dynamic>;
    final userJson = body['user'] as Map<String, dynamic>;
    return ProfileModel.fromJson(userJson);
  }

  Future<ProfileModel> updateProfile({
    required String firstName,
    required String about,
    required DateTime? dob,
    required String gender,
    required List<String> interestedIn,
    required int? heightCm,
    required String lookingFor,
    required String moreAbout,
    required String religion,
    required List<String> languages,
    required String lifestyleSmoking,
    required String lifestyleDrinking,
    required String lifestyleWorkout,
    required String diet,
    required double? lat,
    required double? lng,
    required int? distancePreferred,
    required String pronouns,
    required String relationshipType,
    required List<String> openTo,
    required String zodiac,
    required String education,
    required String familyPlan,
    required String communicationStyle,
    required String loveStyle,
    required String pets,
    required String prompts,
    List<File> photosToAdd = const [],
    List<int> photosRemoveIds = const [],
  }) async {
    final fields = <String, dynamic>{
      'first_name': firstName,
      'about': about,
      'gender': gender,
      'interested_in': jsonEncode(interestedIn),
      'looking_for': lookingFor,
      'more_about': moreAbout,
      'religion': religion,
      'languages': jsonEncode(languages),
      'lifestyle_smoking': lifestyleSmoking,
      'lifestyle_drinking': lifestyleDrinking,
      'lifestyle_workout': lifestyleWorkout,
      'diet': diet,
      'pronouns': pronouns,
      'relationship_type': relationshipType,
      'open_to': jsonEncode(openTo),
      'zodiac': zodiac,
      'education': education,
      'family_plan': familyPlan,
      'communication_style': communicationStyle,
      'love_style': loveStyle,
      'pets': pets,
      'prompts': prompts,
    };

    if (dob != null) fields['dob'] = _formatDate(dob);
    if (heightCm != null) fields['height_cm'] = heightCm.toString();
    if (lat != null) fields['lat'] = lat.toString();
    if (lng != null) fields['lng'] = lng.toString();
    if (distancePreferred != null) {
      fields['distance_preferred'] = distancePreferred.toString();
    }
    if (photosRemoveIds.isNotEmpty) {
      fields['photos_remove'] = photosRemoveIds.join(',');
    }

    final formData = FormData.fromMap(fields);

    for (final photo in photosToAdd) {
      formData.files.add(
        MapEntry(
          'photos',
          await MultipartFile.fromFile(
            photo.path,
            filename: photo.path.split('/').last,
          ),
        ),
      );
    }

    if (kDebugMode) {
      AppLogger.debug('── updateProfile() fields ──');
      for (final entry in fields.entries) {
        AppLogger.debug('${entry.key}: ${entry.value}');
      }
      AppLogger.debug('── updateProfile() new photo files: ${photosToAdd.length} ──');
      AppLogger.debug('── updateProfile() photos_remove ids: $photosRemoveIds ──');
    }

    final response = await _client.patch(
      ApiEndpoints.updateProfileApiEndPoint,
      data: formData,
    );

    final body = response.data as Map<String, dynamic>;
    final userJson = (body['user'] as Map<String, dynamic>?) ?? body;
    return ProfileModel.fromJson(userJson);
  }

  Future<BlueTickVerifyResponse> submitBlueTickVerify({
    required String aadhaarNumber,
    required File aadhaarFront,
    required File aadhaarBack,
  }) async {
    final formData = FormData.fromMap({
      'aadhaar_number': aadhaarNumber,
      'aadhaar_front': await MultipartFile.fromFile(
        aadhaarFront.path,
        filename: aadhaarFront.path.split(Platform.pathSeparator).last,
      ),
      'aadhaar_back': await MultipartFile.fromFile(
        aadhaarBack.path,
        filename: aadhaarBack.path.split(Platform.pathSeparator).last,
      ),
    });

    final response = await _client.post(
      ApiEndpoints.blueTickVerifyApiEndPoint,
      data: formData,
      isFormData: true,
    );
    return BlueTickVerifyResponse.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}