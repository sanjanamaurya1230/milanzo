import 'package:date_your_love/dev/env.dart';

class ApiEndpoints {
  static String get baseUrl => AppEnv.baseUrl;
  static const String sendOtpApiEndPoint = 'otp/send';
  static const String verifyOtpApiEndPoint = 'otp/verify';
  static const String chooseListApiEndPoint = 'options';
  static const String registerApiEndPoint = 'register';
  static const String configApiEndPoint = 'setting';
  static const String profileApiEndPoint = 'profile/me';
  static const String updateProfileApiEndPoint = 'updateprofile/me';
  static const String swipeApiEndPoint = 'swipe/feed';
  static const String swipeLikeApiEndPoint = 'like';
  static const String likeListApiEndPoint = 'likelist';
  static const String plansListApiEndPoint = 'plans';
  static const String subscribeApiEndPoint = 'subscribe';
  static const String matchesApiEndPoint = 'like/matches';
  static const String chatRoomsApiEndPoint = 'chat/rooms';
  static const String exploreApiEndPoint = 'explore';

  // Chat
  static const String chatMessagesApiEndPoint = 'chat/messages';
  static const String chatSendApiEndPoint = 'chat/send';
  static const String chatUploadImageApiEndPoint = 'chat/upload-image';
  static const String chatUploadAudioApiEndPoint = 'chat/upload-audio';
  static const String chatDeliveredApiEndPoint = 'chat/delivered';
  static const String chatSeenApiEndPoint = 'chat/seen';

  // Video call
  static const String callRequestApiEndPoint = 'call/request';
  static const String callRespondApiEndPoint = 'call/respond';
  static const String callEndApiEndPoint = 'call/end';

  // Profile actions
  static const String profileReportApiEndPoint = 'profile/report';
  static const String profileBlockApiEndPoint = 'profile/block';
  static const String profileUnblockApiEndPoint = 'profile/unblock';
  static const String locationUpdateApiEndPoint = 'profile/location_update';
  static const String blueTickVerifyApiEndPoint = 'profile/bluetickverify';
  static const String bannersApiEndPoint = 'banners';
}