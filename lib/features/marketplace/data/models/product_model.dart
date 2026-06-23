import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/product_entity.dart';

class ProductModel extends ProductEntity {
  const ProductModel({
    required super.id,
    required super.vendorId,
    required super.vendorName,
    required super.name,
    required super.brand,
    required super.category,
    required super.description,
    required super.price,
    super.originalPrice,
    super.imageUrl,
    super.imageUrls,
    super.specifications,
    super.powerOutput,
    super.capacity,
    super.efficiency,
    super.warranty,
    super.isAvailable,
    super.stock,
    super.rating,
    super.totalReviews,
    required super.createdAt,
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      id: doc.id,
      vendorId: data['vendorId'] ?? '',
      vendorName: data['vendorName'] ?? '',
      name: data['name'] ?? '',
      brand: data['brand'] ?? '',
      category: ProductCategoryExt.fromString(data['category'] ?? ''),
      description: data['description'] ?? '',
      price: (data['price'] as num?)?.toDouble() ?? 0,
      originalPrice: (data['originalPrice'] as num?)?.toDouble(),
      imageUrl: data['imageUrl'],
      imageUrls: List<String>.from(data['imageUrls'] ?? []),
      specifications: Map<String, dynamic>.from(data['specifications'] ?? {}),
      powerOutput: (data['powerOutput'] as num?)?.toDouble(),
      capacity: (data['capacity'] as num?)?.toDouble(),
      efficiency: (data['efficiency'] as num?)?.toDouble(),
      warranty: data['warranty'],
      isAvailable: data['isAvailable'] ?? true,
      stock: data['stock'] ?? 0,
      rating: (data['rating'] as num?)?.toDouble() ?? 0.0,
      totalReviews: data['totalReviews'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'vendorId': vendorId,
      'vendorName': vendorName,
      'name': name,
      'brand': brand,
      'category': category.value,
      'description': description,
      'price': price,
      'originalPrice': originalPrice,
      'imageUrl': imageUrl,
      'imageUrls': imageUrls,
      'specifications': specifications,
      'powerOutput': powerOutput,
      'capacity': capacity,
      'efficiency': efficiency,
      'warranty': warranty,
      'isAvailable': isAvailable,
      'stock': stock,
      'rating': rating,
      'totalReviews': totalReviews,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }
}
