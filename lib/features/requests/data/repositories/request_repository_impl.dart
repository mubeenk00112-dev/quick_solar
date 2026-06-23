import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/request_model.dart';
import '../../domain/entities/request_entity.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

// Datasource
class RequestRemoteDataSource {
  final FirebaseFirestore _firestore;
  RequestRemoteDataSource(this._firestore);

  CollectionReference get _col =>
      _firestore.collection(AppConstants.requestsCollection);

  /// Client's own requests only (data isolation)
  Stream<List<RequestModel>> watchClientRequests(String clientId) {
    return _col
        .where('clientId', isEqualTo: clientId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  /// ALL open/quoted requests visible to vendors (marketplace requests)
  Stream<List<RequestModel>> watchAllOpenRequests() {
    return _col
        .where('status', whereIn: [
          RequestStatus.open.value,
          RequestStatus.quoted.value,
        ])
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  /// Requests where a vendor has an accepted quotation (in progress)
  Stream<List<RequestModel>> watchVendorInProgressRequests(String vendorId) {
    return _col
        .where('vendorId', isEqualTo: vendorId)
        .where('status', isEqualTo: RequestStatus.inProgress.value)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((s) => s.docs.map((d) => RequestModel.fromFirestore(d)).toList());
  }

  Future<RequestModel> getById(String id) async {
    final doc = await _col.doc(id).get();
    if (!doc.exists) throw Exception('Request not found');
    return RequestModel.fromFirestore(doc);
  }

  Future<String> create(RequestModel request) async {
    final ref = await _col.add(request.toFirestore());
    return ref.id;
  }

  Future<void> updateStatus(String id, RequestStatus status,
      {String? vendorId, String? vendorName, String? vendorResponse}) async {
    final data = <String, dynamic>{
      'status': status.value,
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (vendorId != null) data['vendorId'] = vendorId;
    if (vendorName != null) data['vendorName'] = vendorName;
    if (vendorResponse != null) data['vendorResponse'] = vendorResponse;
    await _col.doc(id).update(data);
  }

  Future<void> cancel(String id) async {
    await _col.doc(id).update({
      'status': RequestStatus.cancelled.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> markResolved(String id) async {
    await _col.doc(id).update({
      'status': RequestStatus.resolved.value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

// Repository interface
abstract class RequestRepository {
  Stream<List<RequestEntity>> watchClientRequests(String clientId);
  Stream<List<RequestEntity>> watchAllOpenRequests();
  Stream<List<RequestEntity>> watchVendorInProgressRequests(String vendorId);
  Future<Either<Failure, RequestEntity>> getById(String id);
  Future<Either<Failure, String>> create(RequestModel request);
  Future<Either<Failure, void>> updateStatus(String id, RequestStatus status,
      {String? vendorId, String? vendorName, String? vendorResponse});
  Future<Either<Failure, void>> cancel(String id);
  Future<Either<Failure, void>> markResolved(String id);
}

// Implementation
class RequestRepositoryImpl implements RequestRepository {
  final RequestRemoteDataSource _ds;
  RequestRepositoryImpl(this._ds);

  @override
  Stream<List<RequestEntity>> watchClientRequests(String clientId) =>
      _ds.watchClientRequests(clientId);

  @override
  Stream<List<RequestEntity>> watchAllOpenRequests() =>
      _ds.watchAllOpenRequests();

  @override
  Stream<List<RequestEntity>> watchVendorInProgressRequests(String vendorId) =>
      _ds.watchVendorInProgressRequests(vendorId);

  @override
  Future<Either<Failure, RequestEntity>> getById(String id) async {
    try {
      return Right(await _ds.getById(id));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> create(RequestModel request) async {
    try {
      return Right(await _ds.create(request));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateStatus(String id, RequestStatus status,
      {String? vendorId, String? vendorName, String? vendorResponse}) async {
    try {
      await _ds.updateStatus(id, status,
          vendorId: vendorId,
          vendorName: vendorName,
          vendorResponse: vendorResponse);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> cancel(String id) async {
    try {
      await _ds.cancel(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> markResolved(String id) async {
    try {
      await _ds.markResolved(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }
}

// Providers
final requestDataSourceProvider = Provider<RequestRemoteDataSource>((ref) {
  return RequestRemoteDataSource(ref.watch(firestoreProvider));
});

final requestRepositoryProvider = Provider<RequestRepository>((ref) {
  return RequestRepositoryImpl(ref.watch(requestDataSourceProvider));
});

// Client sees only their own requests (data isolation enforced at query level)
final clientRequestsProvider =
    StreamProvider.family<List<RequestEntity>, String>((ref, clientId) {
  return ref.watch(requestRepositoryProvider).watchClientRequests(clientId);
});

// Vendors see all open/quoted requests in marketplace
final openRequestsProvider = StreamProvider<List<RequestEntity>>((ref) {
  return ref.watch(requestRepositoryProvider).watchAllOpenRequests();
});

// Vendor sees requests they are working on (accepted quotation)
final vendorInProgressProvider =
    StreamProvider.family<List<RequestEntity>, String>((ref, vendorId) {
  return ref.watch(requestRepositoryProvider).watchVendorInProgressRequests(vendorId);
});

// Single request detail
final requestDetailProvider =
    FutureProvider.family<RequestEntity, String>((ref, id) async {
  final result = await ref.watch(requestRepositoryProvider).getById(id);
  return result.fold((f) => throw f.message, (r) => r);
});
