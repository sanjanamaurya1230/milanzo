import 'dart:io';
import 'package:date_your_love/core/network/account_block_service.dart';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/core/utils/logger.dart';
import 'package:date_your_love/featured/chat/model/chat_message_model.dart';
import 'package:date_your_love/featured/chat/model/chat_room_model.dart';
import 'package:dio/dio.dart';


class ChatSendForbiddenException implements Exception {
  const ChatSendForbiddenException();
}

class ChatSendException implements Exception {
  final String message;
  final int? statusCode;
  const ChatSendException(this.message, {this.statusCode});
}

class ChatRepository {
  final ApiClient _client;
  const ChatRepository(this._client);

  Future<ChatRoomsResponse> fetchRooms() async {
    final response = await _client.get(ApiEndpoints.chatRoomsApiEndPoint);
    return ChatRoomsResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ChatMessagesResponse> fetchMessages(
      String roomId, {
        int page = 1,
        int limit = 30,
      }) async {
    final response = await _client.get(
      '${ApiEndpoints.chatMessagesApiEndPoint}/$roomId',
      queryParameters: {'page': page, 'limit': limit},
    );
    return ChatMessagesResponse.fromJson(response.data as Map<String, dynamic>);
  }

  Future<SendMessageResult> sendMessage({
    String? roomId,
    required int receiverId,
    String? message,
    String? imageUrl,
    String? audioUrl,
    int? audioDuration,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (roomId != null && roomId.isNotEmpty) 'roomId': roomId,
        'receiverId': receiverId,
        if (message != null && message.isNotEmpty) 'message': message,
        if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
        if (audioUrl != null && audioUrl.isNotEmpty) 'audio_url': audioUrl,
        'audio_duration': ?audioDuration,
      };
      AppLogger.debug('[ChatRepo.sendMessage] Sending payload: $payload');
      final response = await _client.post(
        ApiEndpoints.chatSendApiEndPoint,
        data: payload,
      );
      return SendMessageResult.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      if (_isForbidden(e)) throw const ChatSendForbiddenException();
      final msg = _extractErrorMessage(e);
      if (msg != null) {
        throw ChatSendException(msg, statusCode: _extractStatusCode(e));
      }
      rethrow;
    }
  }

  Future<String> uploadImage(File file) async {
    final formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        file.path,
        filename: file.path.split(Platform.pathSeparator).last,
      ),
    });
    final response = await _client.post(
      ApiEndpoints.chatUploadImageApiEndPoint,
      data: formData,
      isFormData: true,
    );
    final data = response.data as Map<String, dynamic>;
    return (data['full_url'] ?? data['image_url'] ?? '') as String;
  }

  Future<String> uploadAudio(File file) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final fileSize = await file.length();
    AppLogger.debug(
      '[ChatRepo.uploadAudio] Uploading $fileName ($fileSize bytes) to ${ApiEndpoints.chatUploadImageApiEndPoint} (field: audio)',
    );
    final formData = FormData.fromMap({
      'audio': await MultipartFile.fromFile(
        file.path,
        filename: fileName,
        contentType: DioMediaType('audio', 'mp4'),
      ),
    });
    final response = await _client.post(
      ApiEndpoints.chatUploadImageApiEndPoint,
      data: formData,
      isFormData: true,
    );
    final raw = response.data;
    AppLogger.debug('[ChatRepo.uploadAudio] Response: $raw');
    if (raw is Map) {
      final url = (raw['full_url'] ?? raw['audio_url'] ?? raw['image_url'] ?? '')
          .toString();
      AppLogger.debug('[ChatRepo.uploadAudio] Resolved URL: $url');
      return url;
    }
    return '';
  }

  Future<void> markDelivered(int messageId) async {
    await _client.patch('${ApiEndpoints.chatDeliveredApiEndPoint}/$messageId');
  }

  Future<void> markSeen(int messageId) async {
    await _client.patch('${ApiEndpoints.chatSeenApiEndPoint}/$messageId');
  }


  bool _isForbidden(Object e) {
    if (AccountBlockService.isBlockedAppException(e)) return false;
    try {
      final dynamic err = e;
      if (err.statusCode == 403) return true;
    } catch (_) {}
    if (e is DioException && e.response?.statusCode == 403) return true;
    return false;
  }

  int? _extractStatusCode(Object e) {
    try {
      final dynamic err = e;
      if (err.statusCode is int) return err.statusCode as int;
    } catch (_) {}
    if (e is DioException) return e.response?.statusCode;
    return null;
  }

  String? _extractErrorMessage(Object e) {
    try {
      final dynamic err = e;
      if (err.message is String && (err.message as String).trim().isNotEmpty) {
        return err.message as String;
      }
    } catch (_) {}
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return null;
  }
}