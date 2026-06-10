import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../models/store.dart';

class StoresRepository {
  Future<LatLng> getCurrentLocation() async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception('Локацијата е трајно одбиена. Овозможи ја во поставки.');
    }
    if (permission == LocationPermission.denied) {
      throw Exception('Дозволата за локација е одбиена.');
    }

    final pos = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.medium,
      timeLimit: const Duration(seconds: 20),
    );
    return LatLng(pos.latitude, pos.longitude);
  }

  Future<List<Store>> getNearbyStores(LatLng center,
      {int radiusMeters = 2000}) async {
    final delta = radiusMeters / 111000.0;
    final minLat = center.latitude - delta;
    final maxLat = center.latitude + delta;
    final minLon = center.longitude - delta;
    final maxLon = center.longitude + delta;
    final viewbox = '$minLon,$maxLat,$maxLon,$minLat';

    final results = <Store>[];
    final seen = <String>{};

    for (final term in ['supermarket', 'grocery store', 'convenience store']) {
      final uri = Uri.parse('https://nominatim.openstreetmap.org/search').replace(
        queryParameters: {
          'q': term,
          'format': 'json',
          'limit': '10',
          'viewbox': viewbox,
          'bounded': '1',
          'addressdetails': '1',
        },
      );

      final response = await http.get(uri, headers: {
        'User-Agent': 'PantryPal/1.0 (student project)',
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) continue;

      final list = jsonDecode(response.body) as List<dynamic>;
      for (final item in list) {
        final map = item as Map<String, dynamic>;
        final id = map['place_id'].toString();
        if (seen.contains(id)) continue;
        seen.add(id);

        final lat = double.tryParse(map['lat'] as String? ?? '') ?? 0;
        final lon = double.tryParse(map['lon'] as String? ?? '') ?? 0;
        final displayName = map['display_name'] as String? ?? '';
        final nameParts = displayName.split(',');
        final name = nameParts.isNotEmpty ? nameParts[0].trim() : 'Продавница';
        final address = nameParts.length > 1
            ? '${nameParts[1].trim()}${nameParts.length > 2 ? ', ${nameParts[2].trim()}' : ''}'
            : null;

        final type = map['type'] as String? ?? 'store';
        final storeType = type == 'supermarket'
            ? 'supermarket'
            : type == 'convenience'
                ? 'convenience'
                : 'grocery';

        results.add(Store(
          id: id,
          name: name,
          type: storeType,
          location: LatLng(lat, lon),
          address: address,
        ));
      }
    }

    return results;
  }
}
