import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String _envHost = String.fromEnvironment('BACKEND_HOST');

  static String get host {
    if (_envHost.isNotEmpty) return _envHost;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return '10.0.2.2:3000';
    }
    return 'localhost:3000';
  }

  static String get httpBaseUrl => 'http://$host';
  static String get wsBaseUrl => 'ws://$host/ws';
}
