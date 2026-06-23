import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/quotation_model.dart';
import '../../data/repositories/quotation_repository_impl.dart';
import '../../domain/entities/quotation_entity.dart';
import '../../../marketplace/data/repositories/marketplace_repository_impl.dart';
import '../../../marketplace/domain/entities/product_entity.dart';
import '../../../requests/domain/entities/request_entity.dart';
import '../../../requests/data/repositories/request_repository_impl.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/constants/app_theme.dart';

/// Vendors submit a quotation against a specific client request.
// Ye page Vendor ke liye hai taake wo Client ki request (maslan 5kW system chahiye) par apna Quotation (Estimate/Price) bheje.
class SubmitQuotationPage extends ConsumerStatefulWidget {
  final String requestId; // Client ki request ka ID
  const SubmitQuotationPage({super.key, required this.requestId});

  @override
  ConsumerState<SubmitQuotationPage> createState() =>
      _SubmitQuotationPageState();
}

class _SubmitQuotationPageState extends ConsumerState<SubmitQuotationPage> {
  final _formKey = GlobalKey<FormBuilderState>(); // Form validate karne ke liye key
  bool _isLoading = false; // Form submit ho raha hai ya nahi
  RequestEntity? _request; // Client ki request ka mukammal data
  final List<_QuoteEntry> _items = []; // Vendor jo apni products add karega unki list
  List<ProductEntity> _myProducts = []; // Vendor ki apni dukan (Marketplace) ki sab products
  bool _loadingProducts = true; // Products load hone ka intezar

  // Kul raqam (Total price) calculate karne ka function (sirf items ki price, baghair discount)
  double get _subtotal =>
      _items.fold(0, (s, i) => s + i.unitPrice * i.quantity);

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  // Page load hote hi ye data fetch karega
  Future<void> _loadData() async {
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    // Load the request (Client ki request ka sara data database se mangwao)
    final rResult = await ref
        .read(requestRepositoryProvider)
        .getById(widget.requestId);
    rResult.fold((_) {}, (r) => setState(() => _request = r));

    // Vendor ki apni products Marketplace database se mangwao
    final pResult = await ref
        .read(marketplaceRepositoryProvider)
        .getProducts(vendorId: user.uid);
    pResult.fold((_) {
      if (mounted) {
        setState(() => _loadingProducts = false); // Agar error aye tou loading khatam kar do
      }
    }, (products) {
      if (mounted) {
        setState(() {
          _myProducts = products; // Vendor ki products mil gayin, inhein variable mein save kar lo
          _loadingProducts = false;
        });
      }
    });
  }

