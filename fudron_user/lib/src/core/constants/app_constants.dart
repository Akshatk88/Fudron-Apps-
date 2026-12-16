import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class LocaleLanguageList {
  final String name;
  final String lang;
  final String? flag;

  const LocaleLanguageList({required this.name, required this.lang, this.flag});
}

/// Central App Constants for Fudron User Application.
class AppConstants {
  const AppConstants._();

  static const String title = 'Fudron';
  static const String appName = 'Fudron';

  /// Merchant name shown on the Razorpay checkout sheet.
  static const String brandName = 'Fudron';

  /// Public logo URL for the Razorpay sheet.
  static const String brandLogoUrl = String.fromEnvironment('BRAND_LOGO_URL');
  static const String appVersion = '1.0.0';

  /// Backend REST API host domain.
  static const String hostUrl = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'https://fudron.com',
  );

  /// Backend REST API base URL (all endpoints mounted under `/api/v1`).
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '$hostUrl/api/v1',
  );

  /// Socket.IO server URL.
  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: hostUrl,
  );

  /// Firebase project configuration for User App (com.user.fudron).
  static String firebaseApiKey = (kIsWeb || Platform.isAndroid)
      ? "AIzaSyDX7ZboJcFIBthWSswhFAvHVxu2Q19Dc60"
      : "ios firebase api key";

  static String get firbaseApiKey => firebaseApiKey;

  static String firebaseAppId = (kIsWeb || Platform.isAndroid)
      ? "1:94415701679:android:44f1fa34a6940502b9f65a"
      : "ios firebase app id";

  static String firebaseMessagingSenderId = (kIsWeb || Platform.isAndroid)
      ? "94415701679"
      : "ios firebase sender id";

  static String get firebasemessagingSenderId => firebaseMessagingSenderId;

  static String firebaseProjectId = (kIsWeb || Platform.isAndroid)
      ? "fudron-4cf94"
      : "ios firebase project id";

  static String firebaseDatabaseUrl =
      "https://fudron-4cf94-default-rtdb.firebaseio.com";

  /// Google Maps API key (Maps SDK + Geocoding API).
  static String mapKey = 'AIzaSyA5ckk37WN_-961FlZZFOoJ6ZWlYk34mWQ';

  /// Payment Gateway keys.
  static const String stripePublishKey = '';
  static const String stripPublishKey = stripePublishKey;

  static String razorpayKey = const String.fromEnvironment('RAZORPAY_KEY_ID');

  /// Supported App Languages.
  static List<LocaleLanguageList> languageList = const [
    LocaleLanguageList(name: 'English', lang: 'en'),
  ];

  static String packageName = 'com.user.fudron';
  static String signKey = '';
}
