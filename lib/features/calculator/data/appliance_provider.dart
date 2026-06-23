import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_constants.dart';
import '../../auth/presentation/providers/auth_provider.dart';

// ── Appliance Model ──────────────────────────────────────────────────────────
class ApplianceItem {
  final String id;
  final String name;
  double watts;
  double hoursPerDay;
  int quantity;

  ApplianceItem({
    this.id = '',
    required this.name,
    required this.watts,
    required this.hoursPerDay,
    this.quantity = 1,
  });

  double get dailyWh => watts * hoursPerDay * quantity;

  factory ApplianceItem.fromFirestore(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return ApplianceItem(
      id: doc.id,
      name: d['name'] ?? '',
      watts: (d['watts'] as num?)?.toDouble() ?? 0,
      hoursPerDay: (d['hoursPerDay'] as num?)?.toDouble() ?? 0,
      quantity: (d['quantity'] as int?) ?? 1,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'watts': watts,
    'hoursPerDay': hoursPerDay,
    'quantity': quantity,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

// ── Provider: user-scoped appliances from Firestore ─────────────────────────
final userAppliancesProvider = StreamProvider<List<ApplianceItem>>((ref) {
  final userAsync = ref.watch(authStateProvider);
  final uid = userAsync.valueOrNull?.uid;
  if (uid == null) return Stream.value([]);
  return FirebaseFirestore.instance
      .collection(AppConstants.usersCollection)
      .doc(uid)
      .collection('appliances')
      .orderBy('updatedAt', descending: false)
      .snapshots()
      .map((s) => s.docs.map(ApplianceItem.fromFirestore).toList());
});

// ── Notifier for CRUD ────────────────────────────────────────────────────────
class ApplianceNotifier extends StateNotifier<AsyncValue<void>> {
  final String uid;
  ApplianceNotifier(this.uid) : super(const AsyncValue.data(null));

  CollectionReference get _col => FirebaseFirestore.instance
      .collection(AppConstants.usersCollection)
      .doc(uid)
      .collection('appliances');

  Future<void> add(ApplianceItem item) async {
    state = const AsyncValue.loading();
    try {
      await _col.add(
        item.toFirestore()..['createdAt'] = FieldValue.serverTimestamp(),
      );
      state = const AsyncValue.data(null);
    } catch (e) {
      state = AsyncValue.error(e, StackTrace.current);
    }
  }

  Future<void> update(String id, ApplianceItem item) async {
    await _col.doc(id).update(item.toFirestore());
  }

  Future<void> remove(String id) async {
    await _col.doc(id).delete();
  }

  Future<void> clearAll() async {
    final snap = await _col.get();
    final batch = FirebaseFirestore.instance.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}

final applianceNotifierProvider =
    StateNotifierProvider<ApplianceNotifier, AsyncValue<void>>((ref) {
      final uid = ref.watch(authStateProvider).valueOrNull?.uid ?? '';
      return ApplianceNotifier(uid);
    });
