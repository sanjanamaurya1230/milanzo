import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/services/in_app_update_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Blocking force-update overlay shown when a Play Store update is mandatory
/// and the native immediate update dialog was dismissed or could not complete.
class ForceUpdateOverlay extends ConsumerWidget {
  const ForceUpdateOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final updateState = ref.watch(inAppUpdateProvider);
    if (!updateState.isUpdateRequired) {
      return const SizedBox.shrink();
    }

    final isDark = ref.watch(isDarkModeProvider);
    final busy = updateState.isChecking || updateState.isUpdating;

    return PopScope(
      canPop: false,
      child: Material(
        color: AppColors.bg(isDark),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
                  decoration: BoxDecoration(
                    color: AppColors.card(isDark),
                    borderRadius: AppRadius.xxl,
                    border: Border.all(
                      color: AppColors.border(isDark).withValues(alpha: 0.45),
                    ),
                    boxShadow: [
                      AppColors.softShadow(
                        opacity: isDark ? 0.5 : 0.14,
                        blur: 32,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.primaryGradient,
                          boxShadow: [AppColors.primaryGlow(opacity: 0.3)],
                        ),
                        child: const Icon(
                          Icons.system_update_rounded,
                          size: 38,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: AppRadius.circular,
                        ),
                        child: const Text(
                          'UPDATE REQUIRED',
                          style: TextStyle(
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: 11,
                            letterSpacing: 1.1,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'New Version Available',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppFonts.frauncesSemiBold,
                          fontSize: 22,
                          color: AppColors.textPrimary(isDark),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'A newer version of Milanzo is live on Google Play. '
                        'Please update now to continue using the app.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistReg,
                          fontSize: 14,
                          height: 1.45,
                          color: AppColors.textSecondary(isDark),
                        ),
                      ),
                      if (updateState.errorMessage != null) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error.withValues(alpha: 0.1),
                            borderRadius: AppRadius.md,
                          ),
                          child: Text(
                            updateState.errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontFamily: AppFonts.urbanistMed,
                              fontSize: 12.5,
                              color: AppColors.error,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: AppColors.primaryGradient,
                            borderRadius: AppRadius.lg,
                            boxShadow: [AppColors.primaryGlow(opacity: 0.28)],
                          ),
                          child: ElevatedButton(
                            onPressed: busy
                                ? null
                                : () => ref
                                    .read(inAppUpdateProvider.notifier)
                                    .retryUpdate(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              disabledBackgroundColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: AppRadius.lg,
                              ),
                            ),
                            child: busy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.download_rounded,
                                        size: 20,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 8),
                                      Text(
                                        'Update Now',
                                        style: TextStyle(
                                          fontFamily: AppFonts.urbanistBold,
                                          fontSize: 15.5,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
