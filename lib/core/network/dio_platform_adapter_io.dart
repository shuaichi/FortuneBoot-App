import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

/// 原生端（Android / iOS / HarmonyOS / Desktop / VM Test）零重定向、反 DNS 重绑定与 TLS 指纹钉扎适配器。
HttpClientAdapter createPlatformDioAdapter(
  HttpClient Function() createHttpClient,
) {
  return IOHttpClientAdapter(
    createHttpClient: createHttpClient,
  );
}
