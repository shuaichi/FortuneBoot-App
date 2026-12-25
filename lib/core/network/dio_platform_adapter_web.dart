import 'package:dio/browser.dart';
import 'package:dio/dio.dart';

/// Flutter Web 浏览器环境网络适配器（由浏览器宿主接管 XHR/Fetch 网络栈，避免触碰 `dart:io` `Platform._version`）。
HttpClientAdapter createPlatformDioAdapter(Object Function() _) {
  return BrowserHttpClientAdapter();
}
