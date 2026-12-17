import 'dart:async';
import 'dart:io';
import 'package:camera/camera.dart';
import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/constant/app_string.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/shared/buttons/app_back_button.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:face_detection_tflite/face_detection_tflite_native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

enum _LivenessStep { alignStraight, turnLeft, turnRight, blink, verified }

class SelfieVerificationScreen extends StatefulWidget {
  const SelfieVerificationScreen({super.key});

  @override
  State<SelfieVerificationScreen> createState() =>
      _SelfieVerificationScreenState();
}

class _SelfieVerificationScreenState extends State<SelfieVerificationScreen>
    with WidgetsBindingObserver {
  CameraController? _cameraController;
  CameraDescription? _frontCamera;
  FaceDetector? _faceDetector;

  bool _isInitializing = true;
  bool _permissionDenied = false;
  bool _isPermanentlyDenied = false;
  String? _errorMessage;
  bool _isProcessingFrame = false;
  bool _isCapturing = false;

  _LivenessStep _step = _LivenessStep.alignStraight;
  String? _hintText;
  int _alignedFrames = 0;
  bool _eyesWereOpen = false;
  bool _sawBlinkClose = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initCamera();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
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

  Future<void> _initCamera() async {
    setState(() {
      _isInitializing = true;
      _permissionDenied = false;
      _isPermanentlyDenied = false;
      _errorMessage = null;
      _hintText = null;
      _step = _LivenessStep.alignStraight;
      _alignedFrames = 0;
      _eyesWereOpen = false;
      _sawBlinkClose = false;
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
        _step == _LivenessStep.verified ||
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

      _evaluateFaces(faces, image.width.toDouble(), image.height.toDouble());
    } catch (_) {
      // Ignore transient frame errors.
    } finally {
      _isProcessingFrame = false;
    }
  }

  void _evaluateFaces(List<Face> faces, double imgW, double imgH) {
    if (faces.isEmpty) {
      _alignedFrames = 0;
      setState(() => _hintText = AppStrings.selfieNoFaceHint);
      return;
    }
    if (faces.length > 1) {
      _alignedFrames = 0;
      setState(() => _hintText = AppStrings.selfieMultipleFacesHint);
      return;
    }

    final face = faces.first;
    final yaw = face.headEulerAngleY ?? 0.0;
    final roll = face.headEulerAngleZ ?? 0.0;

    switch (_step) {
      case _LivenessStep.alignStraight:
        final isStraight = yaw.abs() <= 15 && roll.abs() <= 15;
        if (isStraight) {
          _alignedFrames++;
          if (_alignedFrames >= 3) {
            setState(() {
              _hintText = null;
              _step = _LivenessStep.turnLeft;
            });
          } else {
            setState(() => _hintText = null);
          }
        } else {
          _alignedFrames = 0;
          setState(() => _hintText = null);
        }
        break;

      case _LivenessStep.turnLeft:
        if (yaw > 16) {
          setState(() {
            _hintText = null;
            _step = _LivenessStep.turnRight;
          });
        } else if (_hintText != null) {
          setState(() => _hintText = null);
        }
        break;

      case _LivenessStep.turnRight:
        if (yaw < -16) {
          _eyesWereOpen = false;
          _sawBlinkClose = false;
          setState(() {
            _hintText = null;
            _step = _LivenessStep.blink;
          });
        } else if (_hintText != null) {
          setState(() => _hintText = null);
        }
        break;

      case _LivenessStep.blink:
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

      case _LivenessStep.verified:
        break;
    }
  }

  Future<void> _onLivenessVerified() async {
    if (_isCapturing) return;
    _isCapturing = true;
    setState(() {
      _hintText = null;
      _step = _LivenessStep.verified;
    });

    try {
      final controller = _cameraController;
      if (controller == null || !controller.value.isInitialized) return;

      if (controller.value.isStreamingImages) {
        await controller.stopImageStream();
      }
      await Future.delayed(const Duration(milliseconds: 450));
      if (!mounted) return;

      final xfile = await controller.takePicture();
      if (!mounted) return;
      Navigator.of(context).pop(File(xfile.path));
    } catch (_) {
      _isCapturing = false;
      if (mounted) _initCamera();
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
      case _LivenessStep.alignStraight:
        return AppStrings.selfieStepAlign;
      case _LivenessStep.turnLeft:
        return AppStrings.selfieStepTurnLeft;
      case _LivenessStep.turnRight:
        return AppStrings.selfieStepTurnRight;
      case _LivenessStep.blink:
        return AppStrings.selfieStepBlink;
      case _LivenessStep.verified:
        return AppStrings.selfieStepHoldStill;
    }
  }

  IconData get _stepIcon {
    switch (_step) {
      case _LivenessStep.alignStraight:
        return Icons.face_retouching_natural_rounded;
      case _LivenessStep.turnLeft:
        return Icons.turn_left_rounded;
      case _LivenessStep.turnRight:
        return Icons.turn_right_rounded;
      case _LivenessStep.blink:
        return Icons.visibility_rounded;
      case _LivenessStep.verified:
        return Icons.verified_rounded;
    }
  }

  Color get _ovalColor {
    if (_step == _LivenessStep.verified) return AppColors.success;
    if (_hintText != null) return AppColors.warning;
    if (_step == _LivenessStep.alignStraight) return AppColors.gold;
    return AppColors.primary;
  }

  @override
  Widget build(BuildContext context) {
    final w = context.screenWidth;
    final h = context.screenHeight;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      body: Stack(
        fit: StackFit.expand,
        children: [
          if (_cameraController != null &&
              _cameraController!.value.isInitialized &&
              _errorMessage == null)
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _cameraController!.value.previewSize?.height ?? w,
                height: _cameraController!.value.previewSize?.width ?? h,
                child: CameraPreview(_cameraController!),
              ),
            )
          else
            Container(
              decoration: const BoxDecoration(gradient: AppColors.duskGradient),
            ),
          if (_errorMessage == null && !_isInitializing)
            CustomPaint(
              painter: _FaceOvalOverlayPainter(borderColor: _ovalColor),
              size: Size.infinite,
            ),
          SafeArea(
            child: Padding(
              padding: AppPadding.screen,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const AppBackButton(),
                      const AppText(
                        title: AppStrings.selfieVerifyTitle,
                        fontFamily: AppFonts.frauncesSemiBold,
                        fontSize: AppFontSize.xl,
                        color: AppColors.onPrimary,
                      ),
                      SizedBox(width: w * 0.11),
                    ],
                  ),
                  AppSpacing.h16,
                  if (_errorMessage == null && !_isInitializing)
                    _StepProgressRow(currentStep: _step),
                  const Spacer(),
                  if (_isInitializing)
                    const CircularProgressIndicator(color: AppColors.primary)
                  else if (_errorMessage != null)
                    Container(
                      padding: AppPadding.lg,
                      decoration: BoxDecoration(
                        color: AppColors.darkCard.withValues(alpha: 0.94),
                        borderRadius: AppRadius.card,
                        border: Border.all(
                          color: AppColors.gold.withValues(alpha: 0.35),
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
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _ovalColor.withValues(alpha: 0.16),
                            ),
                            child: Icon(_stepIcon, color: _ovalColor, size: 22),
                          ),
                          AppSpacing.w12,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppText(
                                  title: _instruction,
                                  fontFamily: AppFonts.urbanistBold,
                                  fontSize: AppFontSize.md,
                                  color: AppColors.onPrimary,
                                ),
                                if (_hintText != null) ...[
                                  AppSpacing.h4,
                                  AppText(
                                    title: _hintText!,
                                    fontFamily: AppFonts.urbanistMed,
                                    fontSize: AppFontSize.xs,
                                    color: AppColors.warning,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  AppSpacing.h16,
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StepProgressRow extends StatelessWidget {
  final _LivenessStep currentStep;
  const _StepProgressRow({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    final activeIndex = currentStep.index;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        final done = index < activeIndex || currentStep == _LivenessStep.verified;
        final active = index == activeIndex;
        return AnimatedContainer(
          duration: AppDurations.fast,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 5,
          width: active ? 28 : 16,
          decoration: BoxDecoration(
            borderRadius: AppRadius.circular,
            color: done
                ? AppColors.success
                : (active
                    ? AppColors.primary
                    : AppColors.onPrimary.withValues(alpha: 0.28)),
          ),
        );
      }),
    );
  }
}

class _FaceOvalOverlayPainter extends CustomPainter {
  final Color borderColor;
  const _FaceOvalOverlayPainter({required this.borderColor});

  @override
  void paint(Canvas canvas, Size size) {
    final ovalWidth = size.width * 0.68;
    final ovalHeight = ovalWidth * 1.28;
    final ovalRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.45),
      width: ovalWidth,
      height: ovalHeight,
    );

    final fullPath = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final ovalPath = Path()..addOval(ovalRect);
    final overlayPath = Path.combine(PathOperation.difference, fullPath, ovalPath);

    canvas.drawPath(
      overlayPath,
      Paint()..color = AppColors.darkBackground.withValues(alpha: 0.62),
    );

    canvas.drawOval(
      ovalRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..color = borderColor,
    );
  }

  @override
  bool shouldRepaint(covariant _FaceOvalOverlayPainter oldDelegate) =>
      oldDelegate.borderColor != borderColor;
}
