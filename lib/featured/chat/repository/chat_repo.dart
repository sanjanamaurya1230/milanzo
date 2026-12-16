import 'dart:io';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/featured/chat/model/chat_message_model.dart';
import 'package:date_your_love/featured/chat/model/chat_room_model.dart';
import 'package:dio/dio.dart';


class ChatSendForbiddenException implements Exception {
  const ChatSendForbiddenException();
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
    required String roomId,
    required int receiverId,
    String? message,
    String? imageUrl,
  }) async {
    try {
      final response = await _client.post(
        ApiEndpoints.chatSendApiEndPoint,
        data: {
          'roomId': roomId,
          'receiverId': receiverId,
          if (message != null && message.isNotEmpty) 'message': message,
          if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
        },
      );
      return SendMessageResult.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      if (_isForbidden(e)) throw const ChatSendForbiddenException();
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

  Future<void> markDelivered(int messageId) async {
    await _client.patch('${ApiEndpoints.chatDeliveredApiEndPoint}/$messageId');
  }

  Future<void> markSeen(int messageId) async {
    await _client.patch('${ApiEndpoints.chatSeenApiEndPoint}/$messageId');
  }


  bool _isForbidden(Object e) {
    try {
      final dynamic err = e;
      if (err.statusCode == 403) return true;
    } catch (_) {}
    if (e is DioException && e.response?.statusCode == 403) return true;
    return false;
  }
}