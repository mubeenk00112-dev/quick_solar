import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../datasources/marketplace_remote_datasource.dart';
import '../models/product_model.dart';
import '../../domain/entities/product_entity.dart';
import '../../../../core/errors/failures.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

// Repository interface
abstract class MarketplaceRepository {
  Future<Either<Failure, List<ProductEntity>>> getProducts({
    ProductCategory? category,
    String? vendorId,
    String? searchQuery,
  });
  Future<Either<Failure, ProductEntity>> getProductById(String id);
  Future<Either<Failure, String>> addProduct(ProductModel product);
  Future<Either<Failure, void>> updateProduct(String id, Map<String, dynamic> data);
  Future<Either<Failure, void>> deleteProduct(String id);
  Future<Either<Failure, String>> uploadProductImage(String productId, String imagePath);
  Stream<List<ProductEntity>> watchProducts({ProductCategory? category, String? vendorId});
}

// Implementation
class MarketplaceRepositoryImpl implements MarketplaceRepository {
  final MarketplaceRemoteDataSource _dataSource;
  MarketplaceRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, List<ProductEntity>>> getProducts({
    ProductCategory? category,
    String? vendorId,
    String? searchQuery,
  }) async {
    try {
      final products = await _dataSource.getProducts(
          category: category, vendorId: vendorId, searchQuery: searchQuery);
      return Right(products);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, ProductEntity>> getProductById(String id) async {
    try {
      return Right(await _dataSource.getProductById(id));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> addProduct(ProductModel product) async {
    try {
      return Right(await _dataSource.addProduct(product));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> updateProduct(
      String id, Map<String, dynamic> data) async {
    try {
      await _dataSource.updateProduct(id, data);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, void>> deleteProduct(String id) async {
    try {
      await _dataSource.deleteProduct(id);
      return const Right(null);
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  @override
  Future<Either<Failure, String>> uploadProductImage(
      String productId, String imagePath) async {
    try {
      return Right(await _dataSource.uploadProductImage(productId, imagePath));
    } catch (e) {
      return Left(StorageFailure(e.toString()));
    }
  }

  @override
  Stream<List<ProductEntity>> watchProducts(
      {ProductCategory? category, String? vendorId}) {
    return _dataSource.watchProducts(category: category, vendorId: vendorId);
  }
}

// Providers
final marketplaceDataSourceProvider =
    Provider<MarketplaceRemoteDataSource>((ref) {
  return MarketplaceRemoteDataSourceImpl(
    firestore: ref.watch(firestoreProvider),
    storage: ref.watch(firebaseStorageProvider),
  );
});

final marketplaceRepositoryProvider =
    Provider<MarketplaceRepository>((ref) {
  return MarketplaceRepositoryImpl(ref.watch(marketplaceDataSourceProvider));
});

// Products stream
final productsProvider = StreamProvider.family<List<ProductEntity>,
    ({ProductCategory? category, String? vendorId})>((ref, params) {
  return ref.watch(marketplaceRepositoryProvider).watchProducts(
        category: params.category,
        vendorId: params.vendorId,
      );
});

// Selected category filter
final selectedCategoryProvider =
    StateProvider<ProductCategory?>((ref) => null);

// Search query
final searchQueryProvider = StateProvider<String>((ref) => '');

// Price sort option
enum PriceSortOption { none, lowToHigh, highToLow }
final priceSortProvider = StateProvider<PriceSortOption>((ref) => PriceSortOption.none);

// Compare list
final compareListProvider =
    StateNotifierProvider<CompareNotifier, List<ProductEntity>>(
        (ref) => CompareNotifier());

class CompareNotifier extends StateNotifier<List<ProductEntity>> {
  CompareNotifier() : super([]);

  void add(ProductEntity product) {
    if (state.length >= 3) return;
    if (state.any((p) => p.id == product.id)) return;
    state = [...state, product];
  }

  void remove(String productId) {
    state = state.where((p) => p.id != productId).toList();
  }

  void clear() => state = [];

  bool contains(String productId) => state.any((p) => p.id == productId);
}
