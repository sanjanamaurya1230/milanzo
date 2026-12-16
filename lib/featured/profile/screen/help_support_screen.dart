import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class _FaqItem {
  final String question;
  final String answer;
  const _FaqItem(this.question, this.answer);
}

const _faqs = <_FaqItem>[
  _FaqItem(
    'How do I edit my profile?',
    'Go to your Profile tab, tap "Edit profile", and update your photos, prompts, or preferences. Changes save automatically when you tap Save.',
  ),
  _FaqItem(
    'Why can\'t I see new profiles?',
    'You may have run out of profiles in your area for now. Try widening your Maximum Distance or Age Range in Settings, or check back later as new people join.',
  ),
  _FaqItem(
    'How do I block or report someone?',
    'Open their profile, tap the "•••" icon, and choose Block or Report. Blocked users can\'t see your profile or message you.',
  ),
  _FaqItem(
    'How does matching work?',
    'When you and someone else both like each other, it\'s a match! You\'ll get a notification and can start chatting right away.',
  ),
  _FaqItem(
    'Is my payment information secure?',
    'Yes. All payments are processed securely and we never store your full card details on our servers.',
  ),
  _FaqItem(
    'How do I delete my account?',
    'Reach out to us using the contact options below and our support team will help you with account deletion.',
  ),
];

class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  int? _expandedIndex;

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        backgroundColor: AppColors.bg(isDark),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: AppText(
          title: 'Help & Support',
          fontFamily: AppFonts.urbanistSemiBold,
          fontSize: AppFontSize.xl,
          color: AppColors.textPrimary(isDark),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          _IntroCard(isDark: isDark),
          AppSpacing.h28,
          AppText(
            title: 'Frequently Asked Questions',
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.lg,
            color: AppColors.textPrimary(isDark),
          ),
          AppSpacing.h12,
          ...List.generate(_faqs.length, (i) {
            final faq = _faqs[i];
            final isOpen = _expandedIndex == i;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _FaqTile(
                isDark: isDark,
                isOpen: isOpen,
                question: faq.question,
                answer: faq.answer,
                onTap: () => setState(() => _expandedIndex = isOpen ? null : i),
              ),
            );
          }),
          AppSpacing.h28,
          AppText(
            title: 'Still need help?',
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.lg,
            color: AppColors.textPrimary(isDark),
          ),
          AppSpacing.h12,
          _ContactTile(
            isDark: isDark,
            icon: Icons.mail_outline_rounded,
            title: 'Email us',
            subtitle: 'support@dateyourlove.com',
          ),
          AppSpacing.h10,
          _ContactTile(
            isDark: isDark,
            icon: Icons.chat_bubble_outline_rounded,
            title: 'Live chat',
            subtitle: 'Available Mon–Sat, 10am–7pm',
          ),
        ],
      ),
    );
  }
}

class _IntroCard extends StatelessWidget {
  final bool isDark;
  const _IntroCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: AppRadius.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.favorite_rounded, color: Colors.white, size: 26),
          AppSpacing.h12,
          const AppText(
            title: 'How can we help?',
            fontFamily: AppFonts.urbanistBold,
            fontSize: AppFontSize.lg,
            color: Colors.white,
          ),
          AppSpacing.h6,
          const AppText(
            title: 'Browse common questions below, or reach out directly and our team will get back to you.',
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.sm,
            color: Colors.white,
            height: 1.4,
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends StatelessWidget {
  final bool isDark;
  final bool isOpen;
  final String question;
  final String answer;
  final VoidCallback onTap;
  const _FaqTile({
    required this.isDark,
    required this.isOpen,
    required this.question,
    required this.answer,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.card,
        border: isOpen
            ? Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 1.2)
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: AppRadius.card,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
              child: Row(
                children: [
                  Expanded(
                    child: AppText(
                      title: question,
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.md,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                  AppSpacing.w8,
                  AnimatedRotation(
                    duration: const Duration(milliseconds: 200),
                    turns: isOpen ? 0.5 : 0,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: isOpen ? AppColors.primary : AppColors.textSecondary(isDark),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 200),
            crossFadeState: isOpen ? CrossFadeState.showFirst : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: AppText(
                title: answer,
                fontFamily: AppFonts.urbanistReg,
                fontSize: AppFontSize.sm,
                color: AppColors.textSecondary(isDark),
                height: 1.45,
              ),
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String title;
  final String subtitle;
  const _ContactTile({
    required this.isDark,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card(isDark),
        borderRadius: AppRadius.card,
      ),
      child: Row(
        children: [
          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          AppSpacing.w12,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  title: title,
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.md,
                  color: AppColors.textPrimary(isDark),
                ),
                AppSpacing.h2,
                AppText(
                  title: subtitle,
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}