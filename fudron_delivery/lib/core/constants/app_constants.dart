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

  static String firbaseApiKey = (Platform.isAndroid)
      ? "AIzaSyDX7ZboJcFIBthWSswhFAvHVxu2Q19Dc60"
      : "ios firebase api key";

  static String firebaseAppId = (Platform.isAndroid)
      ? "1:94415701679:android:3bb24f735ec01f6eb9f65a"
      : "ios firebase app id";

  static String firebasemessagingSenderId = (Platform.isAndroid)
      ? "94415701679"
      : "ios firebase sender id";

  static String firebaseProjectId = (Platform.isAndroid)
      ? "fudron-4cf94"
      : "ios firebase project id";

  static String mapKey = (Platform.isAndroid)
      ? 'AIzaSyA48FGfEB-dJoj0ur--ee7MzwK0SxOzi80'
      : 'your ios map key';

  static const String stripPublishKey = '';

  static List<LocaleLanguageList> languageList = [
    LocaleLanguageList(name: 'English', lang: 'en'),
  ];

  static String packageName = 'com.delivery.fudron';
  static String signKey = '';

  static const String fontFamily = 'Latin';
}
