import 'package:equatable/equatable.dart';

enum ProductCategory { solarPanel, battery, inverter, accessory }

extension ProductCategoryExt on ProductCategory {
  String get displayName {
    switch (this) {
      case ProductCategory.solarPanel: return 'Solar Panel';
      case ProductCategory.battery: return 'Battery';
      case ProductCategory.inverter: return 'Inverter';
      case ProductCategory.accessory: return 'Accessory';
    }
  }

  String get value {
    switch (this) {
      case ProductCategory.solarPanel: return 'solar_panel';
      case ProductCategory.battery: return 'battery';
      case ProductCategory.inverter: return 'inverter';
      case ProductCategory.accessory: return 'accessory';
    }
  }

  static ProductCategory fromString(String val) {
    switch (val) {
      case 'battery': return ProductCategory.battery;
      case 'inverter': return ProductCategory.inverter;
      case 'accessory': return ProductCategory.accessory;
      default: return ProductCategory.solarPanel;
    }
  }
}

class ProductEntity extends Equatable {
  final String id;
  final String vendorId;
  final String vendorName;
  final String name;
  final String brand;
  final ProductCategory category;
  final String description;
  final double price;
  final double? originalPrice;
  final String? imageUrl;
  final List<String> imageUrls;
  final Map<String, dynamic> specifications;
  final double? powerOutput; // Watts (for panels/inverters)
  final double? capacity; // kWh (for batteries)
  final double? efficiency; // % (for panels)
  final String? warranty;
  final bool isAvailable;
  final int stock;
  final double rating;
  final int totalReviews;
  final DateTime createdAt;

  const ProductEntity({
    required this.id,
    required this.vendorId,
    required this.vendorName,
    required this.name,
    required this.brand,
    required this.category,
    required this.description,
    required this.price,
    this.originalPrice,
    this.imageUrl,
    this.imageUrls = const [],
    this.specifications = const {},
    this.powerOutput,
    this.capacity,
    this.efficiency,
    this.warranty,
    this.isAvailable = true,
    this.stock = 0,
    this.rating = 0.0,
    this.totalReviews = 0,
    required this.createdAt,
  });

  bool get hasDiscount =>
      originalPrice != null && originalPrice! > price;

  double get discountPercent =>
      hasDiscount ? ((originalPrice! - price) / originalPrice! * 100) : 0;

  @override
  List<Object?> get props => [id, vendorId, name, brand, category, price];
}
