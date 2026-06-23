import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/repositories/marketplace_repository_impl.dart';
import '../../domain/entities/product_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../widgets/product_card.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/widgets/gemini_background.dart';

class MarketplacePage extends ConsumerStatefulWidget {
  const MarketplacePage({super.key});

  @override
  ConsumerState<MarketplacePage> createState() => _MarketplacePageState();
}

class _MarketplacePageState extends ConsumerState<MarketplacePage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Kounsi category (maslan Solar Panel, Inverter) select hui hai?
    final selectedCategory = ref.watch(selectedCategoryProvider);
    
    // Kitni products compare (muazna) list mein shamil hain?
    final compareList = ref.watch(compareListProvider);
    
    // Current user ka data nikal rahay hain
    final user = ref.watch(currentUserProvider).valueOrNull;
    
    // Check kar rahay hain ke user Vendor hai ya nahi
    final isVendor = user?.role == UserRole.vendor;

    // Database se products fetch karna.
    // Agar user Vendor hai tou sirf uski apni products (user?.uid) fetch hongi, warna sab ki products ayengi.
    final productsAsync = ref.watch(
      productsProvider((category: selectedCategory, vendorId: isVendor ? user?.uid : null)),
    );

    // Search bar mein jo text likha gaya hai
    final searchQuery = ref.watch(searchQueryProvider);
    
    // Price sorting ki option (Low to High, ya High to Low)
    final priceSort = ref.watch(priceSortProvider);

    return GeminiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppTheme.solarBlue),
            onPressed: () {
              ctx.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
            },
          ),
        ),
        title: const Text('Marketplace'),
        actions: [
          // Agar compare list mein items hain tou 'Compare' wala icon (batan) dikhao
          if (compareList.isNotEmpty)
            Stack(
              alignment: Alignment.topRight,
              children: [
                IconButton(
                  icon: const Icon(Icons.compare_arrows),
                  onPressed: () => context.push('/marketplace/compare'), // Compare page pe bhej do
                ),
                
                // Compare icon ke opar lal (red) rang mein items ki tadaad (count) dikhana
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text('${compareList.length}',
                        style: const TextStyle(color: Colors.white, fontSize: 10)),
                  ),
                ),
              ],
            ),

          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          // Search Bar (Products dhoondne ke liye) aur Price Filter
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Search solar products...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                                ref.read(searchQueryProvider.notifier).state = '';
                              },
                            )
                          : null,
                    ),
                    onChanged: (val) =>
                        ref.read(searchQueryProvider.notifier).state = val,
                  ),
                ),
                const SizedBox(width: 8),
                PopupMenuButton<PriceSortOption>(
                  icon: Icon(
                    Icons.filter_list,
                    color: priceSort != PriceSortOption.none ? AppTheme.primaryColor : Colors.grey.shade600,
                  ),
                  tooltip: 'Filter & Sort',
                  onSelected: (option) => ref.read(priceSortProvider.notifier).state = option,
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: PriceSortOption.none,
                      child: Row(
                        children: [
                          Icon(Icons.sort, size: 20, color: priceSort == PriceSortOption.none ? AppTheme.primaryColor : Colors.grey),
                          const SizedBox(width: 12),
                          const Text('Default'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: PriceSortOption.lowToHigh,
                      child: Row(
                        children: [
                          Icon(Icons.arrow_upward, size: 20, color: priceSort == PriceSortOption.lowToHigh ? AppTheme.primaryColor : Colors.grey),
                          const SizedBox(width: 12),
                          const Text('Price: Low to High'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: PriceSortOption.highToLow,
                      child: Row(
                        children: [
                          Icon(Icons.arrow_downward, size: 20, color: priceSort == PriceSortOption.highToLow ? AppTheme.primaryColor : Colors.grey),
                          const SizedBox(width: 12),
                          const Text('Price: High to Low'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Category Filter
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _CategoryChip(
                    label: 'All',
                    isSelected: selectedCategory == null,
                    onTap: () => ref
                        .read(selectedCategoryProvider.notifier)
                        .state = null),
                ...ProductCategory.values.map((cat) => _CategoryChip(
                      label: cat.displayName,
                      isSelected: selectedCategory == cat,
                      onTap: () => ref
                          .read(selectedCategoryProvider.notifier)
                          .state = cat,
                    )),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Product Grid
          Expanded(
            child: productsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 48, color: Colors.red),
                    const SizedBox(height: 8),
                    Text(e.toString()),
                    TextButton(
                        onPressed: () => ref.refresh(productsProvider(
                            (category: selectedCategory, vendorId: isVendor ? user?.uid : null))),
                        child: const Text('Retry')),
                  ],
                ),
              ),
              
              // Jab data kamyabi se load ho jaye
              data: (products) {
                var filtered = List<ProductEntity>.from(products);
                
                // Agar search bar mein kuch likha hai, tou list ko filter karo (Sirf wahi products dikhao jinme wo lafz ho)
                if (searchQuery.isNotEmpty) {
                  final q = searchQuery.toLowerCase();
                  filtered = filtered
                      .where((p) =>
                          p.name.toLowerCase().contains(q) ||
                          p.brand.toLowerCase().contains(q))
                      .toList();
                }

                // Price ke mutabiq list ko sort karna (Low to High ya High to Low)
                if (priceSort == PriceSortOption.lowToHigh) {
                  filtered.sort((a, b) => a.price.compareTo(b.price));
                } else if (priceSort == PriceSortOption.highToLow) {
                  filtered.sort((a, b) => b.price.compareTo(a.price));
                }

                // Agar filter ke baad koi product nahi milti tou ye UI dikhao
                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.storefront_outlined,
                            size: 64,
                            color: Colors.grey.shade300),
                        const SizedBox(height: 16),
                        Text('No products found',
                            style: Theme.of(context).textTheme.titleMedium),

                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.72,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => ProductCard(
                    product: filtered[index],
                    onTap: () => context
                        .push('/marketplace/product/${filtered[index].id}'),
                    onCompare: () => ref
                        .read(compareListProvider.notifier)
                        .add(filtered[index]),
                    isInCompare: ref
                        .read(compareListProvider.notifier)
                        .contains(filtered[index].id),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      
      // Floating Action Button (Neechay side pe ghoomta hua bada button)
      // Ye button sirf Vendor ko nazar ayega taake wo naye products add kar sakein
      floatingActionButton: isVendor
          ? Padding(
              padding: const EdgeInsets.only(bottom: 90.0), // Navigation bar (neechay wali patti) se bachane ke liye padding
              child: FloatingActionButton.extended(
                onPressed: () => context.push('/marketplace/add'), // Naya product add karne ke page pe le jao
                icon: const Icon(Icons.add),
                label: const Text('Add Product'),
                backgroundColor: AppTheme.energyOrange,
                foregroundColor: Colors.white,
                elevation: 4,
              ),
            )
          : null, // Agar vendor nahi hai tou koi button na dikhao
    ));
  }
}

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onTap(),
        selectedColor: AppTheme.primaryColor.withOpacity(0.15),
        checkmarkColor: AppTheme.primaryColor,
        labelStyle: TextStyle(
          color: isSelected ? AppTheme.primaryColor : null,
          fontWeight: isSelected ? FontWeight.w600 : null,
        ),
      ),
    );
  }
}
