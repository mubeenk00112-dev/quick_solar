import 'package:equatable/equatable.dart';

// Full quotation status lifecycle for vendor-submits-to-client workflow
enum QuotationStatus { pending, accepted, rejected, withdrawn, completed }

extension QuotationStatusExt on QuotationStatus {
  String get displayName {
    switch (this) {
      case QuotationStatus.pending: return 'Pending';
      case QuotationStatus.accepted: return 'Accepted';
      case QuotationStatus.rejected: return 'Rejected';
      case QuotationStatus.withdrawn: return 'Withdrawn';
      case QuotationStatus.completed: return 'Completed';
    }
  }

  String get value => name;

  static QuotationStatus fromString(String val) {
    // Legacy mapping: 'approved' → 'accepted'
    if (val == 'approved') return QuotationStatus.accepted;
    return QuotationStatus.values.firstWhere(
      (e) => e.name == val,
      orElse: () => QuotationStatus.pending,
    );
  }
}

class QuotationItem {
  final String productId;
  final String productName;
  final String productBrand;
  final double unitPrice;
  final int quantity;
  final double totalPrice;

  const QuotationItem({
    required this.productId,
    required this.productName,
    required this.productBrand,
    required this.unitPrice,
    required this.quantity,
    required this.totalPrice,
  });

  factory QuotationItem.fromMap(Map<String, dynamic> map) {
    return QuotationItem(
      productId: map['productId'] ?? '',
      productName: map['productName'] ?? '',
      productBrand: map['productBrand'] ?? '',
      unitPrice: (map['unitPrice'] as num?)?.toDouble() ?? 0,
      quantity: map['quantity'] ?? 1,
      totalPrice: (map['totalPrice'] as num?)?.toDouble() ?? 0,
    );
  }

  Map<String, dynamic> toMap() => {
        'productId': productId,
        'productName': productName,
        'productBrand': productBrand,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'totalPrice': totalPrice,
      };
}

class QuotationEntity extends Equatable {
  final String id;
  final String requestId; // Links to the client's request
  final String clientId;
  final String clientName;
  final String clientEmail;
  final String clientPhone;
  final String vendorId;
  final String vendorName;
  final List<QuotationItem> items;
  final double subtotal;
  final double taxPercent;
  final double taxAmount;
  final double discount;
  final double total;
  final QuotationStatus status;
  final String? notes;
  final String? vendorNotes;
  final String? address;
  final String? city;
  final double? systemSizeKw;
  final DateTime createdAt;
  final DateTime? validUntil;
  final DateTime? updatedAt;

  const QuotationEntity({
    required this.id,
    this.requestId = '',
    required this.clientId,
    required this.clientName,
    required this.clientEmail,
    required this.clientPhone,
    required this.vendorId,
    required this.vendorName,
    required this.items,
    required this.subtotal,
    this.taxPercent = 0,
    required this.taxAmount,
    this.discount = 0,
    required this.total,
    required this.status,
    this.notes,
    this.vendorNotes,
    this.address,
    this.city,
    this.systemSizeKw,
    required this.createdAt,
    this.validUntil,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [id, requestId, clientId, vendorId, total, status];
}
