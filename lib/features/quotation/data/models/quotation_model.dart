import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/quotation_entity.dart';

class QuotationModel extends QuotationEntity {
  const QuotationModel({
    required super.id,
    super.requestId,
    required super.clientId,
    required super.clientName,
    required super.clientEmail,
    required super.clientPhone,
    required super.vendorId,
    required super.vendorName,
    required super.items,
    required super.subtotal,
    super.taxPercent,
    required super.taxAmount,
    super.discount,
    required super.total,
    required super.status,
    super.notes,
    super.vendorNotes,
    super.address,
    super.city,
    super.systemSizeKw,
    required super.createdAt,
    super.validUntil,
    super.updatedAt,
  });

  factory QuotationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return QuotationModel(
      id: doc.id,
      requestId: data['requestId'] ?? '',
      clientId: data['clientId'] ?? '',
      clientName: data['clientName'] ?? '',
      clientEmail: data['clientEmail'] ?? '',
      clientPhone: data['clientPhone'] ?? '',
      vendorId: data['vendorId'] ?? '',
      vendorName: data['vendorName'] ?? '',
      items: (data['items'] as List<dynamic>? ?? [])
          .map((e) => QuotationItem.fromMap(e as Map<String, dynamic>))
          .toList(),
      subtotal: (data['subtotal'] as num?)?.toDouble() ?? 0,
      taxPercent: (data['taxPercent'] as num?)?.toDouble() ?? 0,
      taxAmount: (data['taxAmount'] as num?)?.toDouble() ?? 0,
      discount: (data['discount'] as num?)?.toDouble() ?? 0,
      total: (data['total'] as num?)?.toDouble() ?? 0,
      status: QuotationStatusExt.fromString(data['status'] ?? 'pending'),
      notes: data['notes'],
      vendorNotes: data['vendorNotes'],
      address: data['address'],
      city: data['city'],
      systemSizeKw: (data['systemSizeKw'] as num?)?.toDouble(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      validUntil: (data['validUntil'] as Timestamp?)?.toDate(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'requestId': requestId,
        'clientId': clientId,
        'clientName': clientName,
        'clientEmail': clientEmail,
        'clientPhone': clientPhone,
        'vendorId': vendorId,
        'vendorName': vendorName,
        'items': items.map((e) => e.toMap()).toList(),
        'subtotal': subtotal,
        'taxPercent': taxPercent,
        'taxAmount': taxAmount,
        'discount': discount,
        'total': total,
        'status': status.value,
        'notes': notes,
        'vendorNotes': vendorNotes,
        'address': address,
        'city': city,
        'systemSizeKw': systemSizeKw,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'validUntil': validUntil != null
            ? Timestamp.fromDate(validUntil!)
            : null,
      };
}
