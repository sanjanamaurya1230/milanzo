import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/storage/local_storage.dart';
import 'package:date_your_love/core/storage/seen_msg_Storage.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/core/utils/session_reset.dart';
import 'package:date_your_love/featured/chat/provider/chat_socket_provider.dart';
import 'package:date_your_love/featured/online_users/provider/online_users_provider.dart';
import 'package:date_your_love/featured/profile/model/policy_model.dart';
import 'package:date_your_love/featured/profile/provider/active_sub_provider.dart';
import 'package:date_your_love/featured/profile/provider/edit_profile_provider.dart';
import 'package:date_your_love/featured/profile/provider/policy_provider.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/featured/profile/screen/policy_detail_screen.dart';
import 'package:date_your_love/local_database/boxes/cache_box.dart';
import 'package:date_your_love/local_database/boxes/user_box.dart';
import 'package:date_your_love/services/notification_service.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final profileAsync = ref.watch(profileProvider);
    final policiesAsync = ref.watch(policiesProvider);
    final editState = ref.watch(editProfileProvider);
    final phoneNumber = profileAsync.value?.mobile;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: AppText(
          title: 'Settings',
          fontFamily: AppFonts.urbanistSemiBold,
          fontSize: AppFontSize.xl,
          color: AppColors.textPrimary(isDark),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          _SectionHeader(isDark: isDark, text: 'Account Settings'),
          AppSpacing.h12,
          _SettingsCard(
            isDark: isDark,
            children: [
              _NavRow(
                isDark: isDark,
                label: 'Phone Number',
                value: (phoneNumber != null && phoneNumber.isNotEmpty)
                    ? '+$phoneNumber'
                    : (profileAsync.isLoading ? 'Loading…' : 'Not available'),
                showChevron: false,
                onTap: () {},
              ),
            ],
          ),
          AppSpacing.h8,
          _HelperText(
            isDark: isDark,
            text: 'Verify a Phone Number to help secure your account.',
          ),

          AppSpacing.h32,
          _SectionHeader(isDark: isDark, text: 'Discovery Settings'),
          AppSpacing.h12,
          _SettingsCard(
            isDark: isDark,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: AppText(
                        title: 'Maximum Distance',
                        fontFamily: AppFonts.urbanistBold,
                        fontSize: AppFontSize.md,
                        color: AppColors.textPrimary(isDark),
                      ),
                    ),
                    AppText(
                      title: '${(editState.distancePreferred ?? 50)} km',
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.md,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ],
                ),
              ),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 3,
                  activeTrackColor: AppColors.primary,
                  inactiveTrackColor: AppColors.border(isDark),
                  thumbColor: AppColors.primary,
                  overlayColor: AppColors.primary.withValues(alpha: 0.15),
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 9,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Slider(
                    value: (editState.distancePreferred ?? 50).toDouble().clamp(
                      1,
                      100,
                    ),
                    min: 1,
                    max: 100,
                    // Live UI feedback while dragging — no API call yet.
                    onChanged: (v) => ref
                        .read(editProfileProvider.notifier)
                        .setDistancePreferred(v.round()),
                    // Only hit the API once the user lets go of the thumb.
                    onChangeEnd: (v) => _persistDiscoveryChange(context, ref),
                  ),
                ),
              ),
              AppSpacing.h8,
            ],
          ),

          AppSpacing.h16,
          _SettingsCard(
            isDark: isDark,
            children: [
              _NavRow(
                isDark: isDark,
                label: 'Interested In',
                value: editState.interestedIn.isEmpty
                    ? 'Select'
                    : _interestedInLabel(editState.interestedIn),
                stacked: true,
                onTap: () => _pickInterestedIn(context, ref),
              ),
            ],
          ),

          AppSpacing.h32,
          _SectionHeader(isDark: isDark, text: 'Appearance'),
          AppSpacing.h12,
          const _ThemeSelector(),

          // AppSpacing.h32,
          // _SectionHeader(isDark: isDark, text: 'Payment Account'),
          // AppSpacing.h12,
          // _SettingsCard(
          //   isDark: isDark,
          //   children: [
          //     _NavRow(isDark: isDark, label: 'Manage Payment Account', onTap: () {}),
          //     _divider(isDark),
          //     _NavRow(isDark: isDark, label: 'Manage Google Play Account', onTap: () {}),
          //     _divider(isDark),
          //     _NavRow(isDark: isDark, label: 'Restore Purchase', onTap: () {}),
          //   ],
          // ),
          AppSpacing.h32,
          _SectionHeader(isDark: isDark, text: 'Contact Us'),
          AppSpacing.h12,
          _SettingsCard(
            isDark: isDark,
            children: [
              _NavRow(
                isDark: isDark,
                label: 'Help & Support',
                onTap: () => context.push(AppRoutes.helpSupport),
              ),
              _divider(isDark),
              _NavRow(
                isDark: isDark,
                label: 'Report a problem',
                onTap: () => context.push(AppRoutes.reportProblem),
              ),
            ],
          ),

          AppSpacing.h32,
          _SectionHeader(isDark: isDark, text: 'Legal'),
          AppSpacing.h12,
          policiesAsync.when(
            loading: () => Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            error: (error, _) => _HelperText(
              isDark: isDark,
              text: 'Couldn\'t load legal content.',
            ),
            data: (policies) {
              final items = policies.items;
              if (items.isEmpty) {
                return _HelperText(
                  isDark: isDark,
                  text: 'No legal content available.',
                );
              }
              return _SettingsCard(
                isDark: isDark,
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    _NavRow(
                      isDark: isDark,
                      label: items[i].name,
                      showChevron: false,
                      onTap: () => _openPolicy(context, items[i]),
                    ),
                    if (i != items.length - 1) _divider(isDark),
                  ],
                ],
              );
            },
          ),

          AppSpacing.h32,
          _LogoutButton(isDark: isDark),
          AppSpacing.h16,
          Center(
            child: AppText(
              title: 'Milanzo · v1.0.0',
              fontFamily: AppFonts.urbanistReg,
              fontSize: AppFontSize.xs,
              color: AppColors.textHint(isDark),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(bool isDark) => Divider(
    height: 1,
    color: AppColors.divider(isDark),
    indent: 18,
    endIndent: 18,
  );

  void _openPolicy(BuildContext context, PolicyItem item) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            PolicyDetailScreen(title: item.name, content: item.content),
      ),
    );
  }

  String _interestedInLabel(List<String> interestedIn) {
    final set = interestedIn.map((e) => e.toLowerCase()).toSet();
    if (set.contains('male') && set.contains('female')) return 'Everyone';
    if (set.contains('male')) return 'Men';
    if (set.contains('female')) return 'Women';
    return interestedIn.join(', ');
  }

  bool _sameSet(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    final setA = a.map((e) => e.toLowerCase()).toSet();
    final setB = b.map((e) => e.toLowerCase()).toSet();
    return setA.length == setB.length && setA.containsAll(setB);
  }

  void _pickInterestedIn(BuildContext context, WidgetRef ref) {
    final isDark = ref.read(isDarkModeProvider);
    final current = ref.read(editProfileProvider).interestedIn;

    const optionMap = {
      'Men': ['male'],
      'Women': ['female'],
      'Everyone': ['male', 'female'],
    };

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: optionMap.entries.map((entry) {
                final isSelected = _sameSet(current, entry.value);
                return ListTile(
                  title: AppText(
                    title: entry.key,
                    fontFamily: AppFonts.urbanistMed,
                    color: AppColors.textPrimary(isDark),
                  ),
                  trailing: isSelected
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () async {
                    Navigator.pop(sheetContext);
                    ref
                        .read(editProfileProvider.notifier)
                        .setInterestedIn(entry.value);
                    await _persistDiscoveryChange(context, ref);
                  },
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  Future<void> _persistDiscoveryChange(
    BuildContext context,
    WidgetRef ref,
  ) async {
    try {
      await ref.read(editProfileProvider.notifier).save();
      if (context.mounted) AppToast.success(context, 'Preferences updated');
    } catch (_) {
      if (context.mounted) {
        AppToast.error(
          context,
          'Couldn\'t update preferences. Please try again.',
        );
      }
    }
  }
}

class _SectionHeader extends StatelessWidget {
  final bool isDark;
  final String text;
  const _SectionHeader({required this.isDark, required this.text});

  @override
  Widget build(BuildContext context) {
    return AppText(
      title: text,
      fontFamily: AppFonts.urbanistBold,
      fontSize: AppFontSize.lg,
      color: AppColors.textPrimary(isDark),
    );
  }
}

class _HelperText extends StatelessWidget {
  final bool isDark;
  final String text;
  const _HelperText({required this.isDark, required this.text});

  @override
  Widget build(BuildContext context) {
    return AppText(
      title: text,
      fontFamily: AppFonts.urbanistReg,
      fontSize: AppFontSize.xs,
      color: AppColors.textSecondary(isDark),
    );
  }
}

class _SettingsCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;
  const _SettingsCard({required this.isDark, required this.children});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: AppRadius.card,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(color: AppColors.card(isDark)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  final bool isDark;
  final String label;
  final String? value;
  final bool stacked;
  final bool showChevron;
  final VoidCallback onTap;
  const _NavRow({
    required this.isDark,
    required this.label,
    required this.onTap,
    this.value,
    this.stacked = false,
    this.showChevron = true,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: stacked
            ? Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          title: label,
                          fontFamily: AppFonts.urbanistMed,
                          fontSize: AppFontSize.sm,
                          color: AppColors.textSecondary(isDark),
                        ),
                        const SizedBox(height: 4),
                        if (value != null)
                          AppText(
                            title: value!,
                            fontFamily: AppFonts.urbanistBold,
                            fontSize: AppFontSize.lg,
                            color: AppColors.textPrimary(isDark),
                          ),
                      ],
                    ),
                  ),
                  if (showChevron)
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textHint(isDark),
                    ),
                ],
              )
            : Row(
                children: [
                  Expanded(
                    child: AppText(
                      title: label,
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.md,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                  if (value != null) ...[
                    AppText(
                      title: value!,
                      fontFamily: AppFonts.urbanistMed,
                      fontSize: AppFontSize.md,
                      color: AppColors.textSecondary(isDark),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (showChevron)
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textHint(isDark),
                    ),
                ],
              ),
      ),
    );
  }
}

