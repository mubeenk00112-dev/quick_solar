import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/marketplace_repository_impl.dart';
import '../../domain/entities/product_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/constants/app_theme.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../auth/data/models/user_model.dart';

final vendorProfileProvider = StreamProvider.family<UserEntity, String>((ref, uid) {
  return FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((doc) => UserModel.fromFirestore(doc));
});

final productDetailProvider = FutureProvider.family<ProductEntity, String>((
  ref,
  id,
) async {
  final repo = ref.watch(marketplaceRepositoryProvider);
  final result = await repo.getProductById(id);
  return result.fold((f) => throw f.message, (p) => p);
});

class ProductDetailPage extends ConsumerWidget {
  final String productId;
  const ProductDetailPage({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productDetailProvider(productId));
    final user = ref.watch(currentUserProvider).valueOrNull;
    final isVendor = user?.role == UserRole.vendor;
    final compareList = ref.watch(compareListProvider);

    return Scaffold(
      body: productAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (e, _) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline, size: 48, color: Colors.red),
                  const SizedBox(height: 8),
                  Text(e.toString()),
                  TextButton(
                    onPressed:
                        () => ref.refresh(productDetailProvider(productId)),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
        data:
            (product) => CustomScrollView(
              slivers: [
                SliverAppBar(
                  expandedHeight: 280,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    background:
                        product.imageUrl != null
                            ? CachedNetworkImage(
                              imageUrl: product.imageUrl!,
                              fit: BoxFit.cover,
                              placeholder:
                                  (_, __) => Container(
                                    color: Colors.grey.shade100,
                                    child: const Icon(
                                      Icons.image_outlined,
                                      size: 64,
                                      color: Colors.grey,
                                    ),
                                  ),
                            )
                            : Container(
                              color: AppTheme.primaryColor.withOpacity(0.1),
                              child: Icon(
                                _categoryIcon(product.category),
                                size: 96,
                                color: AppTheme.primaryColor.withOpacity(0.3),
                              ),
                            ),
                  ),
                  actions: [
                    if (isVendor && product.vendorId == user?.uid)
                      IconButton(
                        icon: const Icon(Icons.edit),
                        onPressed:
                            () =>
                                context.push('/marketplace/edit/${product.id}'),
                      ),
                    IconButton(
                      icon: Icon(
                        compareList.any((p) => p.id == product.id)
                            ? Icons.compare_arrows
                            : Icons.compare_arrows_outlined,
                        color:
                            compareList.any((p) => p.id == product.id)
                                ? AppTheme.primaryColor
                                : null,
                      ),
                      onPressed: () {
                        final isInCompare = compareList.any(
                          (p) => p.id == product.id,
                        );
                        if (isInCompare) {
                          ref
                              .read(compareListProvider.notifier)
                              .remove(product.id);
                        } else {
                          ref.read(compareListProvider.notifier).add(product);
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              isInCompare
                                  ? 'Removed from compare'
                                  : 'Added to compare',
                            ),
                            duration: const Duration(seconds: 1),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryColor.withOpacity(
                                        0.1,
                                      ),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      product.category.displayName,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.primaryColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    product.brand,
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    product.name,
                                    style:
                                        Theme.of(
                                          context,
                                        ).textTheme.headlineSmall,
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (product.hasDiscount) ...[
                                  Text(
                                    'PKR ${_fmt(product.originalPrice!)}',
                                    style: TextStyle(
                                      color: Colors.grey.shade400,
                                      fontSize: 13,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.shade50,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '-${product.discountPercent.toStringAsFixed(0)}%',
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                                Text(
                                  'PKR ${_fmt(product.price)}',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.secondaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Rating
                        if (product.rating > 0)
                          Row(
                            children: [
                              ...List.generate(
                                5,
                                (i) => Icon(
                                  i < product.rating.floor()
                                      ? Icons.star
                                      : (i < product.rating
                                          ? Icons.star_half
                                          : Icons.star_outline),
                                  color: Colors.amber,
                                  size: 18,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(product.rating.toStringAsFixed(1)),
                              Text(
                                '  (${product.totalReviews} reviews)',
                                style: TextStyle(color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                        const SizedBox(height: 16),

                        // Vendor Details
                        Text(
                          'Vendor Details',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        _VendorDetailsCard(vendorId: product.vendorId),
                        const SizedBox(height: 16),

                        // Key specs
                        if (product.powerOutput != null ||
                            product.capacity != null ||
                            product.efficiency != null ||
                            product.warranty != null) ...[
                          Text(
                            'Key Specifications',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              if (product.powerOutput != null)
                                _SpecBadge(
                                  icon: Icons.bolt,
                                  label: 'Power',
                                  value:
                                      '${product.powerOutput!.toStringAsFixed(0)}W',
                                  color: Colors.orange,
                                ),
                              if (product.capacity != null)
                                _SpecBadge(
                                  icon: Icons.battery_charging_full,
                                  label: 'Capacity',
                                  value:
                                      '${product.capacity!.toStringAsFixed(1)} kWh',
                                  color: Colors.green,
                                ),
                              if (product.efficiency != null)
                                _SpecBadge(
                                  icon: Icons.percent,
                                  label: 'Efficiency',
                                  value:
                                      '${product.efficiency!.toStringAsFixed(1)}%',
                                  color: Colors.blue,
                                ),
                              if (product.warranty != null)
                                _SpecBadge(
                                  icon: Icons.shield_outlined,
                                  label: 'Warranty',
                                  value: product.warranty!,
                                  color: Colors.purple,
                                ),
                            ],
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Description
                        Text(
                          'Description',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          product.description,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Market Price Guide
                        Text(
                          'Market Price Guide',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.primaryColor.withOpacity(0.1)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.insights, size: 18, color: AppTheme.primaryColor),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Estimated Market Value',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              _PriceGuideRow(label: 'Low Range', value: product.price * 0.85, color: AppTheme.leafGreen),
                              const SizedBox(height: 8),
                              _PriceGuideRow(label: 'Average Price', value: product.price * 1.05, color: AppTheme.goldenYellow, isCurrent: true),
                              const SizedBox(height: 8),
                              _PriceGuideRow(label: 'Premium Range', value: product.price * 1.25, color: AppTheme.energyOrange),
                              const SizedBox(height: 12),
                              const Text('These are estimated market prices for similar products. Prices vary based on brand and specifications.', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Additional specs from map
                        if (product.specifications.isNotEmpty) ...[
                          Text(
                            'Technical Specifications',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 10),
                          Card(
                            child: Column(
                              children:
                                  product.specifications.entries
                                      .toList()
                                      .asMap()
                                      .entries
                                      .map((entry) {
                                        final isLast =
                                            entry.key ==
                                            product.specifications.length - 1;
                                        final spec = entry.value;
                                        return Column(
                                          children: [
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 16,
                                                    vertical: 12,
                                                  ),
                                              child: Row(
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Text(
                                                    spec.key,
                                                    style: TextStyle(
                                                      color:
                                                          Colors.grey.shade600,
                                                    ),
                                                  ),
                                                  Text(
                                                    spec.value.toString(),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (!isLast)
                                              const Divider(height: 1),
                                          ],
                                        );
                                      })
                                      .toList(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 100),
                      ],
                    ),
                  ),
                ),
              ],
            ),
      ),
      bottomNavigationBar: productAsync.maybeWhen(
        data:
            (product) => Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ref.read(compareListProvider.notifier).add(product);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Added to compare'),
                            duration: Duration(seconds: 1),
                          ),
                        );
                      },
                      icon: const Icon(Icons.compare_arrows, size: 18),
                      label: const Text('Compare'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: () => context.push('/quotations/create'),
                      icon: const Icon(Icons.receipt_long, size: 18),
                      label: const Text('Request Quote'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        orElse: () => const SizedBox.shrink(),
      ),
    );
  }

  IconData _categoryIcon(ProductCategory cat) {
    switch (cat) {
      case ProductCategory.solarPanel:
        return Icons.solar_power;
      case ProductCategory.battery:
        return Icons.battery_charging_full;
      case ProductCategory.inverter:
        return Icons.electrical_services;
      case ProductCategory.accessory:
        return Icons.settings;
    }
  }

  String _fmt(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }
}

class _SpecBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _SpecBadge({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 10, color: color.withOpacity(0.7)),
              ),
              Text(
                value,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceGuideRow extends StatelessWidget {
  final String label;
  final double value;
  final Color color;
  final bool isCurrent;

  const _PriceGuideRow({
    required this.label,
    required this.value,
    required this.color,
    this.isCurrent = false,
  });

  String _fmt(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(label, style: TextStyle(fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal)),
          ],
        ),
        Text('~ PKR ${_fmt(value)}', style: TextStyle(fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal, color: isCurrent ? color : Colors.black87)),
      ],
    );
  }
}

class _VendorDetailsCard extends ConsumerWidget {
  final String vendorId;
  const _VendorDetailsCard({required this.vendorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vendorAsync = ref.watch(vendorProfileProvider(vendorId));

    return vendorAsync.when(
      loading: () => const Center(child: Padding(padding: EdgeInsets.all(16.0), child: CircularProgressIndicator())),
      error: (e, _) => const Text('Failed to load vendor details'),
      data: (vendor) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppTheme.secondaryColor.withOpacity(0.15),
                    backgroundImage: vendor.photoUrl != null ? NetworkImage(vendor.photoUrl!) : null,
                    child: vendor.photoUrl == null
                        ? Text(
                            vendor.fullName.isNotEmpty ? vendor.fullName[0].toUpperCase() : 'V',
                            style: const TextStyle(color: AppTheme.secondaryColor, fontWeight: FontWeight.bold, fontSize: 20),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              (vendor.businessName != null && vendor.businessName!.isNotEmpty) 
                                  ? vendor.businessName! 
                                  : vendor.fullName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            if (vendor.isVerified) ...[
                              const SizedBox(width: 4),
                              const Icon(Icons.verified, color: AppTheme.secondaryColor, size: 16),
                            ],
                          ],
                        ),
                        if (vendor.businessName != null && vendor.businessName!.isNotEmpty)
                           Text('Sold by ${vendor.fullName}', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (vendor.businessDescription != null && vendor.businessDescription!.isNotEmpty) ...[
                Text(vendor.businessDescription!, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                const SizedBox(height: 12),
              ],
              const Divider(),
              const SizedBox(height: 8),
              if ((vendor.city != null && vendor.city!.isNotEmpty) || (vendor.address != null && vendor.address!.isNotEmpty))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Expanded(child: Text('${vendor.address ?? ''} ${vendor.city ?? ''}'.trim(), style: TextStyle(fontSize: 13, color: Colors.grey.shade700))),
                    ],
                  ),
                ),
              if (vendor.phone.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Icon(Icons.phone_outlined, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Text(vendor.phone, style: TextStyle(fontSize: 13, color: Colors.grey.shade700)),
                    ],
                  ),
                ),
              if (vendor.email.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Icon(Icons.email_outlined, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Expanded(child: Text(vendor.email, style: TextStyle(fontSize: 13, color: Colors.grey.shade700))),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

