import 'package:equatable/equatable.dart';

enum UserRole { client, vendor, serviceProvider }

class UserEntity extends Equatable {
  final String uid;
  final String email;
  final String fullName;
  final String phone;
  final UserRole role;
  final String? photoUrl;
  final String? address;
  final String? city;
  final String? businessName; // For vendors
  final String? businessDescription; // For vendors
  final double? rating; // For vendors and service providers
  final int? totalReviews; // For vendors and service providers
  final String? experience; // For service providers
  final List<String>? servicesOffered; // For service providers
  final bool isVerified;
  final DateTime createdAt;

  const UserEntity({
    required this.uid,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.role,
    this.photoUrl,
    this.address,
    this.city,
    this.businessName,
    this.businessDescription,
    this.rating,
    this.totalReviews,
    this.experience,
    this.servicesOffered,
    this.isVerified = false,
    required this.createdAt,
  });

  bool get isVendor => role == UserRole.vendor;
  bool get isClient => role == UserRole.client;
  bool get isServiceProvider => role == UserRole.serviceProvider;

  UserEntity copyWith({
    String? fullName,
    String? phone,
    String? photoUrl,
    String? address,
    String? city,
    String? businessName,
    String? businessDescription,
    double? rating,
    int? totalReviews,
    String? experience,
    List<String>? servicesOffered,
    bool? isVerified,
  }) {
    return UserEntity(
      uid: uid,
      email: email,
      fullName: fullName ?? this.fullName,
      phone: phone ?? this.phone,
      role: role,
      photoUrl: photoUrl ?? this.photoUrl,
      address: address ?? this.address,
      city: city ?? this.city,
      businessName: businessName ?? this.businessName,
      businessDescription: businessDescription ?? this.businessDescription,
      rating: rating ?? this.rating,
      totalReviews: totalReviews ?? this.totalReviews,
      experience: experience ?? this.experience,
      servicesOffered: servicesOffered ?? this.servicesOffered,
      isVerified: isVerified ?? this.isVerified,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props => [
        uid, email, fullName, phone, role, photoUrl, address,
        city, businessName, businessDescription, rating, totalReviews,
        experience, servicesOffered, isVerified, createdAt,
      ];
}
