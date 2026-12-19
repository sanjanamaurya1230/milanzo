import 'dart:io';
import 'package:date_your_love/app/app_provider.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/profile/provider/profile_provider.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/textfield/app_textfield.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:date_your_love/shared/widgets/milanzo_brand_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';

class AadhaarVerificationScreen extends ConsumerStatefulWidget {
  const AadhaarVerificationScreen({super.key});

  @override
  ConsumerState<AadhaarVerificationScreen> createState() =>
      _AadhaarVerificationScreenState();
}

class _AadhaarVerificationScreenState
    extends ConsumerState<AadhaarVerificationScreen> {
  static const Color _blueTickColor = Color(0xFF1D9BF0);
  // Standard ISO/IEC 7810 ID-1 card aspect ratio (85.60mm x 53.98mm)
  static const double _aadhaarAspectRatio = 85.6 / 53.98;

  final _aadhaarController = TextEditingController();
  final _picker = ImagePicker();

  File? _frontImage;
  File? _backImage;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _aadhaarController.addListener(_onFormChanged);
  }

  void _onFormChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _aadhaarController.removeListener(_onFormChanged);
    _aadhaarController.dispose();
    super.dispose();
  }

  String get _digitsOnly =>
      _aadhaarController.text.replaceAll(RegExp(r'\D'), '');

  bool get _isFormValid =>
      _digitsOnly.length == 12 && _frontImage != null && _backImage != null;

  Future<void> _pickAndCrop({
    required bool isFront,
    required ImageSource source,
  }) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 95,
        maxWidth: 2000,
      );
      if (picked == null || !mounted) return;
      await _cropImage(path: picked.path, isFront: isFront);
    } catch (_) {
      if (mounted) {
        AppToast.error(context, 'Unable to open camera or gallery.');
      }
    }
  }

  Future<void> _cropImage({required String path, required bool isFront}) async {
    try {
      final cropped = await ImageCropper().cropImage(
        sourcePath: path,
        aspectRatio: const CropAspectRatio(ratioX: 85.6, ratioY: 53.98),
        compressQuality: 90,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: isFront ? 'Crop Aadhaar Front' : 'Crop Aadhaar Back',
            toolbarColor: AppColors.primary,
            toolbarWidgetColor: Colors.white,
            activeControlsWidgetColor: AppColors.primary,
            backgroundColor: Colors.black,
            cropFrameColor: _blueTickColor,
            cropGridColor: Colors.white54,
            lockAspectRatio: true,
            hideBottomControls: false,
            showCropGrid: true,
          ),
          IOSUiSettings(
            title: isFront ? 'Crop Aadhaar Front' : 'Crop Aadhaar Back',
            aspectRatioLockEnabled: true,
            resetAspectRatioEnabled: false,
          ),
        ],
      );

      if (cropped == null || !mounted) return;
      setState(() {
        if (isFront) {
          _frontImage = File(cropped.path);
        } else {
          _backImage = File(cropped.path);
        }
      });
    } catch (_) {
      if (mounted) {
        AppToast.error(
          context,
          'Could not open cropper. Please do a full app rebuild.',
        );
      }
    }
  }

  void _showSourceSheet({required bool isFront, required bool isDark}) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface(isDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              dense: true,
              leading: const Icon(Icons.camera_alt_rounded, color: _blueTickColor),
              title: AppText(
                title: 'Camera',
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickAndCrop(isFront: isFront, source: ImageSource.camera);
              },
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.photo_library_rounded, color: _blueTickColor),
              title: AppText(
                title: 'Gallery',
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: AppFontSize.md,
                color: AppColors.textPrimary(isDark),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickAndCrop(isFront: isFront, source: ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit(bool isDark) async {
    if (!_isFormValid || _isSubmitting || _frontImage == null || _backImage == null) {
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final res = await ref.read(profileProvider.notifier).submitBlueTickVerify(
            aadhaarNumber: _digitsOnly,
            aadhaarFront: _frontImage!,
            aadhaarBack: _backImage!,
          );
      if (!mounted) return;
      setState(() => _isSubmitting = false);

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => Dialog(
          backgroundColor: AppColors.surface(isDark),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: _blueTickColor.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.verified_rounded,
                    color: _blueTickColor,
                    size: 36,
                  ),
                ),
                AppSpacing.h16,
                AppText(
                  title: 'Verification Submitted!',
                  fontFamily: AppFonts.frauncesSemiBold,
                  fontSize: AppFontSize.xl,
                  color: AppColors.textPrimary(isDark),
                  textAlign: TextAlign.center,
                ),
                AppSpacing.h8,
                AppText(
                  title: res.message,
                  fontFamily: AppFonts.urbanistReg,
                  fontSize: AppFontSize.sm,
                  color: AppColors.textSecondary(isDark),
                  textAlign: TextAlign.center,
                  height: 1.4,
                ),
                AppSpacing.h20,
                SizedBox(
                  width: double.infinity,
                  child: AppButton(
                    label: 'Done',
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      if (mounted) context.pop();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      AppToast.error(context, e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = ref.watch(isDarkModeProvider);
    final digitsCount = _digitsOnly.length;
    final profile = ref.watch(profileProvider).value;
    final isRejected =
        profile?.verificationStatus?.toLowerCase() == 'rejected';
    final rejectReason = profile?.verificationRejectReason;

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: isDark
                  ? AppColors.duskGradient
                  : AppColors.splashGradient,
            ),
          ),
          const Positioned(
            top: -80,
            right: -60,
            child: AmbientGlow(size: 210, color: Color(0x2A1D9BF0)),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: Row(
                    children: [
                      const AppBackButton(),
                      AppSpacing.w12,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AppText(
                                  title: 'Blue Tick',
                                  fontFamily: AppFonts.frauncesSemiBold,
                                  fontSize: AppFontSize.xl,
                                  color: AppColors.textPrimary(isDark),
                                ),
                                AppSpacing.w6,
                                const Icon(
                                  Icons.verified_rounded,
                                  color: _blueTickColor,
                                  size: 20,
                                ),
                              ],
                            ),
                            AppText(
                              title: 'Verify identity with Aadhaar card',
                              fontFamily: AppFonts.urbanistReg,
                              fontSize: AppFontSize.xs,
                              color: AppColors.textSecondary(isDark),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                    children: [
                      if (isRejected) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.error
                                .withValues(alpha: isDark ? 0.16 : 0.09),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.error.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: AppColors.error,
                                size: 18,
                              ),
                              AppSpacing.w8,
                              Expanded(
                                child: AppText(
                                  title: (rejectReason != null &&
                                          rejectReason.trim().isNotEmpty)
                                      ? 'Rejected: $rejectReason'
                                      : 'Previous request was rejected. Please re-enter details & upload clear card photos.',
                                  fontFamily: AppFonts.urbanistSemiBold,
                                  fontSize: AppFontSize.xs,
                                  color: AppColors.textPrimary(isDark),
                                ),
                              ),
                            ],
                          ),
                        ),
                        AppSpacing.h14,
                      ],
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              AppText(
                                title: 'Aadhaar Number',
                                fontFamily: AppFonts.urbanistBold,
                                fontSize: AppFontSize.sm,
                                color: AppColors.textPrimary(isDark),
                              ),
                              AppText(
                                title: '$digitsCount/12',
                                fontFamily: AppFonts.urbanistSemiBold,
                                fontSize: AppFontSize.xs,
                                color: digitsCount == 12
                                    ? AppColors.success
                                    : AppColors.textHint(isDark),
                              ),
                            ],
                          ),
                          AppSpacing.h10,
                          AppTextField(
                            controller: _aadhaarController,
                            hintText: 'XXXX  XXXX  XXXX',
                            prefixIcon: Icons.credit_card_rounded,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(12),
                              _AadhaarNumberFormatter(),
                            ],
                          ),
                        ],
                      ),
                      AppSpacing.h18,
                      Row(
                        children: [
                          Expanded(
                            child: AppText(
                              title: 'Upload Aadhaar Card',
                              fontFamily: AppFonts.urbanistBold,
                              fontSize: AppFontSize.md,
                              color: AppColors.textPrimary(isDark),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _blueTickColor.withValues(alpha: 0.12),
                              borderRadius: AppRadius.circular,
                            ),
                            child: const AppText(
                              title: 'Card Cropper',
                              fontFamily: AppFonts.urbanistSemiBold,
                              fontSize: 11,
                              color: _blueTickColor,
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.h4,
                      AppText(
                        title:
                            'Crop tightly around the card so no extra background is included.',
                        fontFamily: AppFonts.urbanistReg,
                        fontSize: AppFontSize.xs,
                        color: AppColors.textSecondary(isDark),
                      ),
                      AppSpacing.h14,
                      Row(
                        children: [
                          Expanded(
                            child: _AadhaarCardSlot(
                              isDark: isDark,
                              title: 'Front Side',
                              imageFile: _frontImage,
                              aspectRatio: _aadhaarAspectRatio,
                              onUploadTap: () => _showSourceSheet(
                                isFront: true,
                                isDark: isDark,
                              ),
                              onRecropTap: () => _cropImage(
                                path: _frontImage!.path,
                                isFront: true,
                              ),
                              onRemoveTap: () =>
                                  setState(() => _frontImage = null),
                            ),
                          ),
                          AppSpacing.w12,
                          Expanded(
                            child: _AadhaarCardSlot(
                              isDark: isDark,
                              title: 'Back Side',
                              imageFile: _backImage,
                              aspectRatio: _aadhaarAspectRatio,
                              onUploadTap: () => _showSourceSheet(
                                isFront: false,
                                isDark: isDark,
                              ),
                              onRecropTap: () => _cropImage(
                                path: _backImage!.path,
                                isFront: false,
                              ),
                              onRemoveTap: () =>
                                  setState(() => _backImage = null),
                            ),
                          ),
                        ],
                      ),
                      AppSpacing.h16,
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 14,
                            color: AppColors.textHint(isDark),
                          ),
                          AppSpacing.w6,
                          AppText(
                            title:
                                'Encrypted & used only for Blue Tick verification',
                            fontFamily: AppFonts.urbanistMed,
                            fontSize: 11,
                            color: AppColors.textHint(isDark),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 16),
                  child: AppButton(
                    label: 'Submit for Blue Tick',
                    isLoading: _isSubmitting,
                    onPressed: _isFormValid ? () => _submit(isDark) : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AadhaarCardSlot extends StatelessWidget {
  final bool isDark;
  final String title;
  final File? imageFile;
  final double aspectRatio;
  final VoidCallback onUploadTap;
  final VoidCallback onRecropTap;
  final VoidCallback onRemoveTap;

  const _AadhaarCardSlot({
    required this.isDark,
    required this.title,
    required this.imageFile,
    required this.aspectRatio,
    required this.onUploadTap,
    required this.onRecropTap,
    required this.onRemoveTap,
  });

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF1D9BF0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AppText(
              title: title,
              fontFamily: AppFonts.urbanistBold,
              fontSize: AppFontSize.sm,
              color: AppColors.textPrimary(isDark),
            ),
            const Spacer(),
            if (imageFile != null)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.success,
                size: 18,
              ),
          ],
        ),
        AppSpacing.h10,
        AspectRatio(
          aspectRatio: aspectRatio,
          child: imageFile == null
              ? GestureDetector(
                  onTap: onUploadTap,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.card(isDark),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: blue.withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.add_a_photo_rounded,
                          color: blue,
                          size: 22,
                        ),
                        AppSpacing.h6,
                        AppText(
                          title: 'Upload $title',
                          fontFamily: AppFonts.urbanistSemiBold,
                          fontSize: AppFontSize.xs,
                          color: AppColors.textPrimary(isDark),
                        ),
                      ],
                    ),
                  ),
                )
              : Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Image.file(imageFile!, fit: BoxFit.cover),
                    ),
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _OverlayPill(
                            icon: Icons.crop_rounded,
                            label: 'Crop',
                            onTap: onRecropTap,
                          ),
                          AppSpacing.w4,
                          _OverlayPill(
                            icon: Icons.close_rounded,
                            label: '',
                            onTap: onRemoveTap,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _OverlayPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _OverlayPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.7),
          borderRadius: AppRadius.circular,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 13),
            if (label.isNotEmpty) ...[
              AppSpacing.w4,
              AppText(
                title: label,
                fontFamily: AppFonts.urbanistSemiBold,
                fontSize: 10,
                color: Colors.white,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AadhaarNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
