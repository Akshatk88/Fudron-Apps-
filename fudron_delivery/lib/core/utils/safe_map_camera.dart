import 'package:google_maps_flutter/google_maps_flutter.dart';

extension SafeMapCamera on GoogleMapController {
  /// Moves the camera, swallowing the error a controller throws once its map is
  /// gone.
  Future<bool> animateCameraSafe(CameraUpdate update) async {
    try {
      await animateCamera(update);
      return true;
    } catch (_) {
      return false;
    }
  }
}
