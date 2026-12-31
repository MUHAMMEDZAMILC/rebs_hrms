import 'dart:io';

import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  /// Used until the server has sent the office settings once.
  static const String defaultTimezone = 'Asia/Kolkata';

  /// Location simulation and server controls. Never in a release build unless
  /// asked for with --dart-define=REVIEWER_TOOLS=true.
  static const bool reviewerTools =
      bool.fromEnvironment('REVIEWER_TOOLS') || !kReleaseMode;

  static const String _apiUrl = String.fromEnvironment('API_URL');

  /// The Android emulator reaches the computer it runs on at 10.0.2.2.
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
