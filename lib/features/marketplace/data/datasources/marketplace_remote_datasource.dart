import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/product_model.dart';
import '../../domain/entities/product_entity.dart';
import '../../../../core/constants/app_constants.dart';

abstract class MarketplaceRemoteDataSource {
  Future<List<ProductModel>> getProducts({
    ProductCategory? category,
    String? vendorId,
    String? searchQuery,
  });
  Future<ProductModel> getProductById(String id);
  Future<String> addProduct(ProductModel product);
  Future<void> updateProduct(String id, Map<String, dynamic> data);
  Future<void> deleteProduct(String id);
  Future<String> uploadProductImage(String productId, String imagePath);
  Stream<List<ProductModel>> watchProducts({
    ProductCategory? category,
    String? vendorId,
  });
}

class MarketplaceRemoteDataSourceImpl implements MarketplaceRemoteDataSource {
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  MarketplaceRemoteDataSourceImpl({
    required FirebaseFirestore firestore,
    required FirebaseStorage storage,
  }) : _firestore = firestore,
       _storage = storage;

  CollectionReference get _products =>
      _firestore.collection(AppConstants.productsCollection);

  @override
  Future<List<ProductModel>> getProducts({
    ProductCategory? category,
    String? vendorId,
    String? searchQuery,
  }) async {
    Query query = _products.where('isAvailable', isEqualTo: true);

    if (category != null) {
      query = query.where('category', isEqualTo: category.value);
    }
    if (vendorId != null) {
      query = query.where('vendorId', isEqualTo: vendorId);
    }

    final snapshot = await query.orderBy('createdAt', descending: true).get();

    var products =
        snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();

    if (searchQuery != null && searchQuery.isNotEmpty) {
      final q = searchQuery.toLowerCase();
      products =
          products
              .where(
                (p) =>
                    p.name.toLowerCase().contains(q) ||
                    p.brand.toLowerCase().contains(q) ||
                    p.description.toLowerCase().contains(q),
              )
              .toList();
    }

    return products;
  }

  @override
  Future<ProductModel> getProductById(String id) async {
    final doc = await _products.doc(id).get();
    if (!doc.exists) throw Exception('Product not found');
    return ProductModel.fromFirestore(doc);
  }

  @override
  Future<String> addProduct(ProductModel product) async {
    final ref = await _products.add(product.toFirestore());
    return ref.id;
  }

  @override
  Future<void> updateProduct(String id, Map<String, dynamic> data) async {
    await _products.doc(id).update(data);
  }

  @override
  Future<void> deleteProduct(String id) async {
    await _products.doc(id).delete();
  }

  @override
  Future<String> uploadProductImage(String productId, String imagePath) async {
    if (AppConstants.cloudinaryCloudName == 'YOUR_CLOUD_NAME') {
      throw Exception(
        'Cloudinary Cloud Name is not configured. Please add it to app_constants.dart',
      );
    }

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/${AppConstants.cloudinaryCloudName}/image/upload',
    );
    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = AppConstants.cloudinaryUploadPreset;

    if (kIsWeb) {
      final bytes = await http.readBytes(Uri.parse(imagePath));
      request.files.add(
        http.MultipartFile.fromBytes('file', bytes, filename: 'upload.jpg'),
      );
    } else {
      request.files.add(await http.MultipartFile.fromPath('file', imagePath));
    }

    final response = await request.send();
    final responseData = await response.stream.toBytes();
    final responseString = String.fromCharCodes(responseData);
    final jsonMap = json.decode(responseString);

    if (response.statusCode == 200) {
      return jsonMap['secure_url'];
    } else {
      throw Exception(
        jsonMap['error']?['message'] ?? 'Failed to upload image to Cloudinary',
      );
    }
  }

  @override
  Stream<List<ProductModel>> watchProducts({
    ProductCategory? category,
    String? vendorId,
  }) {
    Query query = _products.where('isAvailable', isEqualTo: true);
    if (category != null) {
      query = query.where('category', isEqualTo: category.value);
    }
    if (vendorId != null) {
      query = query.where('vendorId', isEqualTo: vendorId);
    }
    return query
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((doc) => ProductModel.fromFirestore(doc)).toList(),
        );
  }
}
