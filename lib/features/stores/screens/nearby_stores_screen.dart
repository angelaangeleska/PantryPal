import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import '../models/store.dart';
import '../providers/stores_provider.dart';

class NearbyStoresScreen extends ConsumerStatefulWidget {
  const NearbyStoresScreen({super.key});

  @override
  ConsumerState<NearbyStoresScreen> createState() =>
      _NearbyStoresScreenState();
}

class _NearbyStoresScreenState extends ConsumerState<NearbyStoresScreen> {
  final _mapController = MapController();
  Store? _selectedStore;

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _onMarkerTap(Store store) {
    setState(() => _selectedStore = store);
    _mapController.move(store.location, 15.5);
  }

  void _recenter(LatLng location) {
    _mapController.move(location, 14);
  }

  @override
  Widget build(BuildContext context) {
    final locationAsync = ref.watch(userLocationProvider);
    final storesAsync = ref.watch(nearbyStoresProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Продавници во близина'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Освежи',
            onPressed: () {
              ref.invalidate(userLocationProvider);
              ref.invalidate(nearbyStoresProvider);
              setState(() => _selectedStore = null);
            },
          ),
        ],
      ),
      body: locationAsync.when(
        loading: () => const _LoadingView(message: 'Се добива локација...'),
        error: (e, _) => _ErrorView(message: e.toString()),
        data: (location) => Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: location,
                initialZoom: 14,
                onTap: (_, __) => setState(() => _selectedStore = null),
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.example.pantry_pal',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: location,
                      width: 48,
                      height: 48,
                      child: _UserMarker(),
                    ),
                  ],
                ),
                storesAsync.when(
                  loading: () => const MarkerLayer(markers: []),
                  error: (_, __) => const MarkerLayer(markers: []),
                  data: (stores) => MarkerLayer(
                    markers: stores
                        .map((s) => Marker(
                              point: s.location,
                              width: 40,
                              height: 40,
                              child: GestureDetector(
                                onTap: () => _onMarkerTap(s),
                                child: _StoreMarker(
                                  store: s,
                                  isSelected: _selectedStore?.id == s.id,
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              ],
            ),

            if (storesAsync.isLoading)
              const Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: _LoadingChip(label: 'Се вчитуваат продавници...'),
                ),
              ),

            if (storesAsync.hasError)
              Positioned(
                top: 12,
                left: 12,
                right: 12,
                child: Center(
                  child: _LoadingChip(
                    label: 'Грешка: ${storesAsync.error.toString().replaceAll('DioException [bad response]:', '').trim()}',
                    icon: Icons.error_outline,
                    color: Colors.red,
                  ),
                ),
              ),

            if (storesAsync.hasValue && storesAsync.value!.isEmpty)
              const Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: _LoadingChip(
                    label: 'Нема продавници во 2km',
                    icon: Icons.store_mall_directory_outlined,
                  ),
                ),
              ),

            if (storesAsync.hasValue && storesAsync.value!.isNotEmpty)
              Positioned(
                top: 12,
                left: 0,
                right: 0,
                child: Center(
                  child: _LoadingChip(
                    label: '${storesAsync.value!.length} продавници во 2km',
                    icon: Icons.store,
                  ),
                ),
              ),

            if (_selectedStore != null)
              Positioned(
                left: 12,
                right: 12,
                bottom: 24,
                child: _StoreCard(
                  store: _selectedStore!,
                  onClose: () => setState(() => _selectedStore = null),
                ),
              ),

            Positioned(
              right: 12,
              bottom: _selectedStore != null ? 160 : 24,
              child: FloatingActionButton.small(
                heroTag: 'recenter',
                backgroundColor: Colors.white,
                onPressed: () => _recenter(location),
                child: const Icon(Icons.my_location,
                    color: Color(0xFF2E7D32)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UserMarker extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF2E7D32),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2E7D32).withValues(alpha: 0.4),
            blurRadius: 8,
            spreadRadius: 2,
          ),
        ],
      ),
      child: const Icon(Icons.person, color: Colors.white, size: 22),
    );
  }
}

class _StoreMarker extends StatelessWidget {
  final Store store;
  final bool isSelected;

  const _StoreMarker({required this.store, required this.isSelected});

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? const Color(0xFF2E7D32) : Colors.blue[700]!;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.4),
            blurRadius: isSelected ? 10 : 4,
            spreadRadius: isSelected ? 2 : 1,
          ),
        ],
      ),
      child: Icon(
        _iconForType(store.type),
        color: Colors.white,
        size: isSelected ? 22 : 18,
      ),
    );
  }

  IconData _iconForType(String type) => switch (type) {
        'supermarket' => Icons.local_grocery_store,
        'convenience' => Icons.store,
        _ => Icons.shopping_basket,
      };
}

class _StoreCard extends StatelessWidget {
  final Store store;
  final VoidCallback onClose;

  const _StoreCard({required this.store, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF2E7D32).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.store,
                      color: Color(0xFF2E7D32), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        _typeLabel(store.type),
                        style: TextStyle(
                            fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: onClose,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            if (store.address != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text(
                    store.address!,
                    style: const TextStyle(fontSize: 13, color: Colors.grey),
                  ),
                ],
              ),
            ],
            if (store.openingHours != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.access_time_outlined,
                      size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      store.openingHours!,
                      style:
                          const TextStyle(fontSize: 13, color: Colors.grey),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _typeLabel(String type) => switch (type) {
        'supermarket' => 'Супермаркет',
        'convenience' => 'Мини маркет',
        'grocery' => 'Прехранбена продавница',
        _ => 'Продавница',
      };
}

class _LoadingChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? color;

  const _LoadingChip({required this.label, this.icon, this.color});

  @override
  Widget build(BuildContext context) {
    final iconColor = color ?? const Color(0xFF2E7D32);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.15),
              blurRadius: 6,
              offset: const Offset(0, 2))
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null)
            Icon(icon, size: 16, color: iconColor)
          else
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFF2E7D32),
              ),
            ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis,
              maxLines: 2,
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  final String message;

  const _LoadingView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: Color(0xFF2E7D32)),
          const SizedBox(height: 16),
          Text(message, style: const TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;

  const _ErrorView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.location_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Не може да се добие локација',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Geolocator.openLocationSettings(),
              icon: const Icon(Icons.settings),
              label: const Text('Отвори поставки'),
              style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF2E7D32)),
            ),
          ],
        ),
      ),
    );
  }
}
