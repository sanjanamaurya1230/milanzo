import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Represents the real-time internet quality and reachability state.
enum NetworkStatus {
  online,
  slow,
  noInternet,
  offline,
}

class NetworkState {
  final NetworkStatus status;
  final int? latencyMs;
  final bool isChecking;
  final bool slowBannerDismissed;
  final DateTime? lastCheckedAt;

  const NetworkState({
    this.status = NetworkStatus.online,
    this.latencyMs,
    this.isChecking = false,
    this.slowBannerDismissed = false,
    this.lastCheckedAt,
  });

  bool get isDisconnected =>
      status == NetworkStatus.offline || status == NetworkStatus.noInternet;

  bool get isSlow => status == NetworkStatus.slow;

  NetworkState copyWith({
    NetworkStatus? status,
    int? latencyMs,
    bool clearLatency = false,
    bool? isChecking,
    bool? slowBannerDismissed,
    DateTime? lastCheckedAt,
  }) {
    return NetworkState(
      status: status ?? this.status,
      latencyMs: clearLatency ? null : (latencyMs ?? this.latencyMs),
      isChecking: isChecking ?? this.isChecking,
      slowBannerDismissed: slowBannerDismissed ?? this.slowBannerDismissed,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    );
  }
}

class NetworkCheckerNotifier extends Notifier<NetworkState> {
  static const Duration _probeTimeout = Duration(seconds: 4);
  static const int _slowThresholdMs = 2200;
  static const Duration _periodicInterval = Duration(seconds: 12);

  final Connectivity _connectivity = Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;
  Timer? _periodicTimer;
  bool _probeInFlight = false;

  @override
  NetworkState build() {
    _startListening();
    ref.onDispose(() {
      _connectivitySub?.cancel();
      _periodicTimer?.cancel();
    });
    return const NetworkState(status: NetworkStatus.online, isChecking: true);
  }

  void _startListening() {
    // Immediate initial check
    Future.microtask(checkNow);

    // Instant reaction to Wi-Fi / Mobile Data toggles
    _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
      if (_isAllNone(results)) {
        state = state.copyWith(
          status: NetworkStatus.offline,
          clearLatency: true,
          isChecking: false,
          slowBannerDismissed: false,
          lastCheckedAt: DateTime.now(),
        );
      } else {
        checkNow();
      }
    });

    // Periodic check for silent drops or slow connections
    _periodicTimer = Timer.periodic(_periodicInterval, (_) {
      checkNow(silent: true);
    });
  }

  bool _isAllNone(List<ConnectivityResult> results) {
    return results.isEmpty ||
        results.every((r) => r == ConnectivityResult.none);
  }

  /// Checks both interface connectivity and actual internet reachability/speed.
  Future<void> checkNow({bool silent = false}) async {
    if (_probeInFlight) return;
    _probeInFlight = true;

    if (!silent) {
      state = state.copyWith(isChecking: true);
    }

    try {
      final results = await _connectivity.checkConnectivity();
      if (_isAllNone(results)) {
        state = state.copyWith(
          status: NetworkStatus.offline,
          clearLatency: true,
          isChecking: false,
          slowBannerDismissed: false,
          lastCheckedAt: DateTime.now(),
        );
        return;
      }

      final latency = await _measureReachabilityMs();
      if (latency == null) {
        state = state.copyWith(
          status: NetworkStatus.noInternet,
          clearLatency: true,
          isChecking: false,
          slowBannerDismissed: false,
          lastCheckedAt: DateTime.now(),
        );
      } else if (latency >= _slowThresholdMs) {
        final shouldResetDismiss = state.status != NetworkStatus.slow;
        state = state.copyWith(
          status: NetworkStatus.slow,
          latencyMs: latency,
          isChecking: false,
          slowBannerDismissed:
              shouldResetDismiss ? false : state.slowBannerDismissed,
          lastCheckedAt: DateTime.now(),
        );
      } else {
        state = state.copyWith(
          status: NetworkStatus.online,
          latencyMs: latency,
          isChecking: false,
          slowBannerDismissed: false,
          lastCheckedAt: DateTime.now(),
        );
      }
    } finally {
      _probeInFlight = false;
    }
  }

  void dismissSlowBanner() {
    if (state.status == NetworkStatus.slow) {
      state = state.copyWith(slowBannerDismissed: true);
    }
  }

  /// Performs a lightweight HTTP 204 probe to verify actual internet + latency.
  Future<int?> _measureReachabilityMs() async {
    final stopwatch = Stopwatch()..start();
    final client = HttpClient()..connectionTimeout = _probeTimeout;
    try {
      final request = await client
          .headUrl(Uri.parse('https://clients3.google.com/generate_204'))
          .timeout(_probeTimeout);
      final response = await request.close().timeout(_probeTimeout);
      await response.drain<void>();
      stopwatch.stop();
      if (response.statusCode >= 200 && response.statusCode < 400) {
        return stopwatch.elapsedMilliseconds;
      }
      return null;
    } catch (_) {
      // Fallback: raw DNS + TCP check to Cloudflare in case Google endpoint is blocked
      try {
        final fallbackWatch = Stopwatch()..start();
        final socket = await Socket.connect(
          '1.1.1.1',
          443,
          timeout: _probeTimeout,
        );
        fallbackWatch.stop();
        socket.destroy();
        return fallbackWatch.elapsedMilliseconds;
      } catch (_) {
        return null;
      }
    } finally {
      client.close(force: true);
    }
  }
}

final networkStatusProvider =
    NotifierProvider<NetworkCheckerNotifier, NetworkState>(
  NetworkCheckerNotifier.new,
);
