import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../data/stores_repository.dart';
import '../models/store.dart';

final storesRepositoryProvider = Provider<StoresRepository>((ref) {
  return StoresRepository();
});

final userLocationProvider = FutureProvider<LatLng>((ref) async {
  ref.keepAlive();
  return ref.read(storesRepositoryProvider).getCurrentLocation();
});

final nearbyStoresProvider = FutureProvider<List<Store>>((ref) async {
  ref.keepAlive();
  final location = await ref.watch(userLocationProvider.future);
  return ref.read(storesRepositoryProvider).getNearbyStores(location);
});
