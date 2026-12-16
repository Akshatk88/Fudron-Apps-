class ZoneModel {
  ZoneModel({required this.id, required this.name, required this.points});

  factory ZoneModel.fromJson(Map<String, dynamic> json) {
    double? n(Object? v) =>
        v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');
    final rawCoordinates = (json['coordinates'] as List? ?? []);
    final points = <({double lat, double lng})>[];
    for (final p in rawCoordinates) {
      double? lat;
      double? lng;
      if (p is List && p.length >= 2) {
        lat = n(p[0]);
        lng = n(p[1]);
      } else if (p is Map) {
        lat = n(p['latitude'] ?? p['lat']);
        lng = n(p['longitude'] ?? p['lng']);
      }
      if (lat != null && lng != null) points.add((lat: lat, lng: lng));
    }

    return ZoneModel(
      id: (json['_id'] ?? '').toString(),
      name: (json['name'] ?? json['zoneName'] ?? 'Zone').toString(),
      points: points,
    );
  }

  final String id;
  final String name;
  final List<({double lat, double lng})> points;
}
