// Video call & Agora disabled
// import 'dart:async';
// import 'package:agora_rtc_engine/agora_rtc_engine.dart';
// import 'package:date_your_love/featured/call/provider/call_provider.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:go_router/go_router.dart';
// 
// class VideoCallScreen extends ConsumerStatefulWidget {
//   const VideoCallScreen({super.key});
// 
//   @override
//   ConsumerState<VideoCallScreen> createState() => _VideoCallScreenState();
// }
// 
// class _VideoCallScreenState extends ConsumerState<VideoCallScreen>
//     with SingleTickerProviderStateMixin {
//   bool _readyForPop = false;
//   bool _isDisposing = false;
// 
//   Timer? _ticker;
//   Duration _elapsed = Duration.zero;
// 
//   late final AnimationController _pulseController = AnimationController(
//     vsync: this,
//     duration: const Duration(milliseconds: 1100),
//   )..repeat(reverse: true);
//   late final Animation<double> _pulseAnim =
//   Tween<double>(begin: 1.0, end: 1.08).animate(
//     CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
//   );
// 
//   @override
//   void initState() {
//     super.initState();
//     Future.delayed(const Duration(milliseconds: 1500), () {
//       if (mounted) setState(() => _readyForPop = true);
//     });
//   }
// 
//   void _ensureTicker(DateTime? connectedAt) {
//     if (connectedAt == null) {
//       _ticker?.cancel();
//       _ticker = null;
//       return;
//     }
//     _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
//       if (!mounted) return;
//       setState(() => _elapsed = DateTime.now().difference(connectedAt));
//     });
//   }
// 
//   String _formatDuration(Duration d) {
//     final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
//     final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
//     return '$m:$s';
//   }
// 
//   @override
//   void dispose() {
//     _isDisposing = true;
//     _ticker?.cancel();
//     _pulseController.dispose();
//     super.dispose();
//   }
// 
//   @override
//   Widget build(BuildContext context) {
//     final call = ref.watch(callProvider);
//     _ensureTicker(call.connectedAt);
// 
//     ref.listen<CallUiState>(callProvider, (previous, next) {
//       if (next.phase == CallPhase.idle && previous?.phase != CallPhase.idle) {
//         _isDisposing = true;
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           if (mounted && context.canPop()) context.pop();
//         });
//       }
//     });
// 
//     final hasRemote = call.remoteUid != null && call.remoteUid! > 0;
// 
//     final showLocalPip =
//         call.phase == CallPhase.connecting || call.phase == CallPhase.ongoing;
// 
//     return PopScope(
//       canPop: false,
//       onPopInvokedWithResult: (didPop, _) {
//         if (didPop || _isDisposing) return;
//         if (_readyForPop && call.isActive) {
//           _isDisposing = true;
//           ref.read(callProvider.notifier).hangUp();
//         }
//       },
//       child: Scaffold(
//         backgroundColor: Colors.black,
//         body: Stack(
//           children: [
//             if (hasRemote)
//               _buildRemoteFullScreen(call)
//             else
//               _buildWaitingBackground(call),
// 
//             if (showLocalPip)
//               Positioned(
//                 top: 60,
//                 right: 16,
//                 child: Container(
//                   width: 110,
//                   height: 150,
//                   decoration: BoxDecoration(
//                     borderRadius: BorderRadius.circular(12),
//                     border: Border.all(color: Colors.white.withAlpha((244*0.5).toInt()), width: 2),
//                   ),
//                   clipBehavior: Clip.antiAlias,
//                   child: _buildLocalVideo(call),
//                 ),
//               ),
// 
//             Positioned(
//               top: 0,
//               left: 0,
//               right: 0,
//               child: Container(
//                 padding: const EdgeInsets.only(top: 10, bottom: 10, left: 16, right: 16),
//                 decoration: const BoxDecoration(
//                   gradient: LinearGradient(
//                     begin: Alignment.topCenter,
//                     end: Alignment.bottomCenter,
//                     colors: [Colors.black54, Colors.transparent],
//                   ),
//                 ),
//                 child: SafeArea(
//                   child: Row(children: [
//                     GestureDetector(
//                       onTap: () => ref.read(callProvider.notifier).hangUp(),
//                       child: Container(
//                         padding: const EdgeInsets.all(8),
//                         decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(20)),
//                         child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
//                       ),
//                     ),
//                     const SizedBox(width: 12),
//                     Expanded(
//                       child: Column(
//                         crossAxisAlignment: CrossAxisAlignment.start,
//                         children: [
//                           Row(
//                             children: [
//                               Flexible(
//                                 child: Text(
//                                   call.otherUserName?.isNotEmpty == true ? call.otherUserName! : 'Video Call',
//                                   overflow: TextOverflow.ellipsis,
//                                   style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
//                                 ),
//                               ),
//                               if (call.isRemoteMuted) ...[
//                                 const SizedBox(width: 6),
//                                 const Icon(Icons.mic_off, color: Colors.white70, size: 15),
//                                 const SizedBox(width: 3),
//                                 const Text(
//                                   'muted',
//                                   style: TextStyle(color: Colors.white70, fontSize: 13, fontStyle: FontStyle.italic),
//                                 ),
//                               ],
//                             ],
//                           ),
//                           if (call.connectedAt != null)
//                             Text(
//                               _formatDuration(_elapsed),
//                               style: const TextStyle(color: Colors.white70, fontSize: 13),
//                             ),
//                         ],
//                       ),
//                     ),
//                   ]),
//                 ),
//               ),
//             ),
// 
//             Positioned(
//               left: 0,
//               right: 0,
//               bottom: 0,
//               child: Container(
//                 padding: const EdgeInsets.only(bottom: 30, top: 15),
//                 decoration: const BoxDecoration(
//                   gradient: LinearGradient(
//                     begin: Alignment.bottomCenter,
//                     end: Alignment.topCenter,
//                     colors: [Colors.black54, Colors.transparent],
//                   ),
//                 ),
//                 child: SafeArea(
//                   child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
//                     _btn(
//                       call.isMuted ? Icons.mic_off : Icons.mic,
//                       call.isMuted ? Colors.white : Colors.white24,
//                       call.isMuted ? Colors.black : Colors.white,
//                       'Mute',
//                           () => ref.read(callProvider.notifier).toggleMute(),
//                     ),
//                     _btn(
//                       call.isCameraOff ? Icons.videocam_off : Icons.videocam,
//                       call.isCameraOff ? Colors.white : Colors.white24,
//                       call.isCameraOff ? Colors.black : Colors.white,
//                       'Video',
//                           () => ref.read(callProvider.notifier).toggleCamera(),
//                     ),
//                     _btn(Icons.call_end, Colors.red, Colors.white, 'End',
//                             () => ref.read(callProvider.notifier).hangUp(), size: 64),
//                     _btn(
//                       call.isSpeakerOn ? Icons.volume_up : Icons.volume_off,
//                       call.isSpeakerOn ? Colors.white24 : Colors.white,
//                       call.isSpeakerOn ? Colors.white : Colors.black,
//                       'Speaker',
//                           () => ref.read(callProvider.notifier).toggleSpeaker(),
//                     ),
//                     _btn(Icons.cameraswitch, Colors.white24, Colors.white, 'Flip',
//                             () => ref.read(callProvider.notifier).switchCamera()),
//                   ]),
//                 ),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// 
//   Widget _buildRemoteFullScreen(CallUiState call) {
//     final engine = ref.read(agoraServiceProvider).engine;
//     if (engine == null) return const Center(child: CircularProgressIndicator(color: Colors.white));
// 
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         AgoraVideoView(
//           controller: VideoViewController.remote(
//             rtcEngine: engine,
//             canvas: VideoCanvas(uid: call.remoteUid),
//             connection: RtcConnection(channelId: call.channelName ?? ''),
//           ),
//         ),
// 
//         if (call.isRemoteCameraOff)
//           Container(
//             color: Colors.black,
//             child: Center(
//               child: Column(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   CircleAvatar(
//                     radius: 52,
//                     backgroundColor: Colors.grey.shade800,
//                     backgroundImage: (call.otherUserAvatar?.isNotEmpty == true)
//                         ? NetworkImage(call.otherUserAvatar!)
//                         : null,
//                     child: (call.otherUserAvatar?.isNotEmpty != true)
//                         ? const Icon(Icons.person, color: Colors.white70, size: 46)
//                         : null,
//                   ),
//                   const SizedBox(height: 14),
//                   Text(
//                     call.otherUserName?.isNotEmpty == true ? call.otherUserName! : '',
//                     style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
//                   ),
//                   const SizedBox(height: 6),
//                   const Text('Camera is off', style: TextStyle(color: Colors.white70, fontSize: 13)),
//                   // ðŸ”‘ NEW â€” if camera AND mic both off, show it here too,
//                   // since the top-bar badge can get a bit easy to miss.
//                   if (call.isRemoteMuted) ...[
//                     const SizedBox(height: 4),
//                     const Row(
//                       mainAxisAlignment: MainAxisAlignment.center,
//                       children: [
//                         Icon(Icons.mic_off, color: Colors.white54, size: 14),
//                         SizedBox(width: 4),
//                         Text('Muted', style: TextStyle(color: Colors.white54, fontSize: 12)),
//                       ],
//                     ),
//                   ],
//                 ],
//               ),
//             ),
//           ),
//       ],
//     );
//   }
// 
//   Widget _buildWaitingBackground(CallUiState call) {
//     String message;
//     switch (call.phase) {
//       case CallPhase.outgoingRinging:
//         message = 'Ringing...';
//         break;
//       case CallPhase.connecting:
//         message = 'Connecting...';
//         break;
//       case CallPhase.ongoing:
//         message = 'Waiting for other person to join...';
//         break;
//       default:
//         message = '';
//     }
//     return Container(
//       color: Colors.black,
//       child: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             ScaleTransition(
//               scale: _pulseAnim,
//               child: CircleAvatar(
//                 radius: 52,
//                 backgroundColor: Colors.grey.shade800,
//                 backgroundImage: (call.otherUserAvatar?.isNotEmpty == true)
//                     ? NetworkImage(call.otherUserAvatar!)
//                     : null,
//                 child: (call.otherUserAvatar?.isNotEmpty != true)
//                     ? const Icon(Icons.person, color: Colors.white70, size: 46)
//                     : null,
//               ),
//             ),
//             const SizedBox(height: 22),
//             Text(
//               call.otherUserName?.isNotEmpty == true ? call.otherUserName! : '',
//               style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
//             ),
//             const SizedBox(height: 6),
//             Text(message, style: const TextStyle(color: Colors.white70, fontSize: 15)),
//           ],
//         ),
//       ),
//     );
//   }
// 
//   Widget _buildLocalVideo(CallUiState call) {
//     if (call.isCameraOff) {
//       return Container(
//         color: Colors.grey.shade800,
//         child: const Center(child: Icon(Icons.videocam_off, color: Colors.white54, size: 32)),
//       );
//     }
//     final engine = ref.read(agoraServiceProvider).engine;
//     if (engine == null) return const Center(child: CircularProgressIndicator(color: Colors.white54));
//     return AgoraVideoView(
//       controller: VideoViewController(
//         rtcEngine: engine,
//         canvas: const VideoCanvas(
//           uid: 0,
//           mirrorMode: VideoMirrorModeType.videoMirrorModeEnabled,
//         ),
//       ),
//     );
//   }
// 
//   Widget _btn(IconData icon, Color bg, Color ic, String label, VoidCallback tap, {double size = 52}) {
//     return Column(mainAxisSize: MainAxisSize.min, children: [
//       GestureDetector(
//         onTap: tap,
//         child: Container(
//           height: size,
//           width: size,
//           decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
//           child: Icon(icon, color: ic, size: size * 0.42),
//         ),
//       ),
//       const SizedBox(height: 4),
//       Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
//     ]);
//   }
// }
