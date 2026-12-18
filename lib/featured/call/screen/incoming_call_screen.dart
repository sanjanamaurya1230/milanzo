// Video call & Agora disabled
// import 'package:date_your_love/app/app_provider.dart';
// import 'package:date_your_love/core/constant/app_colors.dart';
// import 'package:date_your_love/core/constant/app_dimensions.dart';
// import 'package:date_your_love/core/constant/app_fonts.dart';
// import 'package:date_your_love/core/routes/app_routes.dart';
// import 'package:date_your_love/featured/call/provider/call_provider.dart';
// import 'package:date_your_love/shared/widgets/app_text.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:go_router/go_router.dart';
// 
// class IncomingCallScreen extends ConsumerStatefulWidget {
//   const IncomingCallScreen({super.key});
// 
//   @override
//   ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
// }
// 
// class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen> {
//   bool _hasNavigated = false;
// 
//   @override
//   Widget build(BuildContext context) {
//     final isDark = ref.watch(isDarkModeProvider);
//     final call = ref.watch(callProvider);
// 
//     ref.listen<CallUiState>(callProvider, (previous, next) {
//       if (_hasNavigated) return;
// 
//       if (next.phase == CallPhase.connecting || next.phase == CallPhase.ongoing) {
//         _hasNavigated = true;
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           if (mounted) {
//             context.pushReplacement(AppRoutes.videoCall);
//           }
//         });
//       }
// 
//       if (next.phase == CallPhase.idle && previous!.phase != CallPhase.idle) {
//         WidgetsBinding.instance.addPostFrameCallback((_) {
//           if (mounted && context.canPop()) {
//             context.pop();
//           }
//         });
//       }
//     });
// 
//     return PopScope(
//       canPop: false,
//       onPopInvokedWithResult: (didPop, _) {
//         if (didPop) return;
//         if (call.phase == CallPhase.incomingRinging && !_hasNavigated) {
//           ref.read(callProvider.notifier).declineIncoming();
//         }
//       },
//       child: Scaffold(
//         backgroundColor: const Color(0xFF120014),
//         body: SafeArea(
//           child: Column(
//             children: [
//               const Spacer(),
//               CircleAvatar(
//                 radius: 64,
//                 backgroundColor: AppColors.card(isDark),
//                 backgroundImage: (call.otherUserAvatar != null && call.otherUserAvatar!.isNotEmpty)
//                     ? NetworkImage(call.otherUserAvatar!)
//                     : null,
//                 child: (call.otherUserAvatar == null || call.otherUserAvatar!.isEmpty)
//                     ? const Icon(Icons.person, color: Colors.white70, size: 56)
//                     : null,
//               ),
//               AppSpacing.h20,
//               AppText(
//                 title: call.otherUserName?.isNotEmpty == true
//                     ? call.otherUserName!
//                     : 'Incoming Call',
//                 fontFamily: AppFonts.urbanistBold,
//                 fontSize: AppFontSize.xxl,
//                 color: Colors.white,
//               ),
//               AppSpacing.h8,
//               const AppText(
//                 title: 'Incoming video callâ€¦',
//                 fontFamily: AppFonts.urbanistMed,
//                 fontSize: AppFontSize.md,
//                 color: Colors.white70,
//               ),
//               const Spacer(),
//               Padding(
//                 padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
//                 child: Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     _RoundActionButton(
//                       icon: Icons.call_end_rounded,
//                       color: AppColors.error,
//                       label: 'Decline',
//                       onTap: () => ref.read(callProvider.notifier).declineIncoming(),
//                     ),
//                     _RoundActionButton(
//                       icon: Icons.videocam_rounded,
//                       color: Colors.greenAccent.shade400,
//                       label: 'Accept',
//                       onTap: () => ref.read(callProvider.notifier).acceptIncoming(),
//                     ),
//                   ],
//                 ),
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
// 
// class _RoundActionButton extends StatelessWidget {
//   final IconData icon;
//   final Color color;
//   final String label;
//   final VoidCallback onTap;
// 
//   const _RoundActionButton({
//     required this.icon,
//     required this.color,
//     required this.label,
//     required this.onTap,
//   });
// 
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         GestureDetector(
//           onTap: onTap,
//           child: Container(
//             height: 64,
//             width: 64,
//             decoration: BoxDecoration(color: color, shape: BoxShape.circle),
//             child: Icon(icon, color: Colors.white, size: 28),
//           ),
//         ),
//         AppSpacing.h8,
//         AppText(
//           title: label,
//           fontFamily: AppFonts.urbanistMed,
//           fontSize: AppFontSize.sm,
//           color: Colors.white70,
//         ),
//       ],
//     );
//   }
// }
