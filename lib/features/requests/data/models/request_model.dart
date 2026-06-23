import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/request_entity.dart';

class RequestModel extends RequestEntity {
  const RequestModel({
    required super.id,
    required super.clientId,
    required super.clientName,
    required super.clientPhone,
    super.vendorId,
    super.vendorName,
    required super.type,
    required super.status,
    required super.title,
    required super.description,
    required super.address,
    required super.city,
    super.systemSizeKw,
    super.budget,
    super.preferredDate,
    super.notes,
    super.vendorResponse,
    super.quotationCount,
    required super.createdAt,
    super.updatedAt,
  });

  factory RequestModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return RequestModel(
      id: doc.id,
      clientId: data['clientId'] ?? '',
      clientName: data['clientName'] ?? '',
      clientPhone: data['clientPhone'] ?? '',
      vendorId: data['vendorId'],
      vendorName: data['vendorName'],
      type: RequestTypeExt.fromString(data['type'] ?? 'other'),
      status: RequestStatusExt.fromString(data['status'] ?? 'open'),
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      address: data['address'] ?? '',
      city: data['city'] ?? '',
      systemSizeKw: (data['systemSizeKw'] as num?)?.toDouble(),
      budget: (data['budget'] as num?)?.toDouble(),
      preferredDate: data['preferredDate'],
      notes: data['notes'],
      vendorResponse: data['vendorResponse'],
      quotationCount: (data['quotationCount'] as int?) ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'clientId': clientId,
        'clientName': clientName,
        'clientPhone': clientPhone,
        'vendorId': vendorId,
        'vendorName': vendorName,
        'type': type.value,
        'status': status.value,
        'title': title,
        'description': description,
        'address': address,
        'city': city,
        'systemSizeKw': systemSizeKw,
        'budget': budget,
        'preferredDate': preferredDate,
        'notes': notes,
        'vendorResponse': vendorResponse,
        'quotationCount': quotationCount,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
}
