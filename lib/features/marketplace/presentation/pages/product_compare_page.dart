import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/marketplace_repository_impl.dart';
import '../../domain/entities/product_entity.dart';
import '../../../../core/constants/app_theme.dart';

class ProductComparePage extends ConsumerWidget {
  const ProductComparePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final compareList = ref.watch(compareListProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare Products'),
        actions: [
          TextButton(
            onPressed: () {
              ref.read(compareListProvider.notifier).clear();
              context.pop();
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
      body: compareList.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.compare_arrows,
                      size: 64, color: Colors.grey.shade300),
                  const SizedBox(height: 16),
                  const Text('No products to compare'),
                  const SizedBox(height: 8),
                  ElevatedButton(
                    onPressed: () => context.go('/marketplace'),
                    child: const Text('Browse Products'),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                child: _CompareTable(products: compareList),
              ),
            ),
    );
  }
}

class _CompareTable extends StatelessWidget {
  final List<ProductEntity> products;
  const _CompareTable({required this.products});

  @override
  Widget build(BuildContext context) {
    const double colWidth = 180;
    const double labelWidth = 130;

    final rows = _buildRows(products);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Labels column
          SizedBox(
            width: labelWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 200), // image height
                ...rows.map((row) => _LabelCell(label: row.label)),
              ],
            ),
          ),
          // Products columns
          ...products.map((product) => SizedBox(
                width: colWidth,
                child: Column(
                  children: [
                    _ProductHeader(product: product, width: colWidth),
                    ...rows.map((row) => _ValueCell(
                          value: row.getValue(product),
                          highlight: row.shouldHighlight(product, products),
                        )),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  List<_CompareRow> _buildRows(List<ProductEntity> products) {
    return [
      _CompareRow(
        label: 'Brand',
        getValue: (p) => p.brand,
      ),
      _CompareRow(
        label: 'Category',
        getValue: (p) => p.category.displayName,
      ),
      _CompareRow(
        label: 'Price',
        getValue: (p) => 'PKR ${_fmt(p.price)}',
        shouldHighlight: (p, all) {
          final prices = all.map((e) => e.price).toList();
          return p.price == prices.reduce((a, b) => a < b ? a : b);
        },
      ),
      _CompareRow(
        label: 'Power Output',
        getValue: (p) =>
            p.powerOutput != null ? '${p.powerOutput!.toStringAsFixed(0)}W' : '—',
        shouldHighlight: (p, all) {
          final vals = all
              .where((e) => e.powerOutput != null)
              .map((e) => e.powerOutput!)
              .toList();
          if (vals.isEmpty) return false;
          return p.powerOutput == vals.reduce((a, b) => a > b ? a : b);
        },
      ),
      _CompareRow(
        label: 'Capacity',
        getValue: (p) =>
            p.capacity != null ? '${p.capacity!.toStringAsFixed(1)} kWh' : '—',
        shouldHighlight: (p, all) {
          final vals = all
              .where((e) => e.capacity != null)
              .map((e) => e.capacity!)
              .toList();
          if (vals.isEmpty) return false;
          return p.capacity == vals.reduce((a, b) => a > b ? a : b);
        },
      ),
      _CompareRow(
        label: 'Efficiency',
        getValue: (p) =>
            p.efficiency != null ? '${p.efficiency!.toStringAsFixed(1)}%' : '—',
        shouldHighlight: (p, all) {
          final vals = all
              .where((e) => e.efficiency != null)
              .map((e) => e.efficiency!)
              .toList();
          if (vals.isEmpty) return false;
          return p.efficiency == vals.reduce((a, b) => a > b ? a : b);
        },
      ),
      _CompareRow(
        label: 'Warranty',
        getValue: (p) => p.warranty ?? '—',
      ),
      _CompareRow(
        label: 'Rating',
        getValue: (p) =>
            p.rating > 0 ? '${p.rating.toStringAsFixed(1)} ⭐' : '—',
        shouldHighlight: (p, all) {
          final vals = all.map((e) => e.rating).toList();
          return p.rating == vals.reduce((a, b) => a > b ? a : b);
        },
      ),
      _CompareRow(
        label: 'Reviews',
        getValue: (p) => p.totalReviews > 0 ? '${p.totalReviews}' : '—',
      ),
      _CompareRow(
        label: 'Vendor',
        getValue: (p) => p.vendorName,
      ),
    ];
  }

  static String _fmt(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }
}

class _CompareRow {
  final String label;
  final String Function(ProductEntity) getValue;
  final bool Function(ProductEntity, List<ProductEntity>) shouldHighlight;

  _CompareRow({
    required this.label,
    required this.getValue,
    bool Function(ProductEntity, List<ProductEntity>)? shouldHighlight,
  }) : shouldHighlight = shouldHighlight ?? ((_, __) => false);
}

class _ProductHeader extends ConsumerWidget {
  final ProductEntity product;
  final double width;

  const _ProductHeader({required this.product, required this.width});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: width,
      height: 200,
      margin: const EdgeInsets.only(right: 1),
      child: Stack(
        fit: StackFit.expand,
        children: [
          product.imageUrl != null
              ? CachedNetworkImage(
                  imageUrl: product.imageUrl!,
                  fit: BoxFit.cover,
                )
              : Container(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  child: Icon(Icons.solar_power,
                      size: 56, color: AppTheme.primaryColor.withOpacity(0.3)),
                ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(product.brand,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 11)),
                  Text(product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13)),
                ],
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: GestureDetector(
              onTap: () =>
                  ref.read(compareListProvider.notifier).remove(product.id),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LabelCell extends StatelessWidget {
  final String label;
  const _LabelCell({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.grey.shade100)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w500)),
    );
  }
}

class _ValueCell extends StatelessWidget {
  final String value;
  final bool highlight;
  const _ValueCell({required this.value, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: highlight ? AppTheme.secondaryColor.withOpacity(0.07) : null,
        border: Border(
          bottom: BorderSide(color: Colors.grey.shade100),
          left: BorderSide(color: Colors.grey.shade100),
        ),
      ),
      child: Text(
        value,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
          color: highlight ? AppTheme.secondaryColor : null,
        ),
      ),
    );
  }
}
