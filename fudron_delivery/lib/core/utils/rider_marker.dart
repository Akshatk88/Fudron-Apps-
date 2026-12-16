import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class RiderMarker {
  RiderMarker._();

  static const _asset = 'assets/image/bike.png';

  /// On-screen width in logical pixels.
  static const double widthDp = 38;

  static BitmapDescriptor? _cached;
  static double? _cachedRatio;

  /// Rider vehicle types that get the motorbike picture.
  static bool usesBike(String? vehicleType) {
    final v = (vehicleType ?? '').toLowerCase().trim();
    return v.isEmpty ||
        const {
          'bike',
          'two_wheeler',
          'two-wheeler',
          'motorbike',
          'motorcycle',
          'scooter',
          'scooty',
        }.contains(v);
  }

  /// Decodes the bike once per screen density and reuses it.
  static Future<BitmapDescriptor> load() async {
    final ratio =
        ui.PlatformDispatcher.instance.implicitView?.devicePixelRatio ?? 2.0;
    final cached = _cached;
    if (cached != null && _cachedRatio == ratio) return cached;

    final data = await rootBundle.load(_asset);
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(),
      targetWidth: (widthDp * ratio).round(),
    );
    final frame = await codec.getNextFrame();
    final png = await frame.image.toByteData(format: ui.ImageByteFormat.png);

    final icon = BitmapDescriptor.bytes(
      png!.buffer.asUint8List(),
      imagePixelRatio: ratio,
    );
    _cached = icon;
    _cachedRatio = ratio;
    return icon;
  }

  /// A negative heading means "unknown" from the GPS; a marker must not be
  /// rotated by it.
  static double rotationFor(double heading) =>
      (heading.isFinite && heading >= 0) ? heading : 0;
}