class _ThemeSelector extends ConsumerWidget {
  const _ThemeSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final mode = ref.watch(themeProvider);

    final options = [
      (ThemeMode.light, Icons.wb_sunny_rounded, 'Light'),
      (ThemeMode.dark, Icons.dark_mode_rounded, 'Dark'),
      (ThemeMode.system, Icons.smartphone_rounded, 'Default'),
    ];

    return Row(
      children: options.map((o) {
        final (value, icon, label) = o;
        final isSelected = mode == value;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: value == ThemeMode.dark
                  ? 10
                  : (value == ThemeMode.light ? 10 : 0),
            ),
            child: GestureDetector(
              onTap: () => ref.read(themeProvider.notifier).changeTheme(value),
              child: AnimatedContainer(
                duration: AppDurations.fast,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  color: isSelected
                      ? null
                      : AppColors.card(isDark).withValues(alpha: 0.92),
                  gradient: isSelected ? AppColors.primaryGradient : null,
                  borderRadius: AppRadius.card,
                  border: Border.all(
                    color: isSelected
                        ? AppColors.gold.withValues(alpha: 0.7)
                        : AppColors.gold.withValues(
                            alpha: isDark ? 0.22 : 0.32,
                          ),
                  ),
                  boxShadow: isSelected
                      ? [AppColors.primaryGlow(opacity: 0.28, blur: 14)]
                      : null,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary(isDark),
                    ),
                    AppSpacing.h6,
                    AppText(
                      title: label,
                      fontFamily: isSelected
                          ? AppFonts.urbanistBold
                          : AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.sm,
                      color: isSelected
                          ? Colors.white
                          : AppColors.textSecondary(isDark),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _LogoutButton extends ConsumerWidget {
  const _LogoutButton({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () => _confirmLogout(context, ref),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          borderRadius: AppRadius.lg,
          border: Border.all(color: AppColors.error, width: 1.4),
        ),
        child: const Center(
          child: AppText(
            title: 'Log Out',
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.md,
            color: AppColors.error,
          ),
        ),
      ),
    );
  }

  void _confirmLogout(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const AppText(title: 'Log out?'),
          content: const AppText(
            title: 'You can always log back in with your phone number.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const AppText(title: 'Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);
                ref.read(socketServiceProvider).disconnect();
                ref.read(onlineUsersSocketServiceProvider).disconnect();
                await ref.read(fcmTokenProvider.notifier).clear();
                await ref
                    .read(activeSubscriptionProvider.notifier)
                    .clear();
                sl<ApiClient>().clearAuthToken();
                await SeenMatchesStorage.clearUserSession();
                await LocalStorage.clear();
                await UserBox.logout();
                await CacheBox.clearCache();
                invalidateUserScopedProviders(ref);

                if (context.mounted) {
                  context.go(AppRoutes.login);
                }
              },
              child: const AppText(title: 'Log Out', color: AppColors.error),
            ),
          ],
        );
      },
    );
  }
}
