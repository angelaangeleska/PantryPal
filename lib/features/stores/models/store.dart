import 'package:latlong2/latlong.dart';

class Store {
  final String id;
  final String name;
  final String type;
  final LatLng location;
  final String? address;
  final String? openingHours;

  const Store({
    required this.id,
    required this.name,
    required this.type,
    required this.location,
    this.address,
    this.openingHours,
  });

  factory Store.fromOverpass(Map<String, dynamic> element) {
    final tags = element['tags'] as Map<String, dynamic>? ?? {};
    final lat = (element['lat'] as num).toDouble();
    final lon = (element['lon'] as num).toDouble();

    final name = tags['name'] as String? ??
        tags['brand'] as String? ??
        _defaultName(tags['shop'] as String? ?? 'store');

    final street = tags['addr:street'] as String?;
    final housenumber = tags['addr:housenumber'] as String?;
    final address = (street != null)
        ? '$street${housenumber != null ? ' $housenumber' : ''}'
        : null;

    return Store(
      id: element['id'].toString(),
      name: name,
      type: tags['shop'] as String? ?? 'store',
      location: LatLng(lat, lon),
      address: address,
      openingHours: tags['opening_hours'] as String?,
    );
  }

  static String _defaultName(String type) => switch (type) {
        'supermarket' => 'Супермаркет',
        'grocery' => 'Прехранбена продавница',
        'convenience' => 'Мини маркет',
        _ => 'Продавница',
      };
}
