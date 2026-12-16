import 'package:date_your_love/core/network/api_client.dart';
import 'package:date_your_love/services/service_locator.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final dioProvider = Provider<Dio>((ref) {
  return sl<Dio>();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  return sl<ApiClient>();
});