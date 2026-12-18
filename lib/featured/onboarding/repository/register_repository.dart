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

  static const int _maxFileBytes = 10 * 1024 * 1024; // 10 MB

  static const Set<String> _allowedAudioExtensions = {
    '.mp3',
    '.m4a',
    '.wav',
    '.aac',
    '.ogg',
    '.opus',
    '.webm',
    '.3gp',
    '.amr',
    '.caf',
    '.flac',
    '.mp4',
    '.mpeg',
    '.mpga',
  };

  static const Set<String> _allowedImageExtensions = {
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };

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
    final moreAbout =
        data.moreAbout.isNotEmpty ? data.moreAbout : _defaultMoreAbout;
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

    // Age preference validation & fields
    if (data.minAge != null && data.maxAge != null) {
      if (data.minAge! <= 0 || data.maxAge! <= 0 || data.minAge! > data.maxAge!) {
        throw const FormatException(
          'Invalid age preference: minAge and maxAge must be positive and minAge <= maxAge.',
        );
      }
      addField('minAge', data.minAge);
      addField('maxAge', data.maxAge);
    }

    // Speech verification text fields
    addField('speechLanguage', data.speechLanguage);
    addField('speechText', data.voicePrompt);

    // Multipart files
    await _addPhotos(formData, data.photos);
    await _addValidatedFile(
      formData: formData,
      fieldName: 'speechAudio',
      file: data.voiceFile,
      allowedExtensions: _allowedAudioExtensions,
      defaultMime: DioMediaType('audio', 'mp4'),
    );
    await _addValidatedFile(
      formData: formData,
      fieldName: 'verificationSelfie',
      file: data.verificationSelfie,
      allowedExtensions: _allowedImageExtensions,
      defaultMime: DioMediaType('image', 'jpeg'),
    );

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

  Future<void> _addValidatedFile({
    required FormData formData,
    required String fieldName,
    required File? file,
    required Set<String> allowedExtensions,
    required DioMediaType defaultMime,
  }) async {
    if (file == null || !await file.exists()) return;

    final size = await file.length();
    if (size > _maxFileBytes) {
      throw FormatException('$fieldName exceeds the maximum size of 10 MB.');
    }

    final ext = _fileExtension(file.path);
    if (!allowedExtensions.contains(ext)) {
      throw FormatException(
        'Unsupported file format ($ext) for $fieldName.',
      );
    }

    formData.files.add(
      MapEntry(
        fieldName,
        await MultipartFile.fromFile(
          file.path,
          contentType: _mimeForExtension(ext) ?? defaultMime,
        ),
      ),
    );
  }

  String _fileExtension(String path) {
    final dotIndex = path.lastIndexOf('.');
    if (dotIndex < 0 || dotIndex == path.length - 1) return '';
    return path.substring(dotIndex).toLowerCase();
  }

  DioMediaType? _mimeForExtension(String ext) {
    switch (ext) {
      case '.jpg':
      case '.jpeg':
        return DioMediaType('image', 'jpeg');
      case '.png':
        return DioMediaType('image', 'png');
      case '.webp':
        return DioMediaType('image', 'webp');
      case '.mp3':
      case '.mpga':
        return DioMediaType('audio', 'mpeg');
      case '.m4a':
      case '.mp4':
        return DioMediaType('audio', 'mp4');
      case '.wav':
        return DioMediaType('audio', 'wav');
      case '.aac':
        return DioMediaType('audio', 'aac');
      case '.ogg':
      case '.opus':
        return DioMediaType('audio', 'ogg');
      case '.webm':
        return DioMediaType('audio', 'webm');
      case '.3gp':
        return DioMediaType('audio', '3gpp');
      case '.amr':
        return DioMediaType('audio', 'amr');
      case '.caf':
        return DioMediaType('audio', 'x-caf');
      case '.flac':
        return DioMediaType('audio', 'flac');
      case '.mpeg':
        return DioMediaType('audio', 'mpeg');
      default:
        return null;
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
