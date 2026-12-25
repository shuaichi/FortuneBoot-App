import 'package:dio/dio.dart';

/// 平台条件导入兜底桩（由 `if (dart.library.js_interop)` 与 `if (dart.library.io)` 实际覆盖）。
HttpClientAdapter createPlatformDioAdapter(Object Function() createHttpClient) {
  return HttpClientAdapter();
}
