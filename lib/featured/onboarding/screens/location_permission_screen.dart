import 'package:date_your_love/core/constant/app_colors.dart';
import 'package:date_your_love/core/constant/app_dimensions.dart';
import 'package:date_your_love/core/constant/app_fonts.dart';
import 'package:date_your_love/core/extension/context_extension.dart';
import 'package:date_your_love/core/routes/app_routes.dart';
import 'package:date_your_love/core/utils/app_utils.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_data_provider.dart';
import 'package:date_your_love/featured/onboarding/provider/onboarding_options_provider.dart';
import 'package:date_your_love/featured/onboarding/provider/register_provider.dart';
import 'package:date_your_love/shared/buttons/app_button.dart';
import 'package:date_your_love/shared/widgets/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

class LocationPermissionScreen extends ConsumerStatefulWidget {
  const LocationPermissionScreen({super.key});

  @override
  ConsumerState<LocationPermissionScreen> createState() =>
      _LocationPermissionScreenState();
}

class _LocationPermissionScreenState
    extends ConsumerState<LocationPermissionScreen> with WidgetsBindingObserver {
  static const double _minKm = 1;
  static const double _defaultMaxKm = 100;

  double _distanceKm = 25;
  bool _isRequesting = false;
  bool _isCheckingOnResume = false;
  bool _hasLocationPermission = false;
  bool _isPermanentlyDenied = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _requestLocationOnEntryOrResume();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_hasLocationPermission) {
      _requestLocationOnEntryOrResume();
    }
  }

  Future<void> _requestLocationOnEntryOrResume() async {
    if (_isCheckingOnResume || !mounted) return;
    _isCheckingOnResume = true;
    try {
      var status = await Permission.locationWhenInUse.status;
      if (!status.isGranted && !status.isPermanentlyDenied) {
        status = await Permission.locationWhenInUse.request();
      }
      if (!mounted) return;

      if (status.isGranted) {
        setState(() {
          _hasLocationPermission = true;
          _isPermanentlyDenied = false;
        });
        return;
      }

      setState(() {
        _hasLocationPermission = false;
        _isPermanentlyDenied = status.isPermanentlyDenied;
      });

      if (status.isDenied && !status.isPermanentlyDenied) {
        // User denied location permission — send out of app.
        await SystemNavigator.pop();
      }
    } finally {
      _isCheckingOnResume = false;
    }
  }

  double get _maxKm {
    final backendMax =
        ref.read(onboardingOptionsProvider).value?.maxDistancePreferred;
    if (backendMax == null || backendMax < _minKm) {
      return _defaultMaxKm;
    }
    return backendMax.toDouble();
  }

  String _distanceLabelFor(double distanceKm, double maxKm) =>
      distanceKm >= maxKm ? '${maxKm.round()}+ km' : '${distanceKm.round()} km';

  Future<void> _onAllow() async {
    if (_isRequesting) return;
    setState(() => _isRequesting = true);

    var status = await Permission.locationWhenInUse.status;
    if (!status.isGranted && !status.isPermanentlyDenied) {
      status = await Permission.locationWhenInUse.request();
    }

    if (!mounted) return;

    if (!status.isGranted) {
      setState(() {
        _isRequesting = false;
        _hasLocationPermission = false;
        _isPermanentlyDenied = status.isPermanentlyDenied;
      });
      if (status.isPermanentlyDenied) {
        AppToast.error(
          context,
          'Location permission is required. Please enable it in Settings to continue.',
        );
        await openAppSettings();
      } else {
        await SystemNavigator.pop();
      }
      return;
    }

    setState(() {
      _hasLocationPermission = true;
      _isPermanentlyDenied = false;
    });

    double? lat;
    double? lng;
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => _isRequesting = false);
        AppToast.error(
          context,
          'Please turn on device Location (GPS) to continue.',
        );
        await Geolocator.openLocationSettings();
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      lat = position.latitude;
      lng = position.longitude;
    } catch (_) {
      // Proceed if permission is granted even when transient GPS fix fails.
    }

    if (!mounted) return;

    final selectedDistanceKm = _distanceKm.clamp(_minKm, _maxKm);

    ref.read(onboardingDataProvider.notifier).updateLocation(
      lat: lat,
      lng: lng,
      distancePreferredKm: selectedDistanceKm,
    );

    await ref.read(registerProvider.notifier).register();

    if (!mounted) return;
    setState(() => _isRequesting = false);

    final registerState = ref.read(registerProvider);

    registerState.when(
      data: (result) {
        if (result != null) {
          AppToast.success(context, result.message);
          context.push(AppRoutes.welcomeComplete);
        }
      },
      loading: () {},
      error: (error, _) {
        AppToast.error(
          context,
          error is FormatException
              ? error.message
              : 'Something went wrong while creating your profile. Please try again.',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final iconSize = (context.screenWidth * 0.42).clamp(140.0, 180.0);
    final optionsAsync = ref.watch(onboardingOptionsProvider);
    final backendMax = optionsAsync.value?.maxDistancePreferred;
    final maxKm = (backendMax != null && backendMax >= _minKm)
        ? backendMax.toDouble()
        : _defaultMaxKm;
    final effectiveDistanceKm = _distanceKm.clamp(_minKm, maxKm);

    return Scaffold(
      backgroundColor: AppColors.bg(isDark),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppPadding.screen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppSpacing.h24,
              AppText(
                title: 'So, are you from\naround here?',
                fontFamily: AppFonts.urbanistExtraBold,
                fontSize: AppFontSize.title,
                height: 1.2,
                color: AppColors.textPrimary(isDark),
              ),
              AppSpacing.h12,
              AppText(
                title:
                'Set your location to see who\'s in your neighborhood or beyond. You won\'t be able to match with people otherwise.',
                fontFamily: AppFonts.urbanistReg,
                fontSize: AppFontSize.md,
                height: 1.5,
                color: AppColors.textSecondary(isDark),
              ),
              AppSpacing.h24,
              Center(
                child: Container(
                  height: iconSize,
                  width: iconSize,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                    size: 56,
                  ),
                ),
              ),
              AppSpacing.h32,
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.card(isDark),
                  borderRadius: AppRadius.card,
                  border: Border.all(color: AppColors.border(isDark)),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.social_distance_rounded,
                            size: AppSizes.iconMd, color: AppColors.primary),
                        AppSpacing.w8,
                        Expanded(
                          child: AppText(
                            title: 'How far are you open to matching?',
                            fontFamily: AppFonts.urbanistSemiBold,
                            fontSize: AppFontSize.md,
                            color: AppColors.textPrimary(isDark),
                          ),
                        ),
                      ],
                    ),
                    AppSpacing.h16,
                    ShaderMask(
                      shaderCallback: (bounds) =>
                          AppColors.primaryGradient.createShader(bounds),
                      child: Text(
                        _distanceLabelFor(effectiveDistanceKm, maxKm),
                        style: const TextStyle(
                          fontFamily: AppFonts.urbanistBlack,
                          fontSize: 44,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    AppSpacing.h8,
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 6,
                        activeTrackColor: AppColors.primary,
                        inactiveTrackColor: AppColors.border(isDark),
                        thumbColor: Colors.white,
                        overlayColor: AppColors.primary.withValues(alpha: 0.2),
                        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
                      ),
                      child: Slider(
                        min: _minKm,
                        max: maxKm,
                        value: effectiveDistanceKm,
                        onChanged: (value) => setState(() => _distanceKm = value),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        AppText(
                          title: '${_minKm.round()} km',
                          fontFamily: AppFonts.urbanistReg,
                          fontSize: AppFontSize.sm,
                          color: AppColors.textHint(isDark),
                        ),
                        AppText(
                          title: 'Anywhere',
                          fontFamily: AppFonts.urbanistReg,
                          fontSize: AppFontSize.sm,
                          color: AppColors.textHint(isDark),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AppSpacing.h32,

              AppButton(
                label: _isPermanentlyDenied
                    ? 'Enable Location in Settings'
                    : 'Allow & Continue',
                isLoading: _isRequesting,
                onPressed: _isRequesting ? null : _onAllow,
              ),
              AppSpacing.h20,

              Center(
                child: Column(
                  children: [
                    AppText(
                      title: 'How is my location used?',
                      fontFamily: AppFonts.urbanistSemiBold,
                      fontSize: AppFontSize.md,
                      color: AppColors.textSecondary(isDark),
                    ),
                    AppSpacing.h4,
                    Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.textSecondary(isDark)),
                  ],
                ),
              ),
              AppSpacing.h16,
            ],
          ),
        ),
      ),
    );
  }
}