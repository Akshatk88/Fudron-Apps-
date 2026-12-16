import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../data/models/restaurant_model.dart';
import '../../branding/app_colors.dart';
import '../../branding/theme_color_provider.dart';

/// Marker artwork for the restaurants map: a brand-red teardrop with a white
/// fork-and-knife for restaurants, and a blue dot with a soft halo for the
/// user.
typedef RestaurantMapPins = ({
  BitmapDescriptor restaurant,
  BitmapDescriptor me,
});

final restaurantMapPinsProvider = FutureProvider<RestaurantMapPins>((
  ref,
) async {
  // Redrawn when the user switches theme colour, since the pin is brand-red.
  ref.watch(themeColorProvider);
  final view = ui.PlatformDispatcher.instance.views.first;
  final dpr = view.devicePixelRatio;
  final mk = (view.physicalSize.width / dpr) / 720;
  return (
    restaurant: await _drawRestaurantPin(dpr, mk),
    me: await _drawUserDot(dpr, mk),
  );
});

Future<BitmapDescriptor> _drawRestaurantPin(double dpr, double mk) async {
  // 32 x 38 on the mockup.
  final pinW = 32 * mk;
  final pinH = 38 * mk;
  final w = pinW * dpr;
  final h = pinH * dpr;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final rim = w * 0.05;
  final r = w / 2 - rim;
  final center = Offset(w / 2, r + rim);

  // Teardrop: a circle whose sides taper to a point at the bottom.
  final path = Path()
    ..moveTo(w / 2, h - rim)
    ..quadraticBezierTo(
      w * 0.12,
      center.dy + r * 0.85,
      center.dx - r,
      center.dy,
    )
    ..arcTo(Rect.fromCircle(center: center, radius: r), 3.14159, 3.14159, false)
    ..quadraticBezierTo(w * 0.88, center.dy + r * 0.85, w / 2, h - rim)
    ..close();

  canvas.drawShadow(path, Colors.black, w * 0.07, false);
  canvas.drawPath(path, Paint()..color = AppColors.primary);
  canvas.drawPath(
    path,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = rim,
  );

  final icon = Icons.restaurant_rounded;
  final tp = TextPainter(textDirection: TextDirection.ltr)
    ..text = TextSpan(
      text: String.fromCharCode(icon.codePoint),
      style: TextStyle(
        fontSize: r * 1.15,
        fontFamily: icon.fontFamily,
        package: icon.fontPackage,
        color: Colors.white,
      ),
    )
    ..layout();
  tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));

  return _toDescriptor(recorder, w, h, pinW, pinH);
}

Future<BitmapDescriptor> _drawUserDot(double dpr, double mk) async {
  // 60px halo, 26px white ring, 20px blue dot on the mockup.
  final size = 60 * mk;
  final s = size * dpr;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final c = Offset(s / 2, s / 2);
  const blue = Color(0xFF2F80ED);

  canvas.drawCircle(c, s / 2, Paint()..color = blue.withValues(alpha: 0.18));
  canvas.drawCircle(c, 13 * mk * dpr, Paint()..color = Colors.white);
  canvas.drawCircle(c, 10 * mk * dpr, Paint()..color = blue);

  return _toDescriptor(recorder, s, s, size, size);
}

Future<BitmapDescriptor> _toDescriptor(
  ui.PictureRecorder recorder,
  double pxW,
  double pxH,
  double dpW,
  double dpH,
) async {
  final image = await recorder.endRecording().toImage(pxW.ceil(), pxH.ceil());
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  return BitmapDescriptor.bytes(
    bytes!.buffer.asUint8List(),
    width: dpW,
    height: dpH,
  );
}

/// Cache key for [restaurantPhotoPinProvider]: the restaurant's id, name and
/// the photos worth trying, in order.
String restaurantPinKey(RestaurantModel r) {
  final urls = <String>{
    for (final u in [r.imageUrl, ...r.coverImages])
      if (u.startsWith('http')) u,
  }.take(3);
  // A leading "~" marks a closed outlet: its photo is drawn in greyscale.
  return [r.isOpen ? r.id : '~${r.id}', r.name, ...urls].join('\n');
}

/// The pin for each of [restaurants] that is ready so far, by restaurant id.
Map<String, BitmapDescriptor> watchRestaurantPins(
  WidgetRef ref,
  Iterable<RestaurantModel> restaurants,
) {
  return {
    for (final r in restaurants)
      r.id: ?ref.watch(restaurantPhotoPinProvider(restaurantPinKey(r))).value,
  };
}

