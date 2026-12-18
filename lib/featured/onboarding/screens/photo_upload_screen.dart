import 'dart:io';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/onboarding_scaffold.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

class PhotoUploadScreen extends ConsumerStatefulWidget {
  const PhotoUploadScreen({super.key});

  static const int minRequired = 4;
  static const int maxSlots = 6;

  @override
  ConsumerState<PhotoUploadScreen> createState() => _PhotoUploadScreenState();
}

class _PhotoUploadScreenState extends ConsumerState<PhotoUploadScreen> {
  final List<File?> _photos =
  List.filled(PhotoUploadScreen.maxSlots, null, growable: false);
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;

  int get _filledCount => _photos.where((p) => p != null).length;

  Future<void> _pickImage(int index) async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _PickerSheet(
        onCamera: () async {
          Navigator.pop(sheetContext);
          final file = await _picker.pickImage(
            source: ImageSource.camera,
            imageQuality: 85,
          );
          if (file != null) setState(() => _photos[index] = File(file.path));
        },
        onGallery: () async {
          Navigator.pop(sheetContext);
          final file = await _picker.pickImage(
            source: ImageSource.gallery,
            imageQuality: 85,
          );
          if (file != null) setState(() => _photos[index] = File(file.path));
        },
      ),
    );
  }

  void _removeImage(int index) => setState(() => _photos[index] = null);

  Future<void> _onFinish() async {
    if (_filledCount < PhotoUploadScreen.minRequired || _isLoading) return;
    setState(() => _isLoading = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      // Persist the picked public profile photo files into the provider.
      final files = _photos.whereType<File>().toList();
      ref.read(onboardingDataProvider.notifier).updatePhotos(files);
      context.push(AppRoutes.selfieVerification);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = _filledCount >= PhotoUploadScreen.minRequired;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return OnboardingScaffold(
      step: 8,
      totalSteps: 10,
      title: 'Time for a\nface reveal 📸',
      subtitle: 'Add at least ${PhotoUploadScreen.minRequired} photos. Real, recent, and clearly you.',
      onBack: () => context.pop(),
      bottomButton: AppButton(
        label: 'Continue',
        isLoading: _isLoading,
        onPressed: canContinue ? _onFinish : null,
      ),
      child: Column(
        children: [
          AppSpacing.h20,
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: PhotoUploadScreen.maxSlots,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final photo = _photos[index];
              final isRequired = index < PhotoUploadScreen.minRequired;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (photo != null) return;
                  _pickImage(index);
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedContainer(
                      duration: AppDurations.fast,
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.lg,
                        image: photo != null
                            ? DecorationImage(image: FileImage(photo), fit: BoxFit.cover)
                            : null,
                        border: Border.all(
                          color: photo != null
                              ? AppColors.border(isDark)
                              : (isRequired
                                  ? AppColors.border(isDark)
                                  : AppColors.darkBorder),
                          width: photo != null ? 1.6 : 1,
                        ),
                      ),
                      child: photo == null
                          ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_a_photo_rounded,
                            color: isRequired
                                ? AppColors.textPrimary(isDark)
                                : AppColors.darkTextHint,
                            size: 26,
                          ),
                          AppSpacing.h6,
                          AppText(
                            title: isRequired ? 'Required' : 'Optional',
                            fontFamily: AppFonts.urbanistMed,
                            fontSize: AppFontSize.xs,
                            color: isRequired
                                ? AppColors.textPrimary(isDark)
                                : AppColors.darkTextHint,
                          ),
                        ],
                      )
                          : null,
                    ),
                    if (photo != null)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: GestureDetector(
                          onTap: () => _removeImage(index),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: const BoxDecoration(
                              color: Colors.black87,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close_rounded,
                                color: Colors.white, size: 16),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          AppSpacing.h16,
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: AppRadius.md,
              border: Border.all(color: AppColors.border(isDark)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _TipRow(text: 'Avoid blurry or pixelated photos'),
                _TipRow(text: 'Show your face clearly — no sunglasses'),
                _TipRow(text: 'Skip group photos as your main picture'),
              ],
            ),
          ),
          AppSpacing.h16,
        ],
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final String text;
  const _TipRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.like, size: 16),
          AppSpacing.w8,
          Expanded(
            child: AppText(
              title: text,
              fontFamily: AppFonts.urbanistReg,
              fontSize: AppFontSize.sm,
              color: AppColors.darkTextSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerSheet extends StatelessWidget {
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  const _PickerSheet({required this.onCamera, required this.onGallery});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      decoration:  BoxDecoration(
        color: AppColors.bg(isDark),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 4,
            width: context.screenWidth*0.2,
            decoration: BoxDecoration(
              color: AppColors.darkBorder,
              borderRadius: AppRadius.circular,
            ),
          ),
          AppSpacing.h24,
          ListTile(
            onTap: onCamera,
            leading: const Icon(Icons.camera_alt_rounded, color: AppColors.primary),
            title:  AppText(
              title:  'Take a Photo',
              fontFamily: AppFonts.urbanistSemiBold,
              color: AppColors.textPrimary(isDark),
            ),
          ),
          ListTile(
            onTap: onGallery,
            leading: const Icon(Icons.photo_library_rounded, color: AppColors.primary),
            title:  AppText(
              title:  'Choose from Gallery',
              fontFamily: AppFonts.urbanistSemiBold,
              color: AppColors.textPrimary(isDark),
            ),
          ),
        ],
      ),
    );
  }
}