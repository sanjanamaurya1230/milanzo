import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/core/network/api_endpoints.dart';
import 'package:date_your_love/core/network/api_interceptors.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';

final sl = GetIt.instance;

Future<void> init() async {
  final navigatorKey = GlobalKey<NavigatorState>();
  sl.registerSingleton<GlobalKey<NavigatorState>>(navigatorKey);

  // Register Dio
  sl.registerLazySingleton<Dio>(
        () => Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl,
        connectTimeout: const Duration(seconds: 30),
        receiveTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    )..interceptors.addAll([
      ApiInterceptor(),
      LogInterceptor(
        requestBody: true,
        responseBody: true,
        logPrint: (object) {
        },
      ),
    ]),
  );

  sl.registerLazySingleton<ApiClient>(() => ApiClient(sl<Dio>()));
}