import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

String get _defaultBackendUrl {
  if (!kIsWeb && Platform.isAndroid) {
    return 'http://10.0.2.2:5000';
  }
  return 'http://localhost:5000';
}

String get _defaultAiServiceUrl {
  if (!kIsWeb && Platform.isAndroid) {
    return 'http://10.0.2.2:8000';
  }
  return 'http://localhost:8000';
}

/// Configuration for connecting Flutter frontend to Node.js + Express + FastAPI services.
class ApiConfig {
  String backendBaseUrl;
  String aiServiceBaseUrl;
  bool useLiveBackend;

  ApiConfig({
    String? backendBaseUrl,
    String? aiServiceBaseUrl,
    this.useLiveBackend = true,
  })  : backendBaseUrl = backendBaseUrl ?? _defaultBackendUrl,
        aiServiceBaseUrl = aiServiceBaseUrl ?? _defaultAiServiceUrl;
}
