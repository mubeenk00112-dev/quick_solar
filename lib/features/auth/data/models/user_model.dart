import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/user_entity.dart';

class UserModel extends UserEntity {
  const UserModel({
    required super.uid,
    required super.email,
    required super.fullName,
    required super.phone,
    required super.role,
    super.photoUrl,
    super.address,
    super.city,
    super.businessName,
    super.businessDescription,
    super.rating,
    super.totalReviews,
    super.experience,
    super.servicesOffered,
    super.isVerified,
    required super.createdAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists || doc.data() == null) {
      throw Exception('Document does not exist or data is null');
    }
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      email: data['email'] ?? '',
      fullName: data['fullName'] ?? '',
      phone: data['phone'] ?? '',
      role: data['role'] == 'vendor' 
          ? UserRole.vendor 
          : (data['role'] == 'serviceProvider' || data['role'] == 'service_provider')
              ? UserRole.serviceProvider 
              : UserRole.client,
      photoUrl: data['photoUrl'],
      address: data['address'],
      city: data['city'],
      businessName: data['businessName'],
      businessDescription: data['businessDescription'],
      rating: (data['rating'] as num?)?.toDouble(),
      totalReviews: data['totalReviews'] as int?,
      experience: data['experience'],
      servicesOffered: (data['servicesOffered'] as List<dynamic>?)?.map((e) => e.toString()).toList(),
      isVerified: data['isVerified'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'email': email,
      'fullName': fullName,
      'phone': phone,
      'role': role == UserRole.vendor 
          ? 'vendor' 
          : role == UserRole.serviceProvider 
              ? 'serviceProvider' 
              : 'client',
      'photoUrl': photoUrl,
      'address': address,
      'city': city,
      'businessName': businessName,
      'businessDescription': businessDescription,
      'rating': rating,
      'totalReviews': totalReviews,
      'experience': experience,
      'servicesOffered': servicesOffered,
      'isVerified': isVerified,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory UserModel.fromEntity(UserEntity entity) {
    return UserModel(
      uid: entity.uid,
      email: entity.email,
      fullName: entity.fullName,
      phone: entity.phone,
      role: entity.role,
      photoUrl: entity.photoUrl,
      address: entity.address,
      city: entity.city,
      businessName: entity.businessName,
      businessDescription: entity.businessDescription,
      rating: entity.rating,
      totalReviews: entity.totalReviews,
      experience: entity.experience,
      servicesOffered: entity.servicesOffered,
      isVerified: entity.isVerified,
      createdAt: entity.createdAt,
    );
  }
}
