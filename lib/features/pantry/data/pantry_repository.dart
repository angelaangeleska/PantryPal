  import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/pantry_item.dart';

class PantryRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  CollectionReference _userPantry(String userId) =>
      _firestore.collection('users').doc(userId).collection('pantry');

  Stream<List<PantryItem>> watchItems(String userId) {
    return _userPantry(userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PantryItem.fromFirestore(doc))
            .toList());
  }

  Future<List<PantryItem>> getItems(String userId) async {
    final snapshot = await _userPantry(userId)
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map((doc) => PantryItem.fromFirestore(doc)).toList();
  }

  Future<void> addItem(PantryItem item) async {
    final id = item.id.isEmpty ? _uuid.v4() : item.id;
    await _userPantry(item.userId).doc(id).set(item.toFirestore());
  }

  Future<void> updateItem(PantryItem item) async {
    await _userPantry(item.userId).doc(item.id).update(item.toFirestore());
  }

  Future<void> deleteItem({required String userId, required String itemId}) async {
    await _userPantry(userId).doc(itemId).delete();
  }
}
