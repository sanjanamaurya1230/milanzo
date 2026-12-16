import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const _problemCategories = <String>[
  'App crashing or freezing',
  'Payment or subscription issue',
  'Profile or photo not updating',
  'Chat or messaging problem',
  'Notifications not working',
  'Something else',
];

class ReportProblemScreen extends ConsumerStatefulWidget {
  const ReportProblemScreen({super.key});

  @override
  ConsumerState<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends ConsumerState<ReportProblemScreen> {
  String? _selectedCategory;
  final _descriptionController = TextEditingController();
  bool _submitting = false;
  bool _submitted = false;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedCategory == null || _descriptionController.text.trim().isEmpty) {
      AppToast.error(context, 'Please pick a category and describe the issue.');
      return;
    }

    setState(() => _submitting = true);
    // Static UI for now — no backend call yet. Swap this delay for a real
    // repository/provider call once the report-a-problem API is ready.
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;

    setState(() {
      _submitting = false;
      _submitted = true;
    });
  }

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
          title: 'Report a Problem',
          fontFamily: AppFonts.urbanistSemiBold,
          fontSize: AppFontSize.xl,
          color: AppColors.textPrimary(isDark),
        ),
      ),
      body: SafeArea(
        child: _submitted
            ? _SubmittedView(isDark: isDark, onDone: () => Navigator.of(context).maybePop())
            : _FormView(
          isDark: isDark,
          selectedCategory: _selectedCategory,
          descriptionController: _descriptionController,
          submitting: _submitting,
          onCategorySelected: (c) => setState(() => _selectedCategory = c),
          onSubmit: _submit,
        ),
      ),
    );
  }
}

class _FormView extends StatelessWidget {
  final bool isDark;
  final String? selectedCategory;
  final TextEditingController descriptionController;
  final bool submitting;
  final ValueChanged<String> onCategorySelected;
  final VoidCallback onSubmit;

  const _FormView({
    required this.isDark,
    required this.selectedCategory,
    required this.descriptionController,
    required this.submitting,
    required this.onCategorySelected,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        AppText(
          title: "What's going wrong?",
          fontFamily: AppFonts.urbanistBold,
          fontSize: AppFontSize.lg,
          color: AppColors.textPrimary(isDark),
        ),
        AppSpacing.h4,
        AppText(
          title: 'Pick the option that best matches your issue.',
          fontFamily: AppFonts.urbanistReg,
          fontSize: AppFontSize.sm,
          color: AppColors.textSecondary(isDark),
        ),
        AppSpacing.h16,
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _problemCategories.map((category) {
            final isSelected = category == selectedCategory;
            return GestureDetector(
              onTap: () => onCategorySelected(category),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                decoration: BoxDecoration(
                  gradient: isSelected ? AppColors.primaryGradient : null,
                  color: isSelected ? null : AppColors.card(isDark),
                  borderRadius: AppRadius.circular,
                  border: Border.all(
                    color: isSelected ? Colors.transparent : AppColors.border(isDark),
                  ),
                ),
                child: AppText(
                  title: category,
                  fontFamily: isSelected ? AppFonts.urbanistBold : AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.sm,
                  color: isSelected ? Colors.white : AppColors.textPrimary(isDark),
                ),
              ),
            );
          }).toList(),
        ),
        AppSpacing.h28,
        AppText(
          title: 'Tell us more',
          fontFamily: AppFonts.urbanistBold,
          fontSize: AppFontSize.lg,
          color: AppColors.textPrimary(isDark),
        ),
        AppSpacing.h4,
        AppText(
          title: 'The more detail you give, the faster we can help.',
          fontFamily: AppFonts.urbanistReg,
          fontSize: AppFontSize.sm,
          color: AppColors.textSecondary(isDark),
        ),
        AppSpacing.h12,
        Container(
          decoration: BoxDecoration(
            color: AppColors.card(isDark),
            borderRadius: AppRadius.card,
          ),
          child: TextField(
            controller: descriptionController,
            maxLines: 6,
            minLines: 5,
            style: TextStyle(
              fontFamily: AppFonts.urbanistReg,
              fontSize: AppFontSize.sm,
              color: AppColors.textPrimary(isDark),
            ),
            decoration: InputDecoration(
              contentPadding: const EdgeInsets.all(16),
              border: InputBorder.none,
              hintText: 'Describe what happened, and when...',
              hintStyle: TextStyle(color: AppColors.textHint(isDark)),
            ),
          ),
        ),
        AppSpacing.h28,
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: submitting ? null : onSubmit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
            ),
            child: submitting
                ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
            )
                : const AppText(
              title: 'Submit report',
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.md,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _SubmittedView extends StatelessWidget {
  final bool isDark;
  final VoidCallback onDone;
  const _SubmittedView({required this.isDark, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 84,
              width: 84,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: isDark ? 0.2 : 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, size: 40, color: AppColors.primary),
            ),
            AppSpacing.h24,
            AppText(
              title: 'Report submitted',
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.xl,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h8,
            AppText(
              title: 'Thanks for letting us know. Our team will look into it and reach out if we need more details.',
              fontFamily: AppFonts.urbanistReg,
              fontSize: AppFontSize.sm,
              color: AppColors.textSecondary(isDark),
              textAlign: TextAlign.center,
              height: 1.4,
            ),
            AppSpacing.h28,
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onDone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppRadius.card),
                ),
                child: const AppText(
                  title: 'Done',
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.md,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}