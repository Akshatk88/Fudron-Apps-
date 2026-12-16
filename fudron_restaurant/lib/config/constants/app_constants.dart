import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConstants {
  static const String title = 'Fudron Vendor';

  /// Backend REST API host domain.
  static const String apiHost = String.fromEnvironment(
    'API_HOST',
    defaultValue: 'https://fudron.com',
  );

  /// Backend REST API base URL (all endpoints are mounted under `/api/v1`).
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://fudron.com/api/v1',
  );

  /// Socket.IO server base (same host, root path — see
  /// `Backend/socket-server.js`).
  static const String socketUrl = String.fromEnvironment(
    'SOCKET_URL',
    defaultValue: apiHost,
  );

  /// Resolves relative media paths (`/uploads/...`) against [apiHost].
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

  static String firbaseApiKey = (kIsWeb || Platform.isAndroid)
      ? "AIzaSyDX7ZboJcFIBthWSswhFAvHVxu2Q19Dc60"
      : "ios firebase api key";
  static String firebaseAppId = (kIsWeb || Platform.isAndroid)
      ? "1:94415701679:android:0c4f1e7e95077762b9f65a"
      : "ios firebase app id";
  static String firebasemessagingSenderId = (kIsWeb || Platform.isAndroid)
      ? "94415701679"
      : "ios firebase sender id";
  static String firebaseProjectId = (kIsWeb || Platform.isAndroid)
      ? "fudron-4cf94"
      : "ios firebase project id";

  /// Google Maps API key (Maps SDK for Android/iOS + Geocoding API enabled).
  static String mapKey = 'AIzaSyA48FGfEB-dJoj0ur--ee7MzwK0SxOzi80';

  static const String stripPublishKey = '';

  static String packageName = 'com.vendor.fudron';
  static String signKey = '';
}
