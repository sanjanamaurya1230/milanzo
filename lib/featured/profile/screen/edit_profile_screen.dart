import 'dart:io';
import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/onboarding/models/onboarding_options.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_options_provider.dart';
import 'package:date_your_love/featured/profile/provider/edit_profile_provider.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/options_state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = ref.watch(isDarkModeProvider);
    final tab = ref.watch(editProfileTabProvider);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.primary),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: Text(
          'Edit profile',
          style: TextStyle(
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.xl,
            color: AppColors.textPrimary(isDark),
          ),
        ),
        actions: const [_SaveButton(), SizedBox(width: 8)],
      ),
      body: Column(
        children: [
          _EditPreviewTabs(isDark: isDark, tab: tab),
          Expanded(
            child: IndexedStack(
              index: tab,
              children: [
                _EditTabBody(isDark: isDark),
                _PreviewTabBody(isDark: isDark),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SaveButton extends ConsumerStatefulWidget {
  const _SaveButton();

  @override
  ConsumerState<_SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends ConsumerState<_SaveButton> {
  bool _saving = false;

  Future<void> _onSave() async {
    setState(() => _saving = true);
    try {
      await ref.read(editProfileProvider.notifier).save();
      if (mounted) AppToast.success(context, 'Profile updated successfully');
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Couldn\'t update profile. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_saving) {
      return const Padding(
        padding: EdgeInsets.all(14),
        child: SizedBox(
          height: 20,
          width: 20,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColors.primary,
          ),
        ),
      );
    }
    return TextButton(
      onPressed: _onSave,
      child: const Text(
        'Save',
        style: TextStyle(
          fontFamily: AppFonts.urbanistBold,
          fontSize: AppFontSize.md,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _EditPreviewTabs extends ConsumerWidget {
  final bool isDark;
  final int tab;
  const _EditPreviewTabs({required this.isDark, required this.tab});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final incomplete = ref.watch(editProfileProvider).completionPercent < 100;

    Widget tabItem(String label, int index, {bool showDot = false}) {
      final isSelected = tab == index;
      return Expanded(
        child: GestureDetector(
          onTap: () => ref.read(editProfileTabProvider.notifier).select(index),
          behavior: HitTestBehavior.opaque,
          child: Column(
            children: [
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontFamily: isSelected
                          ? AppFonts.urbanistBold
                          : AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.md,
                      color: isSelected
                          ? AppColors.textPrimary(isDark)
                          : AppColors.textSecondary(isDark),
                    ),
                  ),
                  if (showDot) ...[
                    const SizedBox(width: 5),
                    Container(
                      height: 6,
                      width: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              AnimatedContainer(
                duration: AppDurations.fast,
                height: 2,
                color: isSelected
                    ? AppColors.textPrimary(isDark)
                    : Colors.transparent,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: AppColors.bg(isDark),
      child: Row(
        children: [
          tabItem('Edit', 0),
          tabItem('Preview', 1, showDot: incomplete),
        ],
      ),
    );
  }
}

class _EditTabBody extends ConsumerWidget {
  final bool isDark;
  const _EditTabBody({required this.isDark});

  static List<String> _titles(List<OptionItem> items) =>
      items.map((o) => o.title).toList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(editProfileProvider);
    final notifier = ref.read(editProfileProvider.notifier);
    final optionsAsync = ref.watch(onboardingOptionsProvider);

    return optionsAsync.when(
      loading: () => const OptionsLoadingView(),
      error: (error, _) => OptionsErrorView(
        error: error,
        onRetry: () => ref.invalidate(onboardingOptionsProvider),
      ),
      data: (options) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
          children: [
            _NameField(
              isDark: isDark,
              value: state.firstName,
              onChanged: notifier.setFirstName,
            ),
            AppSpacing.h32,
            _MediaSection(
              isDark: isDark,
              photos: state.photos,
              notifier: notifier,
            ),
            AppSpacing.h32,
            _PromptCard(
              isDark: isDark,
              prompt: state.prompt,
              onTap: () => _editPrompt(context, ref),
            ),
            AppSpacing.h32,
            _FieldSection(
              isDark: isDark,
              label: 'Interests',
              badge: '+5%',
              showDot: state.interests.isEmpty,
              child: _ValueRow(
                isDark: isDark,
                icon: Icons.interests_outlined,
                text: state.interests.isEmpty
                    ? 'Add Interests'
                    : state.interests.join(', '),
                filled: state.interests.isNotEmpty,
                onTap: () =>
                    _editInterests(context, ref, _titles(options.interests)),
              ),
            ),
            AppSpacing.h32,
            _FieldSection(
              isDark: isDark,
              label: 'Relationship Goals',
              child: _ValueRow(
                isDark: isDark,
                icon: Icons.remove_red_eye_outlined,
                prefixText: 'Looking for',
                text: state.relationshipGoal,
                filled: true,
                onTap: () => _pickSingle(
                  context,
                  ref,
                  title: 'Relationship Goals',
                  options: _titles(options.lookingFor),
                  current: state.relationshipGoal,
                  onSelected: notifier.setRelationshipGoal,
                ),
              ),
            ),
            AppSpacing.h32,
            _FieldSection(
              isDark: isDark,
              label: 'Pronouns',
              child: _ValueRow(
                isDark: isDark,
                icon: Icons.person_outline,
                text: state.pronouns ?? 'Add pronouns',
                filled: state.pronouns != null,
                onTap: () => _pickSingle(
                  context,
                  ref,
                  title: 'Pronouns',
                  options: const [
                    'She/her',
                    'He/him',
                    'They/them',
                    'Add my own',
                  ],
                  current: state.pronouns,
                  onSelected: notifier.setPronouns,
                ),
              ),
            ),
            AppSpacing.h32,
            _FieldSection(
              isDark: isDark,
              label: 'Height',
              child: _ValueRow(
                isDark: isDark,
                icon: Icons.straighten_outlined,
                text: state.heightCm == null
                    ? 'Add height'
                    : '${state.heightCm!.round()} cm',
                filled: state.heightCm != null,
                onTap: () => _pickHeight(context, ref, state.heightCm ?? 170),
              ),
            ),
            AppSpacing.h32,
            _FieldSection(
              isDark: isDark,
              label: 'Relationship Type',
              child: _ValueRow(
                isDark: isDark,
                icon: Icons.favorite_border_rounded,
                text: state.relationshipType,
                filled: state.relationshipType != 'Open to...',
                onTap: () => _pickSingle(
                  context,
                  ref,
                  title: 'Relationship Type',
                  options: [..._titles(options.relationshipType), 'Open to...'],
                  current: state.relationshipType,
                  onSelected: notifier.setRelationshipType,
                ),
              ),
            ),
            AppSpacing.h32,
            _FieldSection(
              isDark: isDark,
              label: 'Religion',
              child: _ValueRow(
                isDark: isDark,
                icon: Icons.self_improvement_outlined,
                text: state.religion.isEmpty ? 'Add religion' : state.religion,
                filled: state.religion.isNotEmpty,
                onTap: () => _pickSingle(
                  context,
                  ref,
                  title: 'Religion',
                  options: _titles(options.religions),
                  current: state.religion,
                  onSelected: notifier.setReligion,
                ),
              ),
            ),
            AppSpacing.h32,
            _FieldSection(
              isDark: isDark,
              label: 'Languages I Know',
              child: _ValueRow(
                isDark: isDark,
                icon: Icons.translate_rounded,
                text: state.languages.isEmpty
                    ? 'Add languages'
                    : state.languages.join(', '),
                filled: state.languages.isNotEmpty,
                onTap: () =>
                    _editLanguages(context, ref, _titles(options.languages)),
              ),
            ),
            AppSpacing.h32,
            AppText(
              title: 'More About You',
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.lg,
              color: AppColors.textPrimary(isDark),
            ),
            AppSpacing.h12,
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.remove_red_eye_outlined,
              label: 'Looking for',
              value: state.relationshipGoal,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Looking for',
                options: _titles(options.lookingFor),
                current: state.relationshipGoal,
                onSelected: notifier.setRelationshipGoal,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.favorite_border_rounded,
              label: 'Open to...',
              value: state.openTo.isEmpty ? null : state.openTo.join(', '),
              onTap: () => _multiSelect(
                context,
                ref,
                title: 'Open to...',
                options: const ['Long-term', 'Short-term', 'Not sure yet'],
                current: state.openTo,
                onSelected: notifier.setOpenTo,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.translate_rounded,
              label: 'Add languages',
              value: state.languages.isEmpty
                  ? null
                  : state.languages.join(', '),
              onTap: () =>
                  _editLanguages(context, ref, _titles(options.languages)),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.restaurant_outlined,
              label: 'Diet',
              value: state.diet.isEmpty ? null : state.diet,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Diet',
                options: _titles(options.diet),
                current: state.diet,
                onSelected: notifier.setDiet,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.nightlight_round,
              label: 'Zodiac',
              value: state.zodiac,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Zodiac',
                options: _titles(options.zodiac),
                current: state.zodiac,
                onSelected: notifier.setZodiac,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.school_outlined,
              label: 'Education',
              value: state.education,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Education',
                options: _titles(options.education),
                current: state.education,
                onSelected: notifier.setEducation,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.child_friendly_outlined,
              label: 'Family Plans',
              value: state.familyPlans,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Family Plans',
                options: _titles(options.familyPlan),
                current: state.familyPlans,
                onSelected: notifier.setFamilyPlans,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.chat_bubble_outline_rounded,
              label: 'Communication Style',
              value: state.communicationStyle,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Communication Style',
                options: const [
                  'Big time texter',
                  'Phone caller',
                  'Video chatter',
                  'Bad texter but trying',
                  'Better in person',
                ],
                current: state.communicationStyle,
                onSelected: notifier.setCommunicationStyle,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.favorite_border_rounded,
              label: 'Love Style',
              value: state.loveStyle,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Love Style',
                options: _titles(options.loveStyle),
                current: state.loveStyle,
                onSelected: notifier.setLoveStyle,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.pets_outlined,
              label: 'Pets',
              value: state.pets,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Pets',
                options: _titles(options.pets),
                current: state.pets,
                onSelected: notifier.setPets,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.wine_bar_outlined,
              label: 'Drinking',
              value: state.drinking.isEmpty ? null : state.drinking,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Drinking',
                options: _titles(options.drinking),
                current: state.drinking,
                onSelected: notifier.setDrinking,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.smoking_rooms_outlined,
              label: 'Smoking',
              value: state.smoking.isEmpty ? null : state.smoking,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Smoking',
                options: _titles(options.smoking),
                current: state.smoking,
                onSelected: notifier.setSmoking,
              ),
            ),
            _PreferenceRow(
              isDark: isDark,
              icon: Icons.fitness_center_rounded,
              label: 'Workout',
              value: state.workout.isEmpty ? null : state.workout,
              onTap: () => _pickSingle(
                context,
                ref,
                title: 'Workout',
                options: _titles(options.workout),
                current: state.workout,
                onSelected: notifier.setWorkout,
              ),
              isLast: true,
            ),
          ],
        );
      },
    );
  }

  void _editPrompt(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(
      text: ref.read(editProfileProvider).prompt ?? '',
    );
    _showSheet(
      context,
      ref,
      title: 'Answer a prompt',
      builder: (sheetContext) {
        final isDark = ref.watch(isDarkModeProvider);
        return Padding(
          padding: const EdgeInsets.all(20),
          child: TextField(
            controller: controller,
            maxLines: 3,
            autofocus: true,
            style: TextStyle(
              color: AppColors.textPrimary(isDark),
              fontFamily: AppFonts.urbanistReg,
            ),
            decoration: const InputDecoration(
              hintText: 'Two truths and a lie...',
            ),
          ),
        );
      },
      onDone: () =>
          ref.read(editProfileProvider.notifier).setPrompt(controller.text),
    );
  }

  void _editInterests(
      BuildContext context,
      WidgetRef ref,
      List<String> options,
      ) {
    _multiSelect(
      context,
      ref,
      title: 'Interests',
      options: options,
      current: ref.read(editProfileProvider).interests,
      onSelected: ref.read(editProfileProvider.notifier).setInterests,
    );
  }

  void _editLanguages(
      BuildContext context,
      WidgetRef ref,
      List<String> options,
      ) {
    _multiSelect(
      context,
      ref,
      title: 'Languages I Know',
      options: options,
      current: ref.read(editProfileProvider).languages,
      onSelected: ref.read(editProfileProvider.notifier).setLanguages,
    );
  }

  void _pickSingle(
      BuildContext context,
      WidgetRef ref, {
        required String title,
        required List<String> options,
        required String? current,
        required ValueChanged<String> onSelected,
      }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(ref.read(isDarkModeProvider)),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final isDark = ref.read(isDarkModeProvider);
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppSpacing.h10,
              Text(
                title,
                style: TextStyle(
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.lg,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
              AppSpacing.h12,
              if (options.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No options available yet.',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistReg,
                      color: AppColors.textSecondary(isDark),
                    ),
                  ),
                ),
              ...options.map(
                    (o) => ListTile(
                  title: Text(
                    o,
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistMed,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                  trailing: o == current
                      ? const Icon(Icons.check, color: AppColors.primary)
                      : null,
                  onTap: () {
                    onSelected(o);
                    Navigator.pop(sheetContext);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _pickHeight(BuildContext context, WidgetRef ref, double initial) {
    double value = initial;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface(ref.read(isDarkModeProvider)),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${value.round()} cm',
                      style: const TextStyle(
                        fontFamily: AppFonts.urbanistExtraBold,
                        fontSize: AppFontSize.heading,
                        color: AppColors.primary,
                      ),
                    ),
                    Slider(
                      value: value,
                      min: 140,
                      max: 210,
                      activeColor: AppColors.primary,
                      onChanged: (v) => setSheetState(() => value = v),
                    ),
                    AppSpacing.h12,
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () {
                          ref.read(editProfileProvider.notifier).setHeight(value);
                          Navigator.pop(sheetContext);
                        },
                        child: const Text('Save'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _multiSelect(
      BuildContext context,
      WidgetRef ref, {
        required String title,
        required List<String> options,
        required List<String> current,
        required ValueChanged<List<String>> onSelected,
      }) {
    final selected = {...current};
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface(ref.read(isDarkModeProvider)),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (sheetContext, setSheetState) {
            final isDark = ref.read(isDarkModeProvider);
            return SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.8,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontFamily: AppFonts.urbanistBold,
                          fontSize: AppFontSize.lg,
                          color: AppColors.textPrimary(isDark),
                        ),
                      ),
                      AppSpacing.h16,
                      if (options.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(
                            'No options available yet.',
                            style: TextStyle(
                              fontFamily: AppFonts.urbanistReg,
                              color: AppColors.textSecondary(isDark),
                            ),
                          ),
                        ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: options.map((o) {
                          final isSelected = selected.contains(o);
                          return GestureDetector(
                            onTap: () => setSheetState(
                                  () => isSelected
                                  ? selected.remove(o)
                                  : selected.add(o),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 9,
                              ),
                              decoration: BoxDecoration(
                                gradient: isSelected
                                    ? AppColors.primaryGradient
                                    : null,
                                color: isSelected ? null : AppColors.card(isDark),
                                borderRadius: AppRadius.circular,
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.transparent
                                      : AppColors.border(isDark),
                                ),
                              ),
                              child: Text(
                                o,
                                style: TextStyle(
                                  fontFamily: AppFonts.urbanistSemiBold,
                                  fontSize: AppFontSize.sm,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary(isDark),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      AppSpacing.h16,
                      ElevatedButton(
                        onPressed: () {
                          onSelected(selected.toList());
                          Navigator.pop(sheetContext);
                        },
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSheet(
      BuildContext context,
      WidgetRef ref, {
        required String title,
        required WidgetBuilder builder,
        required VoidCallback onDone,
      }) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface(ref.read(isDarkModeProvider)),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        final isDark = ref.read(isDarkModeProvider);
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
          ),
          child: SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppSpacing.h16,
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.lg,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
                builder(sheetContext),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: ElevatedButton(
                    onPressed: () {
                      onDone();
                      Navigator.pop(sheetContext);
                    },
                    child: const Text('Save'),
                  ),
                ),
                AppSpacing.h16,
              ],
            ),
          ),
        );
      },
    );
  }
}

class _NameField extends StatefulWidget {
  final bool isDark;
  final String value;
  final ValueChanged<String> onChanged;
  const _NameField({
    required this.isDark,
    required this.value,
    required this.onChanged,
  });

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.value,
  );

  @override
  void didUpdateWidget(covariant _NameField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != _controller.text && widget.value != oldWidget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Name',
          style: TextStyle(
            fontFamily: AppFonts.urbanistSemiBold,
            fontSize: AppFontSize.md,
            color: AppColors.textPrimary(widget.isDark),
          ),
        ),
        AppSpacing.h8,
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.card(widget.isDark),
            borderRadius: AppRadius.lg,
          ),
          child: TextField(
            controller: _controller,
            onChanged: widget.onChanged,
            style: TextStyle(
              fontFamily: AppFonts.urbanistSemiBold,
              fontSize: AppFontSize.md,
              color: AppColors.textPrimary(widget.isDark),
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              hintText: 'Your first name',
            ),
          ),
        ),
      ],
    );
  }
}

class _MediaSection extends StatelessWidget {
  final bool isDark;
  final List<String?> photos;
  final EditProfileNotifier notifier;
  const _MediaSection({
    required this.isDark,
    required this.photos,
    required this.notifier,
  });

  Future<void> _pickImage(BuildContext context, int index) async {
    final picker = ImagePicker();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _PickerSheet(
        isDark: isDark,
        onCamera: () async {
          Navigator.pop(sheetContext);
          final file = await picker.pickImage(
            source: ImageSource.camera,
            imageQuality: 85,
          );
          if (file != null) notifier.setPhoto(index, File(file.path));
        },
        onGallery: () async {
          Navigator.pop(sheetContext);
          final file = await picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          );
          if (file != null) notifier.setPhoto(index, File(file.path));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 6, right: 6),
              height: 6,
              width: 6,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 10,
                children: [
                  Text(
                    'Media',
                    style: TextStyle(
                      fontFamily: AppFonts.urbanistBold,
                      fontSize: AppFontSize.lg,
                      color: AppColors.textPrimary(isDark),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        AppSpacing.h4,
        Text(
          'Add up to 9 photos.',
          style: TextStyle(
            fontFamily: AppFonts.urbanistReg,
            fontSize: AppFontSize.sm,
            height: 1.4,
            color: AppColors.textSecondary(isDark),
          ),
        ),
        AppSpacing.h16,
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 9,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.8,
          ),
          itemBuilder: (context, i) {
            final path = photos[i];
            return _PhotoSlot(
              isDark: isDark,
              path: path,
              onAdd: () => _pickImage(context, i),
              onRemove: () => notifier.removePhoto(i),
            );
          },
        ),
      ],
    );
  }
}

class _PhotoSlot extends StatelessWidget {
  final bool isDark;
  final String? path;
  final VoidCallback onAdd;
  final VoidCallback onRemove;
  const _PhotoSlot({
    required this.isDark,
    required this.path,
    required this.onAdd,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final isLocal = path != null && !path!.startsWith('http');

    return GestureDetector(
      onTap: path == null ? onAdd : null,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Container(
              color: AppColors.card(isDark),
              child: path == null
                  ? Center(
                child: Container(
                  height: 30,
                  width: 30,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add,
                    color: Colors.black,
                    size: 18,
                  ),
                ),
              )
                  : (isLocal
                  ? Image.file(File(path!), fit: BoxFit.cover)
                  : Image.network(path!, fit: BoxFit.cover)),
            ),
          ),
          if (path != null)
            Positioned(
              top: 6,
              right: 6,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  height: 22,
                  width: 22,
                  decoration: const BoxDecoration(
                    color: Colors.black87,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PickerSheet extends StatelessWidget {
  final bool isDark;
  final VoidCallback onCamera;
  final VoidCallback onGallery;
  const _PickerSheet({
    required this.isDark,
    required this.onCamera,
    required this.onGallery,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      decoration: BoxDecoration(
        color: AppColors.bg(isDark),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              onTap: onCamera,
              leading: const Icon(
                Icons.camera_alt_rounded,
                color: AppColors.primary,
              ),
              title: Text(
                'Take a Photo',
                style: TextStyle(
                  fontFamily: AppFonts.urbanistSemiBold,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ),
            ListTile(
              onTap: onGallery,
              leading: const Icon(
                Icons.photo_library_rounded,
                color: AppColors.primary,
              ),
              title: Text(
                'Choose from Gallery',
                style: TextStyle(
                  fontFamily: AppFonts.urbanistSemiBold,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PromptCard extends StatelessWidget {
  final bool isDark;
  final String? prompt;
  final VoidCallback onTap;
  const _PromptCard({
    required this.isDark,
    required this.prompt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: AppRadius.card,
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Select a prompt',
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistBold,
                    fontSize: AppFontSize.lg,
                    color: AppColors.textPrimary(isDark),
                  ),
                ),
                AppSpacing.h4,
                Text(
                  prompt?.isNotEmpty == true ? prompt! : 'Answer prompt',
                  style: TextStyle(
                    fontFamily: AppFonts.urbanistReg,
                    fontStyle: prompt?.isNotEmpty == true
                        ? FontStyle.normal
                        : FontStyle.italic,
                    fontSize: AppFontSize.sm,
                    color: AppColors.textSecondary(isDark),
                  ),
                ),
              ],
            ),
            Positioned(
              top: -4,
              right: -4,
              child: Container(
                height: 30,
                width: 30,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.add, color: Colors.black, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldSection extends StatelessWidget {
  final bool isDark;
  final String label;
  final String? badge;
  final bool showDot;
  final Widget child;
  const _FieldSection({
    required this.isDark,
    required this.label,
    required this.child,
    this.badge,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (showDot) ...[
              Container(
                height: 6,
                width: 6,
                margin: const EdgeInsets.only(right: 6),
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ],
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: AppFonts.urbanistSemiBold,
                  fontSize: AppFontSize.md,
                  color: AppColors.textPrimary(isDark),
                ),
              ),
            ),
            if (badge != null)
              Text(
                badge!,
                style: const TextStyle(
                  fontFamily: AppFonts.urbanistBold,
                  fontSize: AppFontSize.sm,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
        AppSpacing.h12,
        child,
      ],
    );
  }
}

class _ValueRow extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String text;
  final String? prefixText;
  final bool filled;
  final VoidCallback onTap;
  const _ValueRow({
    required this.isDark,
    required this.icon,
    required this.text,
    required this.filled,
    required this.onTap,
    this.prefixText,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: AppColors.card(isDark),
          borderRadius: AppRadius.lg,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.textSecondary(isDark)),
            const SizedBox(width: 12),
            if (prefixText != null) ...[
              Text(
                prefixText!,
                style: TextStyle(
                  fontFamily: AppFonts.urbanistMed,
                  fontSize: AppFontSize.md,
                  color: AppColors.textSecondary(isDark),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: filled
                      ? AppFonts.urbanistSemiBold
                      : AppFonts.urbanistMed,
                  fontSize: AppFontSize.md,
                  color: filled
                      ? AppColors.textPrimary(isDark)
                      : AppColors.textHint(isDark),
                ),
              ),
            ),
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

class _PreferenceRow extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String label;
  final String? value;
  final VoidCallback onTap;
  final bool isLast;
  const _PreferenceRow({
    required this.isDark,
    required this.icon,
    required this.label,
    required this.onTap,
    this.value,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
            bottom: BorderSide(
              color: AppColors.divider(isDark),
              width: 1,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 21, color: AppColors.textPrimary(isDark)),
            const SizedBox(width: 10),
            Expanded(
              child: AppText(
                title: label,
                fontFamily: AppFonts.urbanistMed,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
            ),
            Expanded(
              child: AppText(
                title: value?.isNotEmpty == true ? value! : 'Select',
                fontFamily: AppFonts.urbanistReg,
                fontSize: AppFontSize.sm,
                color: AppColors.textSecondary(isDark),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: AppColors.textSecondary(isDark),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewTabBody extends ConsumerWidget {
  final bool isDark;
  const _PreviewTabBody({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(editProfileProvider);
    final firstPhoto = state.photos.firstWhere(
          (p) => p != null,
      orElse: () => null,
    );
    final isLocal = firstPhoto != null && !firstPhoto.startsWith('http');

    return Padding(
      padding: const EdgeInsets.all(20),
      child: ClipRRect(
        borderRadius: AppRadius.card,
        child: AspectRatio(
          aspectRatio: 0.72,
          child: Stack(
            fit: StackFit.expand,
            children: [
              firstPhoto == null
                  ? Container(
                color: AppColors.card(isDark),
                child: const Icon(Icons.person, size: 80),
              )
                  : (isLocal
                  ? Image.file(File(firstPhoto), fit: BoxFit.cover)
                  : Image.network(firstPhoto, fit: BoxFit.cover)),
              const DecoratedBox(
                decoration: BoxDecoration(gradient: AppColors.cardScrim),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (state.prompt?.isNotEmpty == true) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          state.prompt!,
                          style: const TextStyle(
                            fontFamily: AppFonts.urbanistMed,
                            fontSize: AppFontSize.sm,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      AppSpacing.h12,
                    ],
                    if (state.interests.isNotEmpty)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: state.interests
                            .map(
                              (i) => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.15),
                              borderRadius: AppRadius.circular,
                            ),
                            child: Text(
                              i,
                              style: const TextStyle(
                                fontFamily: AppFonts.urbanistSemiBold,
                                fontSize: AppFontSize.xs,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        )
                            .toList(),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}