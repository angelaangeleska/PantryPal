import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/pantry_repository.dart';
import '../models/pantry_item.dart';

final pantryRepositoryProvider = Provider<PantryRepository>((ref) {
  return PantryRepository();
});

final pantryItemsProvider =
    StreamProvider.family<List<PantryItem>, String>((ref, userId) {
  return ref.watch(pantryRepositoryProvider).watchItems(userId);
});
