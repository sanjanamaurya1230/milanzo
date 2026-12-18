// Video call & Agora disabled
// import 'package:agora_rtc_engine/agora_rtc_engine.dart';
// import 'package:date_your_love/dev/env.dart';
// import 'package:flutter/foundation.dart';
// import 'package:permission_handler/permission_handler.dart';
// 
// class AgoraService {
//   RtcEngine? _engine;
//   bool _isInitialized = false;
// 
//   RtcEngine? get engine => _engine;
//   bool get isInitialized => _isInitialized;
// 
//   Future<bool> requestPermissions() async {
//     final statuses = await [Permission.camera, Permission.microphone].request();
//     return statuses.values.every((s) => s.isGranted);
//   }
// 
//   Future<void> initEngine({
//     required void Function(int) onRemoteJoined,
//     required void Function(int) onRemoteLeft,
//     required void Function() onLocalJoined,
//     required void Function() onError,
//     void Function(int remoteUid, bool isOff)? onRemoteVideoMuted,
//     // ðŸ”‘ NEW â€” fires when the remote user mutes/unmutes their microphone.
//     void Function(int remoteUid, bool isMuted)? onRemoteAudioMuted,
//   }) async {
//     if (_isInitialized) return;
//     if (_engine != null) {
//       await _engine!.release();
//       _engine = null;
//     }
// 
//     _engine = createAgoraRtcEngine();
// 
//     await _engine!.initialize(RtcEngineContext(
//       appId: AppEnv.agoraAppId,
//       channelProfile: ChannelProfileType.channelProfileCommunication,
//     ));
// 
//     _engine!.registerEventHandler(RtcEngineEventHandler(
//       onJoinChannelSuccess: (conn, _) => onLocalJoined(),
//       onUserJoined: (conn, uid, _) => onRemoteJoined(uid),
//       onUserOffline: (conn, uid, _) => onRemoteLeft(uid),
//       onError: (err, msg) => debugPrint('âš ï¸ Agora error: $err | $msg'),
// 
//       onRemoteVideoStateChanged: (conn, remoteUid, state, reason, elapsed) {
//         if (reason == RemoteVideoStateReason.remoteVideoStateReasonRemoteMuted) {
//           debugPrint('ðŸ“· Remote camera OFF (uid=$remoteUid)');
//           onRemoteVideoMuted?.call(remoteUid, true);
//         } else if (reason == RemoteVideoStateReason.remoteVideoStateReasonRemoteUnmuted) {
//           debugPrint('ðŸ“· Remote camera ON (uid=$remoteUid)');
//           onRemoteVideoMuted?.call(remoteUid, false);
//         }
//       },
// 
//       // ðŸ”‘ NEW â€” same idea as video: Agora tells us automatically when the
//       // other person mutes/unmutes their mic via muteLocalAudioStream.
//       onRemoteAudioStateChanged: (conn, remoteUid, state, reason, elapsed) {
//         if (reason == RemoteAudioStateReason.remoteAudioReasonRemoteMuted) {
//           debugPrint('ðŸ”‡ Remote mic OFF (uid=$remoteUid)');
//           onRemoteAudioMuted?.call(remoteUid, true);
//         } else if (reason == RemoteAudioStateReason.remoteAudioReasonRemoteUnmuted) {
//           debugPrint('ðŸ”Š Remote mic ON (uid=$remoteUid)');
//           onRemoteAudioMuted?.call(remoteUid, false);
//         }
//       },
//     ));
// 
//     await _engine!.enableVideo();
//     await _engine!.enableAudio();
//     try { await _engine!.setAudioProfile(profile: AudioProfileType.audioProfileSpeechStandard); } catch (_) {}
//     try { await _engine!.setEnableSpeakerphone(true); } catch (_) {}
//     try { await _engine!.adjustRecordingSignalVolume(100); } catch (_) {}
//     try { await _engine!.adjustPlaybackSignalVolume(100); } catch (_) {}
//     await _engine!.startPreview();
//     _isInitialized = true;
//   }
// 
//   Future<void> joinChannel({
//     required String channelName,
//     required String token,
//     required int uid,
//   }) async {
//     await _engine?.joinChannel(
//       token: token,
//       channelId: channelName,
//       uid: uid,
//       options: const ChannelMediaOptions(
//         channelProfile: ChannelProfileType.channelProfileCommunication,
//         publishCameraTrack: true,
//         publishMicrophoneTrack: true,
//         autoSubscribeAudio: true,
//         autoSubscribeVideo: true,
//       ),
//     );
//   }
// 
//   Future<void> toggleMute(bool mute) async {
//     try {
//       await _engine?.muteLocalAudioStream(mute);
//       await _engine?.enableLocalAudio(!mute);
//     } catch (e) {
//       debugPrint('âš ï¸ toggleMute failed: $e');
//     }
//   }
// 
//   Future<void> toggleCamera(bool disable) async {
//     try {
//       await _engine?.muteLocalVideoStream(disable);
//       await _engine?.enableLocalVideo(!disable);
//     } catch (e) {
//       debugPrint('âš ï¸ toggleCamera failed: $e');
//     }
//   }
// 
//   Future<void> switchCamera() async {
//     try {
//       await _engine?.switchCamera();
//     } catch (e) {
//       debugPrint('âš ï¸ switchCamera failed: $e');
//     }
//   }
// 
//   Future<void> setEnableSpeakerphone(bool enable) async {
//     try { await _engine?.setEnableSpeakerphone(enable); } catch (_) {}
//   }
// 
//   Future<void> leave() async {
//     try { await _engine?.leaveChannel(); } catch (_) {}
//     _engine = null;
//     _isInitialized = false;
//   }
// 
//   Future<void> dispose() async {
//     try {
//       await _engine?.leaveChannel();
//       await _engine?.release();
//     } catch (_) {}
//     _engine = null;
//     _isInitialized = false;
//   }
// }