  // Quotation send karne ka function
  Future<void> _submit() async {
    if (!_formKey.currentState!.saveAndValidate()) return; // Form ki validation check
    
    // Agar Vendor ne quote mein koi product hi nahi add ki tou message dikhao
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least one product to your quote')),
      );
      return;
    }

    final user = ref.read(currentUserProvider).valueOrNull;
    final request = _request;
    if (user == null || request == null) return;

    final values = _formKey.currentState!.value; // Form se Notes aur Discount ki value li
    setState(() => _isLoading = true);

    // Discount nikalna aur Total calculate karna
    final discount =
        double.tryParse(values['discount']?.toString() ?? '0') ?? 0;
    final total = _subtotal - discount;

    // Database ke liye Quotation ka mukammal Data Model tayyar karna
    final quotation = QuotationModel(
      id: '', // Database mein ja kar automatically generate hoga
      requestId: widget.requestId,
      clientId: request.clientId,
      clientName: request.clientName,
      clientEmail: '',
      clientPhone: request.clientPhone,
      vendorId: user.uid,
      vendorName: user.businessName ?? user.fullName,
      items:
          _items
              .map(
                (i) => QuotationItem(
                  productId: i.productId,
                  productName: i.productName,
                  productBrand: i.productBrand,
                  unitPrice: i.unitPrice,
                  quantity: i.quantity,
                  totalPrice: i.unitPrice * i.quantity,
                ),
              )
              .toList(),
      subtotal: _subtotal,
      taxPercent: 0,
      taxAmount: 0,
      discount: discount,
      total: total < 0 ? 0 : total, // Total zero se kam nahi ho sakta
      status: QuotationStatus.pending, // Nayi banayi hui quotation hamesha 'pending' hoti hai
      notes: values['notes'],
      vendorNotes: values['vendorNotes'],
      address: request.address,
      city: request.city,
      systemSizeKw: request.systemSizeKw,
      createdAt: DateTime.now(),
      validUntil: DateTime.now().add(const Duration(days: 30)), // Quote 30 din tak valid rahay gi
    );

    // Firebase (Database) mein save karne ki koshish
    final result = await ref
        .read(quotationRepositoryProvider)
        .create(quotation);
        
    if (!mounted) return;
    setState(() => _isLoading = false);

    // Agar error aya tou lal error, warna hari kamyabi (Success)
    result.fold(
      (f) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(f.message))),
      (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Quotation submitted to client!'),
            backgroundColor: AppTheme.leafGreen,
          ),
        );
        context.pop(); // Page band karke peeche wapis chala jaye
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingProducts) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        title: const Text('Submit Quotation'),
        actions: [
          if (!_isLoading)
            TextButton(
              onPressed: _submit,
              child: const Text(
                'Send',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
        ],
      ),
      body: FormBuilder(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Request Summary Card
              if (_request != null) _RequestSummaryCard(request: _request!),
              const SizedBox(height: 16),

              // Products Section
              _SectionHeader('Your Products', icon: Icons.inventory_2_outlined),
              const SizedBox(height: 10),
              if (_myProducts.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppTheme.errorRed.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.errorRed,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'You have no products listed.',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.errorRed,
                        ),
                      ),
                      const SizedBox(height: 4),
                      TextButton(
                        onPressed: () => context.push('/marketplace/add'),
                        child: const Text('Add Products to Marketplace'),
                      ),
                    ],
                  ),
                )
              else ...[
                _AddProductRow(
                  products: _myProducts,
                  onAdd: (product, qty) {
                    final idx = _items.indexWhere(
                      (i) => i.productId == product.id,
                    );
                    if (idx >= 0) {
                      setState(
                        () =>
                            _items[idx] = _QuoteEntry(
                              productId: product.id,
                              productName: product.name,
                              productBrand: product.brand,
                              unitPrice: product.price,
                              quantity: _items[idx].quantity + qty,
                            ),
                      );
                    } else {
                      setState(
                        () => _items.add(
                          _QuoteEntry(
                            productId: product.id,
                            productName: product.name,
                            productBrand: product.brand,
                            unitPrice: product.price,
                            quantity: qty,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
              const SizedBox(height: 12),

              // Item list
              if (_items.isNotEmpty) ...[
                Card(
                  child: Column(
                    children: [
                      ..._items.asMap().entries.map((entry) {
                        final i = entry.key;
                        final item = entry.value;
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.productName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          item.productBrand,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: AppTheme.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(
                                          Icons.remove_circle_outline,
                                          size: 20,
                                        ),
                                        onPressed:
                                            item.quantity > 1
                                                ? () => setState(
                                                  () =>
                                                      _items[i] = _QuoteEntry(
                                                        productId:
                                                            item.productId,
                                                        productName:
                                                            item.productName,
                                                        productBrand:
                                                            item.productBrand,
                                                        unitPrice:
                                                            item.unitPrice,
                                                        quantity:
                                                            item.quantity - 1,
                                                      ),
                                                )
                                                : null,
                                      ),
                                      Text(
                                        '${item.quantity}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.add_circle_outline,
                                          size: 20,
                                        ),
                                        onPressed:
                                            () => setState(
                                              () =>
                                                  _items[i] = _QuoteEntry(
                                                    productId: item.productId,
                                                    productName:
                                                        item.productName,
                                                    productBrand:
                                                        item.productBrand,
                                                    unitPrice: item.unitPrice,
                                                    quantity: item.quantity + 1,
                                                  ),
                                            ),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'PKR ${_fmt(item.unitPrice * item.quantity)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '@${_fmt(item.unitPrice)}',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          color: AppTheme.textTertiary,
                                        ),
                                      ),
                                    ],
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: AppTheme.errorRed,
                                      size: 18,
                                    ),
                                    onPressed:
                                        () =>
                                            setState(() => _items.removeAt(i)),
                                  ),
                                ],
                              ),
                            ),
                            if (i < _items.length - 1) const Divider(height: 1),
                          ],
                        );
                      }),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Subtotal',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'PKR ${_fmt(_subtotal)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppTheme.leafGreen,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Discount
              _SectionHeader('Pricing', icon: Icons.local_offer_outlined),
              const SizedBox(height: 10),
              FormBuilderTextField(
                name: 'discount',
                decoration: const InputDecoration(
                  labelText: 'Discount (PKR)',
                  prefixIcon: Icon(Icons.discount_outlined),
                  helperText: 'Optional discount amount',
                ),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 16),

              // Notes
              _SectionHeader('Additional Details', icon: Icons.notes_outlined),
              const SizedBox(height: 10),
              FormBuilderTextField(
                name: 'vendorNotes',
                decoration: const InputDecoration(
                  labelText: 'Your Notes to Client',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.edit_note),
                ),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              FormBuilderTextField(
                name: 'notes',
                decoration: const InputDecoration(
                  labelText: 'Terms & Conditions',
                  alignLabelWithHint: true,
                  prefixIcon: Icon(Icons.gavel_outlined),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 28),

              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.energyOrange,
                  ),
                  child:
                      _isLoading
                          ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                          : const Text(
                            'Submit Quotation to Client',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

// ── Request Summary Card ───────────────────────────────────────────────────────
class _RequestSummaryCard extends StatelessWidget {
  final RequestEntity request;
  const _RequestSummaryCard({required this.request});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppTheme.heroGradient,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Quoting for Request',
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            request.title,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.person_outline, size: 14, color: Colors.white70),
              const SizedBox(width: 4),
              Text(
                request.clientName,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(width: 16),
              const Icon(
                Icons.location_on_outlined,
                size: 14,
                color: Colors.white70,
              ),
              const SizedBox(width: 4),
              Text(
                request.city,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
          if (request.systemSizeKw != null || request.budget != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                if (request.systemSizeKw != null) ...[
                  const Icon(
                    Icons.solar_power_outlined,
                    size: 14,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${request.systemSizeKw!.toStringAsFixed(1)} kW',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(width: 16),
                ],
                if (request.budget != null) ...[
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 14,
                    color: Colors.white70,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Budget: PKR ${_fmt(request.budget!)}',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

// ── Section Header ─────────────────────────────────────────────────────────────
class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  const _SectionHeader(this.title, {required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppTheme.solarBlue),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(color: AppTheme.solarBlue),
        ),
      ],
    );
  }
}

// ── Quote entry model ──────────────────────────────────────────────────────────
class _QuoteEntry {
  final String productId;
  final String productName;
  final String productBrand;
  final double unitPrice;
  final int quantity;

  _QuoteEntry({
    required this.productId,
    required this.productName,
    required this.productBrand,
    required this.unitPrice,
    required this.quantity,
  });
}

// ── Add Product Row ────────────────────────────────────────────────────────────
class _AddProductRow extends StatefulWidget {
  final List<ProductEntity> products;
  final Function(ProductEntity, int) onAdd;
  const _AddProductRow({required this.products, required this.onAdd});

  @override
  State<_AddProductRow> createState() => _AddProductRowState();
}

class _AddProductRowState extends State<_AddProductRow> {
  ProductEntity? _selected;
  int _qty = 1;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.solarBlue.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppTheme.solarBlue.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<ProductEntity>(
            value: _selected,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Select Your Product',
              isDense: true,
            ),
            items:
                widget.products
                    .map(
                      (p) => DropdownMenuItem<ProductEntity>(
                        value: p,
                        child: Text(
                          '${p.brand} ${p.name}  —  PKR ${_fmt(p.price)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
            onChanged: (p) => setState(() => _selected = p),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('Qty:', style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: _qty > 1 ? () => setState(() => _qty--) : null,
              ),
              Text(
                '$_qty',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: () => setState(() => _qty++),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed:
                    _selected != null
                        ? () {
                          widget.onAdd(_selected!, _qty);
                          setState(() {
                            _selected = null;
                            _qty = 1;
                          });
                        }
                        : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.solarBlue,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                child: const Text('Add to Quote'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}
