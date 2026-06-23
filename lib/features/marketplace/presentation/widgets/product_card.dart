import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../domain/entities/product_entity.dart';
import '../../../../core/constants/app_theme.dart';

class ProductCard extends StatelessWidget {
  final ProductEntity product;
  final VoidCallback onTap;
  final VoidCallback? onCompare;
  final bool isInCompare;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onCompare,
    this.isInCompare = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  product.imageUrl != null
                      ? CachedNetworkImage(
                          imageUrl: product.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: Colors.grey.shade100,
                            child: const Icon(Icons.image_outlined,
                                size: 40, color: Colors.grey),
                          ),
                          errorWidget: (_, __, ___) => _PlaceholderImage(
                              category: product.category),
                        )
                      : _PlaceholderImage(category: product.category),

                  // Discount badge
                  if (product.hasDiscount)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '-${product.discountPercent.toStringAsFixed(0)}%',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),

                  // Compare button
                  if (onCompare != null)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: GestureDetector(
                        onTap: onCompare,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isInCompare
                                ? AppTheme.primaryColor
                                : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4)
                            ],
                          ),
                          child: Icon(
                            Icons.compare_arrows,
                            size: 16,
                            color: isInCompare
                                ? Colors.white
                                : Colors.grey.shade600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.brand,
                    style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  if (product.powerOutput != null)
                    Text(
                      '${product.powerOutput!.toStringAsFixed(0)}W',
                      style: TextStyle(
                          fontSize: 11, color: Colors.grey.shade600),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        'PKR ${_formatPrice(product.price)}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppTheme.secondaryColor),
                      ),
                      if (product.hasDiscount) ...[
                        const SizedBox(width: 4),
                        Text(
                          'PKR ${_formatPrice(product.originalPrice!)}',
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade400,
                              decoration: TextDecoration.lineThrough),
                        ),
                      ]
                    ],
                  ),
                  if (product.rating > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.star, size: 13, color: Colors.amber.shade600),
                        const SizedBox(width: 2),
                        Text(product.rating.toStringAsFixed(1),
                            style: const TextStyle(fontSize: 11)),
                        Text(' (${product.totalReviews})',
                            style: TextStyle(
                                fontSize: 10, color: Colors.grey.shade500)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatPrice(double price) {
    if (price >= 1000000) {
      return '${(price / 1000000).toStringAsFixed(1)}M';
    } else if (price >= 1000) {
      return '${(price / 1000).toStringAsFixed(0)}K';
    }
    return price.toStringAsFixed(0);
  }
}

class _PlaceholderImage extends StatelessWidget {
  final ProductCategory category;
  const _PlaceholderImage({required this.category});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    switch (category) {
      case ProductCategory.solarPanel:
        icon = Icons.solar_power;
        color = Colors.orange;
        break;
      case ProductCategory.battery:
        icon = Icons.battery_charging_full;
        color = Colors.green;
        break;
      case ProductCategory.inverter:
        icon = Icons.electrical_services;
        color = Colors.blue;
        break;
      case ProductCategory.accessory:
        icon = Icons.settings;
        color = Colors.grey;
        break;
    }
    return Container(
      color: color.withOpacity(0.08),
      child: Icon(icon, size: 48, color: color.withOpacity(0.4)),
    );
  }
}
