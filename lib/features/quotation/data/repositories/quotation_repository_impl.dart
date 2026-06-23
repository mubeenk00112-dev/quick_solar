import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/quotation_model.dart';
import '../../domain/entities/quotation_entity.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../requests/domain/entities/request_entity.dart';

// Datasource
class QuotationRemoteDataSource {
  final FirebaseFirestore _firestore;
  QuotationRemoteDataSource(this._firestore);

  CollectionReference get _col =>
      _firestore.collection(AppConstants.quotationsCollection);

  /// Client sees their quotations from all vendors
  Stream<List<QuotationModel>> watchClientQuotations(String clientId) {
    return _col
        .where('clientId', isEqualTo: clientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) =>
            s.docs.map((d) => QuotationModel.fromFirestore(d)).toList());
  }

  /// Vendor sees all quotations they submitted
  Stream<List<QuotationModel>> watchVendorQuotations(String vendorId) {
    return _col
        .where('vendorId', isEqualTo: vendorId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) =>
            s.docs.map((d) => QuotationModel.fromFirestore(d)).toList());
  }

  /// Vendor sees quotations for a specific request
  Stream<List<QuotationModel>> watchQuotationsForRequest(String requestId) {
    return _col
        .where('requestId', isEqualTo: requestId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) =>
            s.docs.map((d) => QuotationModel.fromFirestore(d)).toList());
  }

  Future<QuotationModel> getById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) throw Exception('Quotation not found');
    return QuotationModel.fromFirestore(doc);
  }

  Future<String> create(QuotationModel quotation) async {
    final ref = await _col.add(quotation.toFirestore());
    // Increment quotation count on the request
    if (quotation.requestId.isNotEmpty) {
      await _firestore
          .collection(AppConstants.requestsCollection)
          .doc(quotation.requestId)
          .update({
        'quotationCount': FieldValue.increment(1),
        'status': RequestStatus.quoted.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    return ref.id;
  }

  Future<void> updateStatus(String id, QuotationStatus status) async {
    await _col.doc(id).update({
      'status': status.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  /// When a client accepts a quotation, reject all others for the same request
  Future<void> acceptQuotation(String quotationId, String requestId) async {
    final batch = _firestore.batch();
    
    // Update this quotation to accepted
    batch.update(_col.doc(quotationId), {
      'status': QuotationStatus.accepted.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // Reject all other quotations for this request
    if (requestId.isNotEmpty) {
      final others = await _col
          .where('requestId', isEqualTo: requestId)
          .where(FieldPath.documentId, isNotEqualTo: quotationId)
          .where('status', isEqualTo: QuotationStatus.pending.value)
          .get();
      
      for (final doc in others.docs) {
        batch.update(doc.reference, {
          'status': QuotationStatus.rejected.value,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // Update request status to inProgress
      batch.update(
        _firestore.collection(AppConstants.requestsCollection).doc(requestId),
        {
          'status': RequestStatus.inProgress.value,
          'updatedAt': FieldValue.serverTimestamp(),
        },
      );
    }

    await batch.commit();
  }

  Future<void> delete(String id) => _col.doc(id).delete();

  Future<void> withdraw(String id) async {
    await _col.doc(id).update({
      'status': QuotationStatus.withdrawn.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

// Repository interface
abstract class QuotationRepository {
  Stream<List<QuotationEntity>> watchClientQuotations(String clientId);
  Stream<List<QuotationEntity>> watchVendorQuotations(String vendorId);
  Stream<List<QuotationEntity>> watchQuotationsForRequest(String requestId);
  Future<Either<Failure, QuotationEntity>> getById(String id);
  Future<Either<Failure, String>> create(QuotationModel quotation);
  Future<Either<Failure, void>> updateStatus(String id, QuotationStatus status);
  Future<Either<Failure, void>> acceptQuotation(String quotationId, String requestId);
  Future<Either<Failure, void>> withdraw(String id);
  Future<Either<Failure, void>> delete(String id);
}

class QuotationRepositoryImpl implements QuotationRepository {
  final QuotationRemoteDataSource _ds;
  QuotationRepositoryImpl(this._ds);

  @override
  Stream<List<QuotationEntity>> watchClientQuotations(String clientId) =>
      _ds.watchClientQuotations(clientId);

  @override
  Stream<List<QuotationEntity>> watchVendorQuotations(String vendorId) =>
      _ds.watchVendorQuotations(vendorId);

  @override
  Stream<List<QuotationEntity>> watchQuotationsForRequest(String requestId) =>
      _ds.watchQuotationsForRequest(requestId);

  @override
  Future<Either<Failure, QuotationEntity>> getById(String id) async {
    try {
      return Right(await _ds.getById(id));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> create(QuotationModel quotation) async {
    try {
      return Right(await _ds.create(quotation));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateStatus(
      String id, QuotationStatus status) async {
    try {
      await _ds.updateStatus(id, status);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> acceptQuotation(
      String quotationId, String requestId) async {
    try {
      await _ds.acceptQuotation(quotationId, requestId);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> withdraw(String id) async {
    try {
      await _ds.withdraw(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> delete(String id) async {
    try {
      await _ds.delete(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

// Providers
final quotationDataSourceProvider = Provider<QuotationRemoteDataSource>((ref) {
  return QuotationRemoteDataSource(ref.watch(firestoreProvider));
});

final quotationRepositoryProvider = Provider<QuotationRepository>((ref) {
  return QuotationRepositoryImpl(ref.watch(quotationDataSourceProvider));
});

final clientQuotationsProvider =
    StreamProvider.family<List<QuotationEntity>, String>((ref, clientId) {
  return ref.watch(quotationRepositoryProvider).watchClientQuotations(clientId);
});

final vendorQuotationsProvider =
    StreamProvider.family<List<QuotationEntity>, String>((ref, vendorId) {
  return ref.watch(quotationRepositoryProvider).watchVendorQuotations(vendorId);
});

final requestQuotationsProvider =
    StreamProvider.family<List<QuotationEntity>, String>((ref, requestId) {
  return ref.watch(quotationRepositoryProvider).watchQuotationsForRequest(requestId);
});


