import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:date_your_love/featured/auth/screen/add_email_screen.dart';
import 'package:date_your_love/featured/auth/screen/login_screen.dart';
import 'package:date_your_love/featured/auth/screen/otp_screen.dart';
// import 'package:date_your_love/featured/call/screen/incoming_call_screen.dart';
// import 'package:date_your_love/featured/call/screen/video_call_screen.dart';
import 'package:date_your_love/featured/chat/screen/chat_room_screen.dart';
import 'package:date_your_love/featured/navbar/screen/bottom_nav_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/age_preference_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/dob_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/first_name_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/gender_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/habits_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/height_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/interested_in_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/location_permission_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/looking_for_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/nice_to_meet_you_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/photo_upload_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/religion_language_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/selfie_verification_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/voice_verification_screen.dart';
import 'package:date_your_love/featured/onboarding/screens/welcome_complete_screen.dart';
import 'package:date_your_love/featured/profile/screen/aadhaar_verification_screen.dart';
import 'package:date_your_love/featured/profile/screen/help_support_screen.dart';
import 'package:date_your_love/featured/profile/screen/report_screen.dart';
import 'package:date_your_love/featured/splash/screen/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    navigatorKey: sl<GlobalKey<NavigatorState>>(),
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        pageBuilder: (context, state) => _fadePage(
          key: state.pageKey,
          child: const SplashScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const LoginScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.otp,
        pageBuilder: (context, state) {
          final phone = (state.extra as String?) ?? '';
          return _slidePage(
            key: state.pageKey,
            child: OtpScreen(phoneNumber: phone),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.addEmail,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const AddEmailScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.firstName,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const FirstNameScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.dob,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const DobScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.gender,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const GenderScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.interestedIn,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const InterestedInScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.agePreference,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const AgePreferenceScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.niceToMeetYou,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const NiceToMeetYouScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.height,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const HeightScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.lookingFor,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const LookingForScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.religionLanguage,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const ReligionLanguageScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.habits,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const HabitsScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.photos,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const PhotoUploadScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.selfieVerification,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const SelfieVerificationScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.voiceVerification,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const VoiceVerificationScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.location,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const LocationPermissionScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.welcomeComplete,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const WelcomeCompleteScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.helpSupport,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const HelpSupportScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.reportProblem,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const ReportProblemScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.blueTickVerify,
        pageBuilder: (context, state) => _slidePage(
          key: state.pageKey,
          child: const AadhaarVerificationScreen(),
        ),
      ),
      GoRoute(
        path: AppRoutes.bottomNav,
        pageBuilder: (context, state) => _zoomFadePage(
          key: state.pageKey,
          child: const BottomNavScreen(),
        ),
      ),
      // GoRoute(
      //   path: AppRoutes.incomingCall,
      //   pageBuilder: (context, state) => _fadePage(
      //     key: state.pageKey,
      //     child: const IncomingCallScreen(),
      //   ),
      // ),
      // GoRoute(
      //   path: AppRoutes.videoCall,
      //   pageBuilder: (context, state) => _fadePage(
      //     key: state.pageKey,
      //     child: const VideoCallScreen(),
      //   ),
      // ),
      GoRoute(
        path: AppRoutes.chatRoom,
        pageBuilder: (context, state) {
          final args = state.extra as ChatRoomRouteArgs?;  // ✅ Change to ChatRoomRouteArgs
          if (args == null) {
            return _slidePage(key: state.pageKey, child: const SizedBox.shrink());
          }
          return _slidePage(key: state.pageKey, child: ChatRoomScreen(args: args));
        },
      ),
    ],
  );
});

CustomTransitionPage _slidePage({
  required LocalKey key,
  required Widget child,
  Duration duration = const Duration(milliseconds: 420),
}) {
  return CustomTransitionPage(
    key: key,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final entrance = CurvedAnimation(parent: animation, curve: Curves.easeOutQuint);

      final slide = Tween<Offset>(
        begin: const Offset(0.10, 0),
        end: Offset.zero,
      ).animate(entrance);

      final scale = Tween<double>(begin: 0.96, end: 1.0).animate(entrance);

      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      final exit = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeInCubic);
      final outSlide = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.06, 0),
      ).animate(exit);
      final outScale = Tween<double>(begin: 1.0, end: 0.97).animate(exit);
      final outFade = Tween<double>(begin: 1.0, end: 0.4).animate(exit);

      return SlideTransition(
        position: outSlide,
        child: ScaleTransition(
          scale: outScale,
          child: FadeTransition(
            opacity: outFade,
            child: FadeTransition(
              opacity: fade,
              child: SlideTransition(
                position: slide,
                child: ScaleTransition(scale: scale, child: child),
              ),
            ),
          ),
        ),
      );
    },
  );
}

CustomTransitionPage _fadePage({
  required LocalKey key,
  required Widget child,
  Duration duration = const Duration(milliseconds: 420),
}) {
  return CustomTransitionPage(
    key: key,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      final scale = Tween<double>(begin: 0.98, end: 1.0).animate(fade);
      return FadeTransition(
        opacity: fade,
        child: ScaleTransition(scale: scale, child: child),
      );
    },
  );
}

CustomTransitionPage _zoomFadePage({
  required LocalKey key,
  required Widget child,
  Duration duration = const Duration(milliseconds: 520),
}) {
  return CustomTransitionPage(
    key: key,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final entrance = CurvedAnimation(parent: animation, curve: Curves.easeOutQuint);
      final fade = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      final scale = Tween<double>(begin: 0.92, end: 1.0).animate(entrance);
      return FadeTransition(
        opacity: fade,
        child: ScaleTransition(scale: scale, child: child),
      );
    },
  );
}