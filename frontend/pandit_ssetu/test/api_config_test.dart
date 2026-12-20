import 'package:flutter_test/flutter_test.dart';
import 'package:pandit_ssetu/config/api_config.dart';

void main() {
  group('ApiConfig Tests', () {
    test('defaultLocalAndroidUrl uses loopback 127.0.0.1 on port 5000 for ADB reverse', () {
      expect(ApiConfig.defaultLocalAndroidUrl, equals('http://127.0.0.1:5000/api/v1'));
      expect(ApiConfig.defaultLocalAndroidUrl.contains('10.0.2.2'), isFalse);
    });

    test('defaultLocalDesktopUrl uses localhost on port 5000', () {
      expect(ApiConfig.defaultLocalDesktopUrl, equals('http://localhost:5000/api/v1'));
    });

    test('defaultProductionUrl enforces HTTPS protocol', () {
      expect(ApiConfig.defaultProductionUrl.startsWith('https://'), isTrue);
      expect(ApiConfig.defaultProductionUrl, equals('https://api.sarvmangal.app/api/v1'));
    });

    test('baseUrl returns a non-empty, well-formed URL ending with /api/v1', () {
      final url = ApiConfig.baseUrl;
      expect(url.isNotEmpty, isTrue);
      expect(url.endsWith('/api/v1'), isTrue);
      expect(url.startsWith('http://') || url.startsWith('https://'), isTrue);
    });

    test('socketUrl strips /api/v1 properly without trailing slash', () {
      final socketUrl = ApiConfig.socketUrl;
      expect(socketUrl.endsWith('/api/v1'), isFalse);
      expect(socketUrl.endsWith('/'), isFalse);
      expect(socketUrl, equals(ApiConfig.baseUrl.replaceAll('/api/v1', '')));
    });
  });
}

