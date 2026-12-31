import 'dart:io';

import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String defaultTimezone = 'Asia/Kolkata';

  static const bool reviewerTools =
      bool.fromEnvironment('REVIEWER_TOOLS') || !kReleaseMode;

  static const String _apiUrl = String.fromEnvironment('API_URL');

  static String get defaultApiUrl {
    if (_apiUrl.isNotEmpty) return _apiUrl;
    return Platform.isAndroid
        ? 'http://10.0.2.2:8080'
        : 'http://localhost:8080';
  }

  static const Duration connectTimeout = Duration(seconds: 5);
  static const Duration responseTimeout = Duration(seconds: 8);
  static const Duration locationCheckTimeout = Duration(seconds: 5);
  static const Duration locationTimeout = Duration(seconds: 15);
}
