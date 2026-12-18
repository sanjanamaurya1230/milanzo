import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:smart_auth/smart_auth.dart';

/// Listens for incoming OTP SMS messages on Android using Google Play Services
/// (User Consent API & SMS Retriever API) and extracts the numeric code.
class OtpAutofillService {
  final SmartAuth _smartAuth = SmartAuth.instance;
  bool _isDisposed = false;

  /// Starts listening for an incoming SMS containing a [codeLength]-digit OTP.
  Future<void> startListening({
    required int codeLength,
    required ValueChanged<String> onCodeDetected,
  }) async {
    if (_isDisposed || kIsWeb || !Platform.isAndroid) return;

    await stopListening();
    if (_isDisposed) return;

    final codePattern = RegExp('\\b(\\d{$codeLength})\\b');

    // Listen via SMS User Consent API (works with any SMS format).
    _smartAuth.getSmsWithUserConsentApi().then((res) {
      if (_isDisposed || !res.hasData) return;
      final sms = res.data?.sms;
      if (sms == null) return;
      final match = codePattern.firstMatch(sms);
      final code = match?.group(1);
      if (code != null) {
        onCodeDetected(code);
      }
    }).catchError((_) {});

    // Also listen via SMS Retriever API (zero-tap when app hash is included).
    _smartAuth.getSmsWithRetrieverApi().then((res) {
      if (_isDisposed || !res.hasData) return;
      final sms = res.data?.sms;
      if (sms == null) return;
      final match = codePattern.firstMatch(sms);
      final code = match?.group(1);
      if (code != null) {
        onCodeDetected(code);
      }
    }).catchError((_) {});
  }

  Future<void> stopListening() async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _smartAuth.removeUserConsentApiListener().catchError(
          (_) => const SmartAuthResult<void>.canceled(),
        );
    await _smartAuth.removeSmsRetrieverApiListener().catchError(
          (_) => const SmartAuthResult<void>.canceled(),
        );
  }

  Future<void> dispose() async {
    _isDisposed = true;
    await stopListening();
  }
}
