import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/auth/data/models/user_model.dart';
import '../../../../features/auth/domain/entities/user_entity.dart';

final serviceProvidersProvider = StreamProvider<List<UserEntity>>((ref) {
  return FirebaseFirestore.instance
      .collection('users')
      .where('role', whereIn: ['serviceProvider', 'service_provider'])
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) => UserModel.fromFirestore(doc)).toList();
  });
});

final updateServiceProviderProfileProvider = FutureProvider.family<void, Map<String, dynamic>>((ref, data) async {
  final uid = data['uid'] as String;
  final updates = data['updates'] as Map<String, dynamic>;
  await FirebaseFirestore.instance.collection('users').doc(uid).update(updates);
});
