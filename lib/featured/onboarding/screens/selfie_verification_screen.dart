import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/featured/onboarding/models/selfie_verification_state.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/featured/onboarding/widgets/selfie_verification_widgets.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:face_detection_tflite/face_detection_tflite_native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

class SelfieVerificationScreen extends ConsumerStatefulWidget {
  const SelfieVerificationScreen({super.key});

  @override
  ConsumerState<SelfieVerificationScreen> createState() =>
      _SelfieVerificationScreenState();
}

class _SelfieVerificationScreenState
    extends ConsumerState<SelfieVerificationScreen> with WidgetsBindingObserver {
  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  FaceDetector? _faceDetector;

  SelfiePhase _phase = SelfiePhase.instructions;
  SelfieLivenessStep _step = SelfieLivenessStep.alignStraight;
  File? _capturedFile;

  bool _isStartingCamera = false;
  bool _isInitializing = false;
  bool _permissionDenied = false;
  bool _isPermanentlyDenied = false;
  String? _errorMessage;
  bool _isProcessingFrame = false;
  bool _isCapturing = false;
  bool _isContinuing = false;

  String? _hintText;
  int _alignedFrames = 0;
  int _smileFrames = 0;
  bool _eyesWereOpen = false;
  bool _sawBlinkClose = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _phase == SelfiePhase.scanning &&
        !_isInitializing &&
        _permissionDenied) {
      _recheckPermissionOnResume();
    }
  }

  Future<void> _recheckPermissionOnResume() async {
    final status = await Permission.camera.status;
    if (!mounted) return;
    if (status.isGranted) {
      _initCamera();
    } else {
      setState(() {
        _isPermanentlyDenied =
            status.isPermanentlyDenied || status.isRestricted;
        _errorMessage = _isPermanentlyDenied
            ? AppStrings.selfieCameraPermissionPermanentError
            : AppStrings.selfieCameraPermissionError;
      });
    }
  }

  Future<void> _startVerification() async {
    if (_isStartingCamera) return;
    setState(() {
      _isStartingCamera = true;
      _phase = SelfiePhase.scanning;
    });
    await _initCamera();
    if (mounted) setState(() => _isStartingCamera = false);
  }

  Future<void> _initCamera() async {
    setState(() {
      _isInitializing = true;
      _permissionDenied = false;
      _isPermanentlyDenied = false;
      _errorMessage = null;
      _hintText = null;
      _step = SelfieLivenessStep.alignStraight;
      _alignedFrames = 0;
      _smileFrames = 0;
      _eyesWereOpen = false;
      _sawBlinkClose = false;
      _isCapturing = false;
    });

    var status = await Permission.camera.status;
    if (!status.isGranted &&
        !status.isPermanentlyDenied &&
        !status.isRestricted) {
      status = await Permission.camera.request();
    }

    if (!status.isGranted) {
      if (!mounted) return;
      final permanentlyDenied =
          status.isPermanentlyDenied || status.isRestricted;
      setState(() {
        _isInitializing = false;
        _permissionDenied = true;
        _isPermanentlyDenied = permanentlyDenied;
        _errorMessage = permanentlyDenied
            ? AppStrings.selfieCameraPermissionPermanentError
            : AppStrings.selfieCameraPermissionError;
      });
      return;
    }

    try {
      final previousController = _cameraController;
      _cameraController = null;
      await previousController?.dispose();

      _faceDetector ??= await FaceDetector.create(
        model: FaceDetectionModel.frontCamera,
        minScore: 0.50,
        minFaceSize: 0.15,
        enableTracking: true,
      );

      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        if (!mounted) return;
        setState(() {
          _isInitializing = false;
          _errorMessage = AppStrings.selfieCameraInitError;
        });
        return;
      }

      _frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        _frontCamera!,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.yuv420
            : ImageFormatGroup.bgra8888,
      );

      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }

      _cameraController = controller;
      await controller.startImageStream(_onCameraFrame);

      if (mounted) {
        setState(() => _isInitializing = false);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isInitializing = false;
        _errorMessage = AppStrings.selfieCameraInitError;
      });
    }
  }

  DeviceOrientation _effectiveDeviceOrientation() {
    final controller = _cameraController;
    if (controller != null && controller.value.isInitialized) {
      return controller.value.deviceOrientation;
    }
    if (!mounted) return DeviceOrientation.portraitUp;
    return MediaQuery.of(context).orientation == Orientation.portrait
        ? DeviceOrientation.portraitUp
        : DeviceOrientation.landscapeLeft;
  }

  Future<void> _onCameraFrame(CameraImage image) async {
    final detector = _faceDetector;
    if (detector == null ||
        !detector.isReady ||
        _isProcessingFrame ||
        _isCapturing ||
        _step == SelfieLivenessStep.captured ||
        _phase != SelfiePhase.scanning ||
        !mounted) {
      return;
    }

    _isProcessingFrame = true;
    try {
      final camera = _frontCamera;
      final CameraFrameRotation? rotation = camera == null
          ? null
          : rotationForFrame(
              width: image.width,
              height: image.height,
              sensorOrientation: camera.sensorOrientation,
              isFrontCamera:
                  camera.lensDirection == CameraLensDirection.front,
              deviceOrientation: _effectiveDeviceOrientation(),
            );

      final faces = await detector.detectFacesFromCameraImage(
        image,
        mode: FaceDetectionMode.full,
        rotation: rotation,
        maxDim: 640,
      );
      if (!mounted) return;

      _evaluateFaces(faces);
    } catch (_) {
      // Ignore transient frame errors.
    } finally {
      _isProcessingFrame = false;
    }
  }

  void _evaluateFaces(List<Face> faces) {
    if (faces.isEmpty) {
      _alignedFrames = 0;
      _smileFrames = 0;
      setState(() => _hintText = AppStrings.selfieNoFaceHint);
      return;
    }
    if (faces.length > 1) {
      _alignedFrames = 0;
      _smileFrames = 0;
      setState(() => _hintText = AppStrings.selfieMultipleFacesHint);
      return;
    }

    final face = faces.first;
    final yaw = face.headEulerAngleY ?? 0.0;
    final roll = face.headEulerAngleZ ?? 0.0;

    switch (_step) {
      case SelfieLivenessStep.alignStraight:
        final isStraight = yaw.abs() <= 15 && roll.abs() <= 15;
        if (isStraight) {
          _alignedFrames++;
          if (_alignedFrames >= 3) {
            setState(() {
              _hintText = null;
              _step = SelfieLivenessStep.turnLeft;
            });
          } else {
            setState(() => _hintText = null);
          }
        } else {
          _alignedFrames = 0;
          setState(() => _hintText = null);
        }
        break;

      case SelfieLivenessStep.turnLeft:
        if (yaw > 16) {
          setState(() {
            _hintText = null;
            _step = SelfieLivenessStep.turnRight;
          });
        } else if (_hintText != null) {
          setState(() => _hintText = null);
        }
        break;

      case SelfieLivenessStep.turnRight:
        if (yaw < -16) {
          _smileFrames = 0;
          setState(() {
            _hintText = null;
            _step = SelfieLivenessStep.smile;
          });
        } else if (_hintText != null) {
          setState(() => _hintText = null);
        }
        break;

      case SelfieLivenessStep.smile:
        final smileProb = face.smilingProbability;
        final isStraight = yaw.abs() <= 18 && roll.abs() <= 18;
        final isSmiling = smileProb == null ? isStraight : smileProb > 0.50;
        if (isStraight && isSmiling) {
          _smileFrames++;
          if (_smileFrames >= 2) {
            _eyesWereOpen = false;
            _sawBlinkClose = false;
            setState(() {
              _hintText = null;
              _step = SelfieLivenessStep.blink;
            });
          }
        } else {
          _smileFrames = 0;
          if (_hintText != null) setState(() => _hintText = null);
        }
        break;

      case SelfieLivenessStep.blink:
        final leftOpen = face.leftEyeOpenProbability;
        final rightOpen = face.rightEyeOpenProbability;
        if (leftOpen == null || rightOpen == null) return;

        final bothOpen = leftOpen > 0.60 && rightOpen > 0.60;
        final bothClosed = leftOpen < 0.40 && rightOpen < 0.40;

        if (!_eyesWereOpen && bothOpen) {
          _eyesWereOpen = true;
        } else if (_eyesWereOpen && !_sawBlinkClose && bothClosed) {
          _sawBlinkClose = true;
        } else if (_sawBlinkClose && leftOpen > 0.55 && rightOpen > 0.55) {
          _onLivenessVerified();
        }
        break;

      case SelfieLivenessStep.captured:
        break;
    }
  }

  Future<void> _onLivenessVerified() async {
    if (_isCapturing) return;
    _isCapturing = true;
    setState(() {
      _hintText = null;
      _step = SelfieLivenessStep.captured;
    });

    try {
      final controller = _cameraController;
      if (controller == null || !controller.value.isInitialized) return;

      if (controller.value.isStreamingImages) {
        await controller.stopImageStream().catchError((_) {});
      }

      // Wait for any in-flight TFLite frame evaluation to finish.
      var waitCount = 0;
      while (_isProcessingFrame && waitCount < 15) {
        await Future<void>.delayed(const Duration(milliseconds: 30));
        waitCount++;
      }

      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (!mounted || !controller.value.isInitialized) return;

      final xfile = await controller.takePicture();
      if (!mounted) return;

      // Detach CameraPreview from the widget tree BEFORE disposing controller
      // to avoid native CameraX Surface/BufferQueue abandonment & ANR.
      _cameraController = null;
      setState(() {
        _capturedFile = File(xfile.path);
        _phase = SelfiePhase.verified;
        _isCapturing = false;
      });

      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(controller.dispose().catchError((_) {}));
      });
    } catch (_) {
      _isCapturing = false;
      if (mounted) _initCamera();
    }
  }

  Future<void> _retakeSelfie() async {
    setState(() {
      _capturedFile = null;
      _phase = SelfiePhase.scanning;
    });
    await _initCamera();
  }

  Future<void> _onContinue() async {
    final file = _capturedFile;
    if (file == null || _isContinuing) return;
    setState(() => _isContinuing = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 300));
      if (!mounted) return;
      // Stored strictly for verification — never added to public profile photos.
      ref.read(onboardingDataProvider.notifier).updateVerificationSelfie(file);
      context.push(AppRoutes.voiceVerification);
    } finally {
      if (mounted) setState(() => _isContinuing = false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cameraController?.dispose();
    _faceDetector?.dispose();
    super.dispose();
  }

  String get _instruction {
    switch (_step) {
      case SelfieLivenessStep.alignStraight:
        return AppStrings.selfieStepAlign;
      case SelfieLivenessStep.turnLeft:
        return AppStrings.selfieStepTurnLeft;
      case SelfieLivenessStep.turnRight:
        return AppStrings.selfieStepTurnRight;
      case SelfieLivenessStep.smile:
        return AppStrings.selfieStepSmile;
      case SelfieLivenessStep.blink:
        return AppStrings.selfieStepBlink;
      case SelfieLivenessStep.captured:
        return AppStrings.selfieStepHoldStill;
    }
  }

  IconData get _stepIcon {
    switch (_step) {
      case SelfieLivenessStep.alignStraight:
        return Icons.face_rounded;
      case SelfieLivenessStep.turnLeft:
        return Icons.arrow_back_rounded;
      case SelfieLivenessStep.turnRight:
        return Icons.arrow_forward_rounded;
      case SelfieLivenessStep.smile:
        return Icons.sentiment_satisfied_alt_rounded;
      case SelfieLivenessStep.blink:
        return Icons.visibility_outlined;
      case SelfieLivenessStep.captured:
        return Icons.verified_rounded;
    }
  }

  Color get _ovalColor {
    if (_hintText != null) return AppColors.error;
    if (_step == SelfieLivenessStep.captured) return AppColors.success;
    return AppColors.gold;
  }

  @override
  Widget build(BuildContext context) {
    if (_phase == SelfiePhase.instructions) {
      return SelfieInstructionsView(
        onBack: () => context.pop(),
        onStart: _startVerification,
        isLoading: _isStartingCamera,
      );
    }

    if (_phase == SelfiePhase.verified && _capturedFile != null) {
      return SelfieVerifiedPreviewView(
        selfieFile: _capturedFile!,
        onBack: () => context.pop(),
        onRetake: _retakeSelfie,
        onContinue: _onContinue,
        isContinuing: _isContinuing,
      );
    }

    final controller = _cameraController;
    final ovalW = (context.screenWidth * 0.68).clamp(220.0, 290.0);
    final ovalH = ovalW * 1.32;

    return Scaffold(
      backgroundColor: AppColors.bg(true),
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (!_isInitializing &&
              _errorMessage == null &&
              controller != null &&
              controller.value.isInitialized)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: controller.value.previewSize?.height ?? 720,
                height: controller.value.previewSize?.width ?? 1280,
                child: CameraPreview(controller),
              ),
            ),
          if (_errorMessage == null && !_isInitializing)
            CustomPaint(
              painter: _OvalOverlayPainter(
                ovalWidth: ovalW,
                ovalHeight: ovalH,
                borderColor: _ovalColor,
              ),
            ),
          SafeArea(
            child: Padding(
              padding: AppPadding.screen,
              child: Column(
                children: [
                  Row(
                    children: [
                      AppBackButton(
                        onPressed: () {
                          final oldController = _cameraController;
                          _cameraController = null;
                          setState(() => _phase = SelfiePhase.instructions);
                          if (oldController != null) {
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              unawaited(
                                oldController.dispose().catchError((_) {}),
                              );
                            });
                          }
                        },
                      ),
                      const Spacer(),
                      const AppText(
                        title: AppStrings.selfieVerifyTitle,
                        fontFamily: AppFonts.frauncesSemiBold,
                        fontSize: AppFontSize.xl,
                        color: AppColors.onPrimary,
                      ),
                      const Spacer(),
                      const SizedBox(width: 40),
                    ],
                  ),
                  AppSpacing.h12,
                  if (_errorMessage == null && !_isInitializing)
                    SelfieStepProgressPills(currentStep: _step),
                  const Spacer(),
                  if (_isInitializing)
                    const Column(
                      children: [
                        CircularProgressIndicator(color: AppColors.primary),
                        AppSpacing.h16,
                      ],
                    )
                  else if (_errorMessage != null)
                    Container(
                      width: double.infinity,
                      padding: AppPadding.lg,
                      decoration: BoxDecoration(
                        color: AppColors.darkCard,
                        borderRadius: AppRadius.card,
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            color: AppColors.primary,
                            size: AppSizes.iconXl,
                          ),
                          AppSpacing.h12,
                          AppText(
                            title: _errorMessage!,
                            textAlign: TextAlign.center,
                            fontFamily: AppFonts.urbanistMed,
                            fontSize: AppFontSize.md,
                            color: AppColors.onPrimary,
                          ),
                          AppSpacing.h20,
                          AppButton(
                            label: _isPermanentlyDenied
                                ? AppStrings.openSettingsLabel
                                : (_permissionDenied
                                    ? AppStrings.grantPermissionLabel
                                    : AppStrings.selfieRetryLabel),
                            onPressed: _isPermanentlyDenied
                                ? openAppSettings
                                : _initCamera,
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      width: double.infinity,
                      padding: AppPadding.md,
                      decoration: BoxDecoration(
                        color: AppColors.darkCard.withValues(alpha: 0.88),
                        borderRadius: AppRadius.card,
                        border: Border.all(
                          color: _ovalColor.withValues(alpha: 0.65),
                          width: 1.3,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _ovalColor.withValues(alpha: 0.18),
                            ),
                            child: Icon(
                              _hintText != null
                                  ? Icons.warning_amber_rounded
                                  : _stepIcon,
                              color: _ovalColor,
                              size: AppSizes.iconMd,
                            ),
                          ),
                          AppSpacing.w12,
                          Expanded(
                            child: AppText(
                              title: _hintText ?? _instruction,
                              fontFamily: AppFonts.urbanistSemiBold,
                              fontSize: AppFontSize.md,
                              color: AppColors.onPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  AppSpacing.h24,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OvalOverlayPainter extends CustomPainter {
  final double ovalWidth;
  final double ovalHeight;
  final Color borderColor;

  _OvalOverlayPainter({
    required this.ovalWidth,
    required this.ovalHeight,
    required this.borderColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.44);
    final ovalRect = Rect.fromCenter(
      center: center,
      width: ovalWidth,
      height: ovalHeight,
    );

    final backgroundPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final cutoutPath = Path()..addOval(ovalRect);
    final overlayPath = Path.combine(
      PathOperation.difference,
      backgroundPath,
      cutoutPath,
    );

    canvas.drawPath(
      overlayPath,
      Paint()..color = Colors.black.withValues(alpha: 0.62),
    );

    canvas.drawOval(
      ovalRect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2,
    );
  }

  @override
  bool shouldRepaint(covariant _OvalOverlayPainter oldDelegate) {
    return oldDelegate.borderColor != borderColor ||
        oldDelegate.ovalWidth != ovalWidth ||
        oldDelegate.ovalHeight != ovalHeight;
  }
}
