import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/network/maintenance_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App-wide blocking overlay shown when the backend returns 503 Service Unavailable.
class MaintenanceOverlay extends ConsumerWidget {
  const MaintenanceOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);

    return ValueListenableBuilder<bool>(
      valueListenable: MaintenanceService.instance.isUnderMaintenance,
      builder: (context, underMaintenance, _) {
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: underMaintenance
              ? _MaintenanceView(
                  key: const ValueKey('maintenance_view'),
                  isDark: isDark,
                )
              : const SizedBox.shrink(),
        );
      },
    );
  }
}

class _MaintenanceView extends StatelessWidget {
  final bool isDark;

  const _MaintenanceView({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: (isDark ? Colors.black : const Color(0xFF1A0710))
          .withValues(alpha: isDark ? 0.85 : 0.58),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                decoration: BoxDecoration(
                  color: AppColors.card(isDark),
                  borderRadius: AppRadius.xxl,
                  border: Border.all(
                    color: AppColors.gold.withValues(alpha: isDark ? 0.35 : 0.45),
                  ),
                  boxShadow: [
                    AppColors.softShadow(opacity: isDark ? 0.5 : 0.16, blur: 32),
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
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.18),
                            AppColors.gold.withValues(alpha: 0.16),
                          ],
                        ),
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        size: 36,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.14),
                        borderRadius: AppRadius.circular,
                        border: Border.all(
                          color: AppColors.warning.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Text(
                        'UNDER MAINTENANCE',
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: 11,
                          letterSpacing: 1.1,
                          color: AppColors.warning,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'We’ll Be Back Soon!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.frauncesSemiBold,
                        fontSize: 22,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Milanzo servers are currently undergoing scheduled maintenance. Please check back in a few minutes.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistReg,
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.textSecondary(isDark),
                      ),
                    ),
                    const SizedBox(height: 24),
                    ValueListenableBuilder<bool>(
                      valueListenable: MaintenanceService.instance.isChecking,
                      builder: (context, checking, _) {
                        return SizedBox(
                          width: double.infinity,
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: AppColors.primaryGradient,
                              borderRadius: AppRadius.circular,
                              border: Border.all(
                                color: AppColors.gold.withValues(alpha: 0.6),
                              ),
                              boxShadow: [
                                AppColors.primaryGlow(opacity: 0.28, blur: 12),
                              ],
                            ),
                            child: ElevatedButton(
                              onPressed: checking
                                  ? null
                                  : () => MaintenanceService.instance.retryNow(),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.transparent,
                                shadowColor: AppColors.transparent,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.circular,
                                ),
                                elevation: 0,
                              ),
                              child: checking
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColors.onPrimary,
                                      ),
                                    )
                                  : const Text(
                                      'Try Again',
                                      style: TextStyle(
                                        fontFamily: AppFonts.urbanistBold,
                                        fontSize: 15,
                                        color: AppColors.onPrimary,
                                      ),
                                    ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
