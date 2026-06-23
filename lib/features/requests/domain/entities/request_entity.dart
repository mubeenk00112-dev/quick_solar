import 'package:flutter/material.dart';
import 'package:equatable/equatable.dart';

// Updated statuses to support full quotation workflow
enum RequestStatus { open, quoted, inProgress, resolved, cancelled }

extension RequestStatusExt on RequestStatus {
  String get displayName {
    switch (this) {
      case RequestStatus.open: return 'Open';
      case RequestStatus.quoted: return 'Quoted';
      case RequestStatus.inProgress: return 'In Progress';
      case RequestStatus.resolved: return 'Resolved';
      case RequestStatus.cancelled: return 'Cancelled';
    }
  }

  Color get statusColor {
    switch (this) {
      case RequestStatus.open: return const Color(0xFF2E86C1);
      case RequestStatus.quoted: return const Color(0xFFF5A623);
      case RequestStatus.inProgress: return const Color(0xFFE8590C);
      case RequestStatus.resolved: return const Color(0xFF099268);
      case RequestStatus.cancelled: return const Color(0xFFE03131);
    }
  }

  String get value => name;

  static RequestStatus fromString(String val) {
    return RequestStatus.values.firstWhere(
      (e) => e.name == val,
      orElse: () => RequestStatus.open,
    );
  }
}

enum RequestType { installation, maintenance, inspection, consultation, other }

extension RequestTypeExt on RequestType {
  String get displayName {
    switch (this) {
      case RequestType.installation: return 'Installation';
      case RequestType.maintenance: return 'Maintenance';
      case RequestType.inspection: return 'Inspection';
      case RequestType.consultation: return 'Consultation';
      case RequestType.other: return 'Other';
    }
  }

  String get value => name;

  static RequestType fromString(String val) {
    return RequestType.values.firstWhere(
      (e) => e.name == val,
      orElse: () => RequestType.other,
    );
  }
}

class RequestEntity extends Equatable {
  final String id;
  final String clientId;
  final String clientName;
  final String clientPhone;
  final String? vendorId;
  final String? vendorName;
  final RequestType type;
  final RequestStatus status;
  final String title;
  final String description;
  final String address;
  final String city;
  final double? systemSizeKw;
  final double? budget;
  final String? preferredDate;
  final String? notes;
  final String? vendorResponse;
  final int quotationCount;
  final DateTime createdAt;
  final DateTime? updatedAt;

  const RequestEntity({
    required this.id,
    required this.clientId,
    required this.clientName,
    required this.clientPhone,
    this.vendorId,
    this.vendorName,
    required this.type,
    required this.status,
    required this.title,
    required this.description,
    required this.address,
    required this.city,
    this.systemSizeKw,
    this.budget,
    this.preferredDate,
    this.notes,
    this.vendorResponse,
    this.quotationCount = 0,
    required this.createdAt,
    this.updatedAt,
  });

  @override
  List<Object?> get props => [id, clientId, vendorId, status, type];
}
