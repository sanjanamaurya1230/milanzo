import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/featured/swipe/provider/swipe_provider.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';

class _Tier {
  final String title;
  final String badge;
  final String price;
  final String total;
  const _Tier({required this.title, required this.badge, required this.price, required this.total});
}

const _tiers = [
  _Tier(title: '3 First Impressions', badge: '', price: '₹499.60/ea', total: '₹1,499'),
  _Tier(title: '12 First Impressions', badge: 'Save 33%', price: '₹333.20/ea', total: '₹3,999'),
  _Tier(title: '50 First Impressions', badge: 'Best Value', price: '₹198.00/ea', total: '₹9,900'),
];

class FirstImpressionOfferScreen extends StatefulWidget {
  final SwipeProfile profile;
  final String message;
  const FirstImpressionOfferScreen({super.key, required this.profile, required this.message});

  @override
  State<FirstImpressionOfferScreen> createState() => _FirstImpressionOfferScreenState();
}

class _FirstImpressionOfferScreenState extends State<FirstImpressionOfferScreen> {
  final ValueNotifier<int> _selected = ValueNotifier(1);

  @override
  void dispose() {
    _selected.dispose();
    super.dispose();
  }

  void _continue() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('First Impression sent!'), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: context.screenWidth*0.032),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
             AppBackButton(),
              AppSpacing.h18,
              Container(
                height: context.screenHeight* 0.09,
                width: context.screenWidth* 0.2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.primaryGradient,
                  boxShadow: [AppColors.softShadow(opacity: 0.35, blur: 20)],
                ),
                child: const Icon(Icons.send_rounded, color: Colors.white, size: 28),
              ),
              AppSpacing.h18,
              AppText(
                title: 'Send First Impression',
                fontFamily: AppFonts.frauncesSemiBold, fontSize: AppFontSize.xxl, color: AppColors.textPrimary(isDark)),
              AppSpacing.h8,
               AppText(
                 title: "You're up to 5x more likely to get a match with a First Impression",
                 textAlign: TextAlign.center,
                fontFamily: AppFonts.urbanistMed, fontSize: AppFontSize.md, color: AppColors.textSecondary(isDark), height: 1.4,
               ),
              AppSpacing.h24,
              ValueListenableBuilder<int>(
                valueListenable: _selected,
                builder: (context, selected, _) => Column(
                  children: List.generate(
                    _tiers.length,
                        (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TierCard(tier: _tiers[i], selected: selected == i, onTap: () => _selected.value = i),
                    ),
                  ),
                ),
              ),
              const Spacer(),

              GestureDetector(
                onTap: _continue,
                child: Container(
                  width: double.infinity,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)),
                  child: ValueListenableBuilder<int>(
                    valueListenable: _selected,
                    builder: (context, selected, _) => Text(
                      'Continue for ${_tiers[selected].total}',
                      style: const TextStyle(fontFamily: AppFonts.urbanistBold, fontSize: 16, color: Colors.black87),
                    ),
                  ),
                ),
              ),
              AppSpacing.h24,
            ],
          ),
        ),
      ),
    );
  }
}

class _TierCard extends StatelessWidget {
  final _Tier tier;
  final bool selected;
  final VoidCallback onTap;
  const _TierCard({required this.tier, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? Colors.white : const Color(0xFF1B212C),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? Colors.white : Colors.white12, width: 1.4),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      AppText(
                       title:  tier.title,
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: AppFontSize.md,
                          color: selected ? Colors.black87 : Colors.white,
                        ),
                      if (tier.badge.isNotEmpty) ...[
                        AppSpacing.w8,
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: selected ? Colors.black87 : Colors.white12,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: AppText(
                            title: tier.badge,
                              fontFamily: AppFonts.urbanistSemiBold,
                              fontSize: AppFontSize.xs,
                              color: selected ? Colors.white : Colors.white70,
                          ),
                        ),
                      ],
                    ],
                  ),
                  AppSpacing.h4,
                  AppText(
                    title: 'Total ${tier.total}',
                      fontFamily: AppFonts.urbanistReg,
                      fontSize: AppFontSize.xs,
                      color: selected ? Colors.black45 : Colors.white38,
                  ),
                ],
              ),
            ),
            AppText(
             title:  tier.price,
                fontFamily: AppFonts.urbanistBold,
                fontSize: AppFontSize.sm,
                color: selected ? Colors.black87 : Colors.white70,
            ),
          ],
        ),
      ),
    );
  }
}