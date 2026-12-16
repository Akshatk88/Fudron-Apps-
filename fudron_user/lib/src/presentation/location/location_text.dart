import '../../core/utils/localizations.dart';
import '../../data/models/address_model.dart';
import '../../platform/location/location_service.dart';
import 'delivery_location.dart';
import 'live_location_viewmodel.dart';

/// The two lines a location is described with: a short title ("Indore, Madhya
/// Pradesh") and the fuller address under it.
class LocationText {
  const LocationText(this.title, this.subtitle);

  final String title;
  final String subtitle;

  /// What the home header shows: the saved address when the user picked one,
  /// otherwise the live location; and when there is neither, what to do about
  /// it.
  factory LocationText.forHeader({
    required LiveLocationState live,
    required AddressModel? saved,
    required DeliveryLocationSource source,
  }) {
    if (source == DeliveryLocationSource.saved && saved != null) {
      return LocationText.forSaved(saved);
    }
    if (live.hasFix) return LocationText.forPlace(live.place!);
    if (saved != null) return LocationText.forSaved(saved);
    return LocationText.forLive(live);
  }

  /// The live location by itself, or why there isn't one yet.
  factory LocationText.forLive(LiveLocationState live) {
    if (live.hasFix) return LocationText.forPlace(live.place!);
    return switch (live.status) {
      LiveLocationStatus.permissionDenied => LocationText(
        appL10n.locationAllowAccess,
        appL10n.locationTapToSeeNearby,
      ),
      LiveLocationStatus.permissionBlocked => LocationText(
        appL10n.locationOffForFudron,
        appL10n.locationTapToOpenSettings,
      ),
      LiveLocationStatus.serviceOff => LocationText(
        appL10n.locationTurnOn,
        appL10n.locationTapToOpenLocationSettings,
      ),
      LiveLocationStatus.failed => LocationText(
        appL10n.locationCouldNotFindYou,
        appL10n.locationTapToTryAgain,
      ),
      LiveLocationStatus.loading || LiveLocationStatus.ready => LocationText(
        appL10n.locationLocatingYou,
        appL10n.locationFetchingCurrent,
      ),
    };
  }

  factory LocationText.forPlace(UserLocationResult p) {
    final cityLine = [
      p.city,
      p.state,
    ].where((s) => s.trim().isNotEmpty).join(', ');
    final title = cityLine.isNotEmpty
        ? cityLine
        : (p.area.isNotEmpty ? p.area : appL10n.locationCurrentLocation);

    var subtitle = p.fullAddress.trim().replaceAll(RegExp(r',\s*India$'), '');
    // A failed reverse lookup leaves raw coordinates; they are no use to read.
    if (subtitle.isEmpty || subtitle.startsWith('Lat:')) {
      subtitle = appL10n.locationYourCurrentLocation;
    }
    return LocationText(title, subtitle);
  }

  factory LocationText.forSaved(AddressModel a) {
    final cityLine = [
      a.city,
      a.state,
    ].where((s) => s.trim().isNotEmpty).join(', ');
    return LocationText(
      cityLine.isNotEmpty ? cityLine : a.title,
      a.fullAddress,
    );
  }
}
