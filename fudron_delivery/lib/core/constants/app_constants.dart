import 'dart:io';

import 'package:food_user_application/features/language/domain/models/language_listing_model.dart';

class AppConstants {
  static const String title = 'Fudron Partner';

  static const bool chatEnabled = true;
  static const String appFontFamily = 'Latin';

  /// Backend REST API host domain .
  static const String apiHost = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'https://fudron.com',
  );

  /// Backend REST API base URL (all endpoints mounted under `/api/v1`).
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://fudron.com/api/v1',
  );

  /// Socket.IO server URL.
  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: apiHost,
  );

  static String resolveMediaUrl(String? raw) {
    final v = (raw ?? '').trim();
    if (v.isEmpty) return '';
    if (v.startsWith('http://') ||
        v.startsWith('https://') ||
        v.startsWith('data:')) {
      return v;
    }
    final path = v.startsWith('/') ? v : '/$v';
    return '$apiHost$path';
  }

  static String mapKey = (Platform.isAndroid)
      ? 'AIzaSyA48FGfEB-dJoj0ur--ee7MzwK0SxOzi80'
      : 'your ios map key';

  static List<LocaleLanguageList> languageList = [
    LocaleLanguageList(name: 'English', lang: 'en'),
  ];

  static String packageName = 'com.delivery.fudron';
  static const String fontFamily = 'Latin';
}
