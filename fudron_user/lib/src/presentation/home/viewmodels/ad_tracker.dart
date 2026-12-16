import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../di/catalog_providers.dart';

/// Impression / click counters for restaurant ad banners.
class AdTracker {
  AdTracker(this._send);

  final Future<void> Function(String adId, String event) _send;

  /// Ads already counted as seen in this app session.
  final Set<String> _impressed = <String>{};

  bool hasImpression(String adId) => _impressed.contains(adId);

  /// Counts the impression unless this ad was already seen this session.
  bool impression(String adId) {
    if (adId.isEmpty || !_impressed.add(adId)) return false;
    _fire(adId, 'impression');
    return true;
  }

  void click(String adId) {
    if (adId.isEmpty) return;
    _fire(adId, 'click');
  }

  void _fire(String adId, String event) {
    try {
      unawaited(_send(adId, event).catchError((Object _) {}));
    } catch (_) {
      // Tracking must never affect the screen.
    }
  }
}

/// Share of a card of [height] starting at [top] that lies inside the vertical
/// viewport [viewTop]..[viewBottom] (all in the same coordinates), from 0 to 1.
double visibleFraction({
  required double top,
  required double height,
  required double viewTop,
  required double viewBottom,
}) {
  if (height <= 0 || viewBottom <= viewTop) return 0;
  final bottom = top + height;
  final visibleTop = top > viewTop ? top : viewTop;
  final visibleBottom = bottom < viewBottom ? bottom : viewBottom;
  final visible = visibleBottom - visibleTop;
  if (visible <= 0) return 0;
  return (visible / height).clamp(0.0, 1.0);
}

/// One tracker for the whole app session (not auto-disposed), so the impression
/// dedupe survives leaving and re-entering Home.
final adTrackerProvider = Provider<AdTracker>((ref) {
  final remote = ref.watch(catalogRemoteDataSourceProvider);
  return AdTracker(remote.trackAdvertisement);
});