/// One restaurant's pin: the brand teardrop with the restaurant's own photo
/// inside it.
final restaurantPhotoPinProvider =
    FutureProvider.family<BitmapDescriptor, String>((ref, key) async {
      ref.watch(themeColorProvider);
      final view = ui.PlatformDispatcher.instance.views.first;
      final dpr = view.devicePixelRatio;
      final mk = (view.physicalSize.width / dpr) / 720;

      final parts = key.split('\n');
      final name = parts.length > 1 ? parts[1] : '';
      final closed = parts.first.startsWith('~');
      for (final url in parts.skip(2)) {
        try {
          final photo = await _decodeSquare(await _fetch(url), dpr, mk);
          return await _drawBadgePin(dpr, mk, (canvas, center, r) {
            canvas.save();
            canvas.clipPath(
              Path()..addOval(Rect.fromCircle(center: center, radius: r)),
            );
            canvas.drawImageRect(
              photo,
              Rect.fromLTWH(
                0,
                0,
                photo.width.toDouble(),
                photo.height.toDouble(),
              ),
              Rect.fromCircle(center: center, radius: r),
              Paint()
                ..filterQuality = FilterQuality.medium
                ..colorFilter = closed ? _greyscale : null,
            );
            canvas.restore();
          });
        } catch (_) {
          // Try the next photo, then the initial.
        }
      }

      final initial = name.trim().isEmpty
          ? '?'
          : String.fromCharCode(name.trim().toUpperCase().runes.first);
      return _drawBadgePin(dpr, mk, (canvas, center, r) {
        final tp = TextPainter(textDirection: TextDirection.ltr)
          ..text = TextSpan(
            text: initial,
            style: TextStyle(
              fontSize: r * 1.1,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          )
          ..layout();
        tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
      });
    });

Future<Uint8List> _fetch(String url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
  try {
    final req = await client
        .getUrl(Uri.parse(url))
        .timeout(const Duration(seconds: 6));
    final res = await req.close().timeout(const Duration(seconds: 8));
    if (res.statusCode != 200) throw HttpException('HTTP ${res.statusCode}');
    final builder = BytesBuilder(copy: false);
    await for (final chunk in res.timeout(const Duration(seconds: 8))) {
      builder.add(chunk);
      if (builder.length > 3 * 1024 * 1024) {
        throw const HttpException('too large');
      }
    }
    return builder.takeBytes();
  } finally {
    client.close(force: true);
  }
}

/// Decodes [bytes] scaled so the shorter side fits the pin's photo, then
/// centre-crops it to a square, so the photo keeps its proportions.
Future<ui.Image> _decodeSquare(Uint8List bytes, double dpr, double mk) async {
  final side = (50 * mk * dpr).ceil();
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final codec = await ui.instantiateImageCodecWithSize(
    buffer,
    getTargetSize: (w, h) {
      final scale = side / (w < h ? w : h);
      if (scale >= 1) return ui.TargetImageSize(width: w, height: h);
      return ui.TargetImageSize(
        width: (w * scale).ceil(),
        height: (h * scale).ceil(),
      );
    },
  );
  final img = (await codec.getNextFrame()).image;
  final s = img.width < img.height ? img.width : img.height;
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawImageRect(
    img,
    Rect.fromLTWH((img.width - s) / 2, (img.height - s) / 2, s / 1, s / 1),
    Rect.fromLTWH(0, 0, s / 1, s / 1),
    Paint()..filterQuality = FilterQuality.medium,
  );
  return recorder.endRecording().toImage(s, s);
}

/// The large teardrop used for a single restaurant, with [paintInside] filling
/// the circle in its head (centre and radius in pixels).
Future<BitmapDescriptor> _drawBadgePin(
  double dpr,
  double mk,
  void Function(Canvas canvas, Offset center, double radius) paintInside,
) async {
  // 50 x 60 on the mockup — larger than the plain pin so the photo reads.
  final pinW = 50 * mk;
  final pinH = 60 * mk;
  final w = pinW * dpr;
  final h = pinH * dpr;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  final rim = w * 0.07;
  final r = w / 2 - rim;
  final center = Offset(w / 2, r + rim);

  final path = Path()
    ..moveTo(w / 2, h - rim)
    ..quadraticBezierTo(
      w * 0.12,
      center.dy + r * 0.85,
      center.dx - r,
      center.dy,
    )
    ..arcTo(Rect.fromCircle(center: center, radius: r), 3.14159, 3.14159, false)
    ..quadraticBezierTo(w * 0.88, center.dy + r * 0.85, w / 2, h - rim)
    ..close();

  canvas.drawShadow(path, Colors.black, w * 0.07, false);
  canvas.drawPath(path, Paint()..color = AppColors.primary);
  paintInside(canvas, center, r - rim * 0.9);
  canvas.drawPath(
    path,
    Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = rim,
  );

  return _toDescriptor(recorder, w, h, pinW, pinH);
}

const ColorFilter _greyscale = ColorFilter.matrix(<double>[
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0.2126, 0.7152, 0.0722, 0, 0, //
  0, 0, 0, 1, 0,
]);
