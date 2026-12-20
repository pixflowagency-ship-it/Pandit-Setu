import 'package:flutter/foundation.dart';

class ApiConfig {
  // ─────────────────────────────────────────────────────────────────────────
  // HOW TO SET THE SERVER URL:
  //
  // Option A — Physical Android Phone over USB (ADB Reverse):
  //   1. Connect phone via USB with USB Debugging enabled.
  //   2. Run on host PC:  adb reverse tcp:5000 tcp:5000
  //   3. Default baseUrl resolves to: http://127.0.0.1:5000/api/v1
  //
  // Option B — Override via build-time definition:
  //   flutter run --dart-define=API_BASE_URL=http://127.0.0.1:5000/api/v1
  //
  // Option C — Production Release:
  //   flutter build apk --release --dart-define=API_BASE_URL=https://api.sarvmangal.app/api/v1
  // ─────────────────────────────────────────────────────────────────────────

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');
  static const String defaultLocalAndroidUrl = 'http://127.0.0.1:5000/api/v1';
  static const String defaultLocalDesktopUrl = 'http://localhost:5000/api/v1';
  static const String defaultProductionUrl = 'https://api.sarvmangal.app/api/v1';

  static String get baseUrl {
    // 1. Explicitly provided override takes highest precedence (CLI or CI/CD)
    if (_envBaseUrl.isNotEmpty) {
      return _envBaseUrl;
    }

    // 2. Production release builds default to secure HTTPS production endpoint
    if (kReleaseMode) {
      return defaultProductionUrl;
    }

    // 3. Web platform development
    if (kIsWeb) {
      return defaultLocalDesktopUrl;
    }

    // 4. Platform defaults for development and QA testing
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // Physical device via USB ADB reverse tunneling (adb reverse tcp:5000 tcp:5000)
        // routes 127.0.0.1 directly to the local development backend on port 5000.
        return defaultLocalAndroidUrl;
      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      default:
        return defaultLocalDesktopUrl;
    }
  }

  static String get socketUrl {
    return baseUrl.replaceAll('/api/v1', '');
  }
}
