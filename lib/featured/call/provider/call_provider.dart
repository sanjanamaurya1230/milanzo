// Video call & Agora disabled
// import 'dart:async';
// import 'package:date_your_love/core/network/api_client.dart';
// import 'package:date_your_love/core/storage/local_storage.dart';
// import 'package:date_your_love/featured/call/model/call_model.dart';
// import 'package:date_your_love/featured/call/repository/call_repo.dart';
// import 'package:date_your_love/featured/chat/provider/chat_room_provider.dart';
// import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
// import 'package:date_your_love/featured/swipe/provider/matches_provider.dart';
// import 'package:date_your_love/services/agora_service.dart';
// import 'package:date_your_love/services/ringtone_service.dart';
// import 'package:date_your_love/services/service_locator.dart';
// import 'package:flutter/foundation.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// 
// final callRepositoryProvider = Provider<CallRepository>((ref) {
//   return CallRepository(sl<ApiClient>());
// });
// 
// final agoraServiceProvider = Provider<AgoraService>((ref) {
//   final service = AgoraService();
//   ref.onDispose(service.dispose);
//   return service;
// });
// 
// final ringtoneServiceProvider = Provider<RingtoneService>((ref) {
//   final service = RingtoneService();
//   ref.onDispose(service.dispose);
//   return service;
// });
// 
// enum CallPhase {
//   idle,
//   outgoingRinging,
//   incomingRinging,
//   connecting,
//   ongoing,
// }
// 
// enum CallEndReason {
//   none,
//   hangUp,
//   declined,
//   missedByMe,
//   noAnswer,
//   busy,
//   remoteEnded,
//   error,
// }
// 
// enum _RawEnd { declined, busy, ended, missedEvent }
// 
// class CallUiState {
//   final CallPhase phase;
//   final String? callId;
//   final String? channelName;
//   final int? otherUserId;
//   final String? otherUserName;
//   final String? otherUserAvatar;
//   final bool isCaller;
//   final int? localUid;
//   final int? remoteUid;
//   final bool isMuted;
//   final bool isCameraOff;
//   final bool isSpeakerOn;
//   final bool isRemoteCameraOff;
//   final bool isRemoteMuted; // ðŸ”‘ NEW â€” remote person's mic state
//   final CallEndReason endReason;
//   final DateTime? connectedAt;
// 
//   const CallUiState({
//     this.phase = CallPhase.idle,
//     this.callId,
//     this.channelName,
//     this.otherUserId,
//     this.otherUserName,
//     this.otherUserAvatar,
//     this.isCaller = false,
//     this.localUid,
//     this.remoteUid,
//     this.isMuted = false,
//     this.isCameraOff = false,
//     this.isSpeakerOn = true,
//     this.isRemoteCameraOff = false,
//     this.isRemoteMuted = false, // ðŸ”‘ NEW
//     this.endReason = CallEndReason.none,
//     this.connectedAt,
//   });
// 
//   bool get isActive => phase != CallPhase.idle;
// 
//   bool get wasStillRinging =>
//       phase == CallPhase.incomingRinging || phase == CallPhase.outgoingRinging;
// 
//   CallUiState copyWith({
//     CallPhase? phase,
//     String? callId,
//     String? channelName,
//     int? otherUserId,
//     String? otherUserName,
//     String? otherUserAvatar,
//     bool? isCaller,
//     int? localUid,
//     int? remoteUid,
//     bool? isMuted,
//     bool? isCameraOff,
//     bool? isSpeakerOn,
//     bool? isRemoteCameraOff,
//     bool? isRemoteMuted, // ðŸ”‘ NEW
//     CallEndReason? endReason,
//     DateTime? connectedAt,
//   }) {
//     return CallUiState(
//       phase: phase ?? this.phase,
//       callId: callId ?? this.callId,
//       channelName: channelName ?? this.channelName,
//       otherUserId: otherUserId ?? this.otherUserId,
//       otherUserName: otherUserName ?? this.otherUserName,
//       otherUserAvatar: otherUserAvatar ?? this.otherUserAvatar,
//       isCaller: isCaller ?? this.isCaller,
//       localUid: localUid ?? this.localUid,
//       remoteUid: remoteUid ?? this.remoteUid,
//       isMuted: isMuted ?? this.isMuted,
//       isCameraOff: isCameraOff ?? this.isCameraOff,
//       isSpeakerOn: isSpeakerOn ?? this.isSpeakerOn,
//       isRemoteCameraOff: isRemoteCameraOff ?? this.isRemoteCameraOff,
//       isRemoteMuted: isRemoteMuted ?? this.isRemoteMuted, // ðŸ”‘ NEW
//       endReason: endReason ?? this.endReason,
//       connectedAt: connectedAt ?? this.connectedAt,
//     );
//   }
// }
// 
// enum StartCallResult { ringing, busy, error }
// 
// class CallNotifier extends Notifier<CallUiState> {
//   StreamSubscription<IncomingCallPayload>? _incomingSub;
//   StreamSubscription<CallAcceptedPayload>? _acceptedSub;
//   StreamSubscription<Map<String, dynamic>>? _declinedSub;
//   StreamSubscription<Map<String, dynamic>>? _busySub;
//   StreamSubscription<Map<String, dynamic>>? _endedSub;
//   StreamSubscription<Map<String, dynamic>>? _missedSub;
// 
//   Timer? _connectTimeout;
//   static const _connectTimeoutDuration = Duration(seconds: 30);
// 
//   Timer? _ringTimeout;
//   static const _ringTimeoutDuration = Duration(seconds: 45);
// 
//   @override
//   CallUiState build() {
//     final socketService = ref.read(socketServiceProvider);
// 
//     _incomingSub = socketService.incomingCall.listen(_onIncomingCall);
//     _acceptedSub = socketService.callAccepted.listen(_onCallAccepted);
//     _declinedSub = socketService.callDeclined.listen((_) => _onRemoteEnd(_RawEnd.declined));
//     _busySub = socketService.callBusy.listen((_) => _onRemoteEnd(_RawEnd.busy));
//     _endedSub = socketService.callEnded.listen((_) => _onRemoteEnd(_RawEnd.ended));
//     _missedSub = socketService.callMissed.listen((_) => _onRemoteEnd(_RawEnd.missedEvent));
// 
//     ref.onDispose(() {
//       _incomingSub?.cancel();
//       _acceptedSub?.cancel();
//       _declinedSub?.cancel();
//       _busySub?.cancel();
//       _endedSub?.cancel();
//       _missedSub?.cancel();
//       _connectTimeout?.cancel();
//       _ringTimeout?.cancel();
//       ref.read(ringtoneServiceProvider).stop();
//     });
// 
//     return const CallUiState();
//   }
// 
//   String? _resolveCallerName(int callerId) {
//     final rooms = ref.read(chatRoomsProvider).value;
//     final roomMatch = rooms?.where((r) => r.otherUser.id == callerId).toList();
//     if (roomMatch != null && roomMatch.isNotEmpty) {
//       final name = roomMatch.first.otherUser.firstName;
//       if (name.isNotEmpty) return name;
//     }
//     final matches = ref.read(matchesProvider).value;
//     final matchHit = matches?.where((m) => m.id == callerId).toList();
//     if (matchHit != null && matchHit.isNotEmpty) {
//       final name = matchHit.first.firstName;
//       if (name.isNotEmpty) return name;
//     }
//     return null;
//   }
// 
//   String? _resolveCallerAvatar(int callerId) {
//     final rooms = ref.read(chatRoomsProvider).value;
//     final roomMatch = rooms?.where((r) => r.otherUser.id == callerId).toList();
//     if (roomMatch != null && roomMatch.isNotEmpty) {
//       final avatar = roomMatch.first.otherUser.avatarUrl;
//       if (avatar != null && avatar.isNotEmpty) return avatar;
//     }
//     final matches = ref.read(matchesProvider).value;
//     final matchHit = matches?.where((m) => m.id == callerId).toList();
//     if (matchHit != null && matchHit.isNotEmpty) {
//       return matchHit.first.avatarUrl;
//     }
//     return null;
//   }
// 
//   void _onIncomingCall(IncomingCallPayload payload) {
//     if (state.isActive) return;
// 
//     final name = (payload.callerName != null && payload.callerName!.trim().isNotEmpty)
//         ? payload.callerName
//         : _resolveCallerName(payload.callerId);
// 
//     final avatar = (payload.callerAvatar != null && payload.callerAvatar!.isNotEmpty)
//         ? payload.callerAvatar
//         : _resolveCallerAvatar(payload.callerId);
// 
//     debugPrint('ðŸ“ž Incoming call from: ${name ?? "Unknown"} (ID: ${payload.callerId}) channel=${payload.channelName}');
// 
//     state = CallUiState(
//       phase: CallPhase.incomingRinging,
//       callId: payload.callId,
//       channelName: payload.channelName,
//       otherUserId: payload.callerId,
//       otherUserName: name ?? 'User ${payload.callerId}',
//       otherUserAvatar: avatar,
//       isCaller: false,
//     );
// 
//     ref.read(ringtoneServiceProvider).playIncoming();
//   }
// 
//   Future<StartCallResult> startCall({
//     required int calleeId,
//     required String calleeName,
//     String? calleeAvatar,
//   }) async {
//     if (state.isActive) return StartCallResult.error;
//     try {
//       final repo = ref.read(callRepositoryProvider);
//       final result = await repo.requestCall(calleeId: calleeId);
//       state = CallUiState(
//         phase: CallPhase.outgoingRinging,
//         callId: result.callId,
//         otherUserId: calleeId,
//         otherUserName: calleeName,
//         otherUserAvatar: calleeAvatar,
//         isCaller: true,
//       );
//       debugPrint('ðŸ“ž Outgoing call started, callId: ${result.callId}');
//       _startRingTimeout();
//       return StartCallResult.ringing;
//     } on CalleeBusyException {
//       return StartCallResult.busy;
//     } catch (_) {
//       return StartCallResult.error;
//     }
//   }
// 
//   void _startRingTimeout() {
//     _ringTimeout?.cancel();
//     _ringTimeout = Timer(_ringTimeoutDuration, () {
//       if (state.phase == CallPhase.outgoingRinging) {
//         debugPrint('â±ï¸ No answer within ${_ringTimeoutDuration.inSeconds}s â€” resolving as No answer.');
//         _reset(CallEndReason.noAnswer, notifyBackend: true);
//       }
//     });
//   }
// 
//   Future<void> _onCallAccepted(CallAcceptedPayload payload) async {
//     debugPrint('ðŸ“ž CALLER: Received callAccepted for callId: ${payload.callId} (mine: ${state.callId}) channel=${payload.channelName} uid=${payload.uid}');
//     if (state.callId != payload.callId) {
//       debugPrint('âš ï¸ CALLER: callId mismatch â€” ignoring callAccepted event.');
//       return;
//     }
//     if (state.phase != CallPhase.outgoingRinging) {
//       debugPrint('âš ï¸ CALLER: got callAccepted but phase is ${state.phase}, not outgoingRinging â€” ignoring.');
//       return;
//     }
// 
//     _ringTimeout?.cancel();
//     _ringTimeout = null;
// 
//     debugPrint('âœ… CALLER: Joining Agora channel: ${payload.channelName} as uid ${payload.uid}');
//     state = state.copyWith(phase: CallPhase.connecting, channelName: payload.channelName);
//     await _joinAgora(token: payload.agoraToken, uid: payload.uid);
//   }
// 
//   Future<void> acceptIncoming() async {
//     if (state.phase != CallPhase.incomingRinging || state.callId == null) return;
// 
//     ref.read(ringtoneServiceProvider).stop();
//     debugPrint('ðŸ“ž CALLEE: Accepting incoming call: ${state.callId}');
//     state = state.copyWith(phase: CallPhase.connecting);
// 
//     try {
//       final repo = ref.read(callRepositoryProvider);
//       final result = await repo.respondCall(callId: state.callId!, action: 'accept');
// 
//       if (result == null || result.agoraToken.isEmpty) {
//         debugPrint('âŒ CALLEE: respondCall returned no token â€” cannot join Agora.');
//         _reset(CallEndReason.error, notifyBackend: true);
//         return;
//       }
// 
//       debugPrint('âœ… CALLEE: Got token, joining Agora channel=${result.channelName} uid=${result.uid}');
//       state = state.copyWith(channelName: result.channelName);
//       await _joinAgora(token: result.agoraToken, uid: result.uid);
//     } catch (e) {
//       debugPrint('âŒ Error accepting: $e');
//       _reset(CallEndReason.error, notifyBackend: true);
//     }
//   }
// 
//   Future<void> declineIncoming() async {
//     if (state.callId == null) return;
//     ref.read(ringtoneServiceProvider).stop();
//     try {
//       await ref.read(callRepositoryProvider).respondCall(callId: state.callId!, action: 'decline');
//     } catch (_) {}
//     _reset(CallEndReason.missedByMe, notifyBackend: false);
//   }
// 
//   Future<void> hangUp() async {
//     if (!state.isActive) return;
//     _reset(CallEndReason.hangUp, notifyBackend: true);
//   }
// 
//   void _onRemoteEnd(_RawEnd raw) {
//     if (!state.isActive) return;
//     final reason = _resolveEndReason(raw);
//     _reset(reason, notifyBackend: false);
//   }
// 
//   CallEndReason _resolveEndReason(_RawEnd raw) {
//     final neverAnswered = state.wasStillRinging;
// 
//     switch (raw) {
//       case _RawEnd.declined:
//         return CallEndReason.declined;
// 
//       case _RawEnd.busy:
//         return CallEndReason.busy;
// 
//       case _RawEnd.missedEvent:
//         return state.isCaller ? CallEndReason.noAnswer : CallEndReason.missedByMe;
// 
//       case _RawEnd.ended:
//         if (neverAnswered) {
//           return state.isCaller ? CallEndReason.noAnswer : CallEndReason.missedByMe;
//         }
//         return CallEndReason.remoteEnded;
//     }
//   }
// 
//   Future<void> _joinAgora({required String token, int? uid}) async {
//     debugPrint('ðŸŽ¥ Joining Agora... isCaller: ${state.isCaller}');
//     final agora = ref.read(agoraServiceProvider);
// 
//     final granted = await agora.requestPermissions();
//     if (!granted) {
//       debugPrint('âŒ Camera/Mic permission not granted â€” cannot join.');
//       _reset(CallEndReason.error, notifyBackend: true);
//       return;
//     }
// 
//     final myUid = uid ?? int.tryParse(LocalStorage.getUserId() ?? '') ?? 0;
// 
//     debugPrint('ðŸ”— JOIN DETAILS -> channel="${state.channelName}" myUid=$myUid isCaller=${state.isCaller}');
// 
//     try {
//       await agora.initEngine(
//         onLocalJoined: () {
//           debugPrint('âœ… onLocalJoined UID: $myUid');
//           if (state.phase != CallPhase.ongoing) {
//             state = state.copyWith(
//               phase: CallPhase.ongoing,
//               localUid: myUid,
//               connectedAt: DateTime.now(),
//             );
//           }
//           _startConnectTimeout();
//         },
//         onRemoteJoined: (remoteUid) {
//           debugPrint('âœ… Remote joined: $remoteUid');
//           _connectTimeout?.cancel();
//           // Reset stale flags whenever a (new) remote user joins, so a
//           // previous call's state can't leak into this one.
//           state = state.copyWith(
//             remoteUid: remoteUid,
//             isRemoteCameraOff: false,
//             isRemoteMuted: false, // ðŸ”‘ NEW
//           );
//         },
//         onRemoteLeft: (remoteUid) {
//           debugPrint('ðŸ‘‹ Remote left: $remoteUid');
//           _onRemoteEnd(_RawEnd.ended);
//         },
//         onError: () {
//           debugPrint('âš ï¸ Agora onError - ignoring');
//         },
//         onRemoteVideoMuted: (remoteUid, isOff) {
//           state = state.copyWith(isRemoteCameraOff: isOff);
//         },
//         // ðŸ”‘ NEW â€” WhatsApp-style remote mic-muted detection.
//         onRemoteAudioMuted: (remoteUid, isMutedNow) {
//           state = state.copyWith(isRemoteMuted: isMutedNow);
//         },
//       );
// 
//       await agora.joinChannel(
//         channelName: state.channelName ?? '',
//         token: token,
//         uid: myUid,
//       );
// 
//       debugPrint('âœ… Channel joined');
//       _startConnectTimeout();
// 
//       if (state.phase == CallPhase.connecting) {
//         state = state.copyWith(
//           phase: CallPhase.ongoing,
//           localUid: myUid,
//           connectedAt: DateTime.now(),
//         );
//       }
//     } catch (e) {
//       debugPrint('âŒ Agora join failed: $e');
//       _reset(CallEndReason.error, notifyBackend: true);
//     }
//   }
// 
//   void _startConnectTimeout() {
//     _connectTimeout?.cancel();
//     _connectTimeout = Timer(_connectTimeoutDuration, () {
//       final noRemoteYet = state.remoteUid == null || state.remoteUid == 0;
//       if (state.isActive && noRemoteYet) {
//         debugPrint('â±ï¸ No remote user joined within ${_connectTimeoutDuration.inSeconds}s â€” ending call as missed.');
//         _reset(CallEndReason.noAnswer, notifyBackend: true);
//       }
//     });
//   }
// 
//   Future<void> toggleMute() async {
//     final next = !state.isMuted;
//     await ref.read(agoraServiceProvider).toggleMute(next);
//     state = state.copyWith(isMuted: next);
//   }
// 
//   Future<void> toggleCamera() async {
//     final next = !state.isCameraOff;
//     await ref.read(agoraServiceProvider).toggleCamera(next);
//     state = state.copyWith(isCameraOff: next);
//   }
// 
//   Future<void> switchCamera() => ref.read(agoraServiceProvider).switchCamera();
// 
//   Future<void> toggleSpeaker() async {
//     final next = !state.isSpeakerOn;
//     await ref.read(agoraServiceProvider).setEnableSpeakerphone(next);
//     state = state.copyWith(isSpeakerOn: next);
//   }
// 
//   void _reset(CallEndReason reason, {required bool notifyBackend}) {
//     final callId = state.callId;
//     _connectTimeout?.cancel();
//     _connectTimeout = null;
//     _ringTimeout?.cancel();
//     _ringTimeout = null;
//     ref.read(ringtoneServiceProvider).stop();
//     try { ref.read(agoraServiceProvider).leave(); } catch (_) {}
//     state = CallUiState(endReason: reason);
//     if (notifyBackend && callId != null && callId.isNotEmpty) {
//       _notifyBackendCallEnded(callId);
//     }
// 
//     ref.read(chatRoomsProvider.notifier).silentRefresh();
//   }
// 
//   Future<void> _notifyBackendCallEnded(String callId) async {
//     try { await ref.read(callRepositoryProvider).endCall(callId: callId); } catch (_) {}
//   }
// 
//   void clearEndReason() {
//     if (state.endReason != CallEndReason.none) {
//       state = state.copyWith(endReason: CallEndReason.none);
//     }
//   }
// }
// 
// final callProvider = NotifierProvider<CallNotifier, CallUiState>(CallNotifier.new);
