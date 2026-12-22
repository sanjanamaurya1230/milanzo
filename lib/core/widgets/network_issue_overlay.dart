import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/network/network_checker_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App-wide overlay that reacts immediately to offline, unreachable, or slow internet.
class NetworkIssueOverlay extends ConsumerWidget {
  const NetworkIssueOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final netState = ref.watch(networkStatusProvider);
    final isDark = ref.watch(isDarkModeProvider);

    return Stack(
      children: [
        // 1. Slow internet floating top banner (non-blocking)
        AnimatedPositioned(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          top: (netState.isSlow &&
                  !netState.isDisconnected &&
                  !netState.slowBannerDismissed)
              ? 0
              : -120,
          left: 16,
          right: 16,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _SlowConnectionBanner(
                isDark: isDark,
                latencyMs: netState.latencyMs,
                isChecking: netState.isChecking,
                onRetry: () =>
                    ref.read(networkStatusProvider.notifier).checkNow(),
                onDismiss: () => ref
                    .read(networkStatusProvider.notifier)
                    .dismissSlowBanner(),
              ),
            ),
          ),
        ),

        // 2. Offline / No Internet blocking modal overlay
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: netState.isDisconnected
              ? _DisconnectedView(
                  key: ValueKey(netState.status),
                  isDark: isDark,
                  status: netState.status,
                  isChecking: netState.isChecking,
                  onRetry: () =>
                      ref.read(networkStatusProvider.notifier).checkNow(),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }
}

class _SlowConnectionBanner extends StatelessWidget {
  final bool isDark;
  final int? latencyMs;
  final bool isChecking;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  const _SlowConnectionBanner({
    required this.isDark,
    required this.latencyMs,
    required this.isChecking,
    required this.onRetry,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final latencyText = latencyMs != null
        ? ' (${(latencyMs! / 1000).toStringAsFixed(1)}s)'
        : '';

    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: AppRadius.lg,
          border: Border.all(
            color: AppColors.warning.withValues(alpha: 0.45),
            width: 1.2,
          ),
          boxShadow: [AppColors.softShadow(opacity: isDark ? 0.45 : 0.12)],
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.14),
                borderRadius: AppRadius.md,
              ),
              child: const Icon(
                Icons.network_check_rounded,
                color: AppColors.warning,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Slow Internet Connection$latencyText',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: 13.5,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Pages or media may take longer to load.',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistReg,
                      fontSize: 12,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              onTap: isChecking ? null : onRetry,
              borderRadius: AppRadius.sm,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: isChecking
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primary,
                        ),
                      )
                    : const Text(
                        'Retry',
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: 12.5,
                          color: AppColors.primary,
                        ),
                      ),
              ),
            ),
            InkWell(
              onTap: onDismiss,
              borderRadius: AppRadius.circular,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: AppColors.textHint(isDark),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DisconnectedView extends StatelessWidget {
  final bool isDark;
  final NetworkStatus status;
  final bool isChecking;
  final VoidCallback onRetry;

  const _DisconnectedView({
    super.key,
    required this.isDark,
    required this.status,
    required this.isChecking,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isOffline = status == NetworkStatus.offline;
    final title = isOffline
        ? 'No Internet Connection'
        : 'Internet Not Reachable';
    final subtitle = isOffline
        ? 'Your Wi-Fi or mobile data is turned off. Turn it back on to continue using Milanzo.'
        : 'You are connected to a network, but there is no active internet access right now.';
    final badgeText = isOffline ? 'OFFLINE' : 'NO INTERNET';
    final icon = isOffline ? Icons.wifi_off_rounded : Icons.cloud_off_rounded;

    return Material(
      color: (isDark ? Colors.black : const Color(0xFF1A0710))
          .withValues(alpha: isDark ? 0.82 : 0.55),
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
                    color: AppColors.border(isDark).withValues(alpha: 0.45),
                  ),
                  boxShadow: [
                    AppColors.softShadow(opacity: isDark ? 0.5 : 0.16, blur: 32),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Glowing icon badge
                    Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.primary.withValues(alpha: 0.16),
                            AppColors.error.withValues(alpha: 0.10),
                          ],
                        ),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.28),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        icon,
                        size: 36,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Status pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.12),
                        borderRadius: AppRadius.circular,
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: 11,
                          letterSpacing: 1.1,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Title
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.frauncesSemiBold,
                        fontSize: 22,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Subtitle
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppFonts.urbanistReg,
                        fontSize: 14,
                        height: 1.45,
                        color: AppColors.textSecondary(isDark),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Primary gradient retry button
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
                          onPressed: isChecking ? null : onRetry,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: AppRadius.lg,
                            ),
                          ),
                          child: isChecking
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
                                      Icons.refresh_rounded,
                                      size: 20,
                                      color: Colors.white,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Try Again',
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
    );
  }
}
