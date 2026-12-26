import 'dart:async';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/errors/app_exception.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';

typedef ForceLogoutCallback = Future<void> Function(
  String message,
  String? reason,
);

/// Centralized handler for admin-blocked accounts across API, Socket, and Auth flows.
class AccountBlockService {
  AccountBlockService._();
  static final AccountBlockService instance = AccountBlockService._();

  static const String defaultBlockedMessage =
      'Your account has been blocked by admin.';

  ForceLogoutCallback? _forceLogoutHandler;
  bool _isHandlingForceLogout = false;
  bool _isDialogOpen = false;

  void registerForceLogoutHandler(ForceLogoutCallback handler) {
    _forceLogoutHandler = handler;
  }

  void unregisterForceLogoutHandler() {
    _forceLogoutHandler = null;
  }

  static bool isBlockedPayload(dynamic data) {
    return data is Map && data['isBlocked'] == true;
  }

  static bool isBlockedApiError(int? statusCode, dynamic data) {
    return statusCode == 403 && isBlockedPayload(data);
  }

  static bool isBlockedAppException(Object error) {
    return error is AppException &&
        isBlockedApiError(error.statusCode, error.data);
  }

  static ({String message, String? reason}) extractDetails(
    dynamic data, {
    String fallbackMessage = defaultBlockedMessage,
  }) {
    if (data is Map) {
      final rawMessage =
          data['message']?.toString() ?? data['error']?.toString();
      final message = (rawMessage != null && rawMessage.trim().isNotEmpty)
          ? rawMessage.trim()
          : fallbackMessage;

      final rawReason = data['reason']?.toString();
      final reason = (rawReason != null && rawReason.trim().isNotEmpty)
          ? rawReason.trim()
          : null;

      return (message: message, reason: reason);
    }
    return (message: fallbackMessage, reason: null);
  }

  Future<void> triggerForceLogout({
    String? message,
    String? reason,
    dynamic payload,
  }) async {
    if (_isHandlingForceLogout) return;
    _isHandlingForceLogout = true;

    final extracted = payload != null
        ? extractDetails(payload)
        : (
            message: (message != null && message.trim().isNotEmpty)
                ? message.trim()
                : defaultBlockedMessage,
            reason: (reason != null && reason.trim().isNotEmpty)
                ? reason.trim()
                : null,
          );

    try {
      final handler = _forceLogoutHandler;
      if (handler != null) {
        await handler(extracted.message, extracted.reason);
      }
    } finally {
      // Brief cooldown so simultaneous in-flight 403s / socket events don't re-trigger.
      Future<void>.delayed(const Duration(seconds: 2), () {
        _isHandlingForceLogout = false;
      });
    }
  }

  static Future<void> showBlockedDialog(
    BuildContext context, {
    required String message,
    String? reason,
    VoidCallback? onDismiss,
  }) async {
    if (instance._isDialogOpen || !context.mounted) return;
    instance._isDialogOpen = true;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierColor: Colors.black.withValues(alpha: 0.65),
        builder: (dialogContext) => PopScope(
          canPop: false,
          child: Dialog(
            backgroundColor: Colors.transparent,
            insetPadding: const EdgeInsets.symmetric(horizontal: 26),
            child: Container(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
              decoration: BoxDecoration(
                color: AppColors.surface(isDark),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.error.withValues(alpha: 0.25),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.16),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.error.withValues(alpha: 0.18),
                          AppColors.primary.withValues(alpha: 0.12),
                        ],
                      ),
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: const Icon(
                      Icons.gpp_bad_rounded,
                      color: AppColors.error,
                      size: 34,
                    ),
                  ),
                  AppSpacing.h16,
                  AppText(
                    title: 'Account Blocked',
                    fontFamily: AppFonts.frauncesSemiBold,
                    fontSize: AppFontSize.xl,
                    color: AppColors.textPrimary(isDark),
                    textAlign: TextAlign.center,
                  ),
                  AppSpacing.h8,
                  AppText(
                    title: message,
                    fontFamily: AppFonts.urbanistMed,
                    fontSize: AppFontSize.md,
                    color: AppColors.textSecondary(isDark),
                    textAlign: TextAlign.center,
                    height: 1.45,
                  ),
                  if (reason != null && reason.isNotEmpty) ...[
                    AppSpacing.h16,
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        borderRadius: AppRadius.md,
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.info_outline_rounded,
                              color: AppColors.error,
                              size: 18,
                            ),
                          ),
                          AppSpacing.w8,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const AppText(
                                  title: 'Reason',
                                  fontFamily: AppFonts.urbanistBold,
                                  fontSize: AppFontSize.xs,
                                  color: AppColors.error,
                                ),
                                AppSpacing.h2,
                                AppText(
                                  title: reason,
                                  fontFamily: AppFonts.urbanistSemiBold,
                                  fontSize: AppFontSize.sm,
                                  color: AppColors.textPrimary(isDark),
                                  height: 1.35,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  AppSpacing.h20,
                  AppButton(
                    label: 'OK, Got It',
                    onPressed: () {
                      Navigator.of(dialogContext).pop();
                      onDismiss?.call();
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    } finally {
      instance._isDialogOpen = false;
    }
  }
}
