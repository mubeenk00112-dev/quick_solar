import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/quotation_model.dart';
import '../../data/repositories/quotation_repository_impl.dart';
import '../../domain/entities/quotation_entity.dart';
import '../../../marketplace/data/repositories/marketplace_repository_impl.dart';
import '../../../marketplace/domain/entities/product_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/constants/app_theme.dart';

class CreateQuotationPage extends ConsumerStatefulWidget {
  const CreateQuotationPage({super.key});

  @override
  ConsumerState<CreateQuotationPage> createState() =>
      _CreateQuotationPageState();
}

class _CreateQuotationPageState extends ConsumerState<CreateQuotationPage> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _isLoading = false;
  bool _isLoadingVendors = false;

  // Selected products list
  final List<_QuotationItemEntry> _items = [];
  String? _selectedVendorId;
  String? _selectedVendorName;
  List<Map<String, dynamic>> _vendors = [];
  List<ProductEntity> _vendorProducts = [];
  bool _isLoadingProducts = false;

  double get _subtotal =>
      _items.fold(0, (s, i) => s + i.unitPrice * i.quantity);
  double get _total => _subtotal;

  @override
  void initState() {
    super.initState();
    _loadVendors();
  }

  Future<void> _loadVendors() async {
    setState(() => _isLoadingVendors = true);
    try {
      final snap = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'vendor')
          .get();
      setState(() {
        _vendors = snap.docs
            .map((d) => <String, dynamic>{
                  'id': d.id,
                  'name': (d.data()['businessName'] ?? d.data()['fullName'] ?? 'Vendor'),
                })
            .toList();
        _isLoadingVendors = false;
      });
    } catch (_) {
      setState(() => _isLoadingVendors = false);
    }
  }

  Future<void> _loadVendorProducts(String vendorId) async {
    setState(() => _isLoadingProducts = true);
    final result = await ref.read(marketplaceRepositoryProvider).getProducts(
          vendorId: vendorId,
        );
    result.fold(
      (_) => setState(() => _isLoadingProducts = false),
      (products) => setState(() {
        _vendorProducts = products;
        _isLoadingProducts = false;
      }),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.saveAndValidate()) return;
    if (_selectedVendorId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a vendor')));
      return;
    }
    if (_items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please add at least one product')));
      return;
    }

    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    final values = _formKey.currentState!.value;
    setState(() => _isLoading = true);

    final quotation = QuotationModel(
      id: '',
      clientId: user.uid,
      clientName: user.fullName,
      clientEmail: user.email,
      clientPhone: user.phone,
      vendorId: _selectedVendorId!,
      vendorName: _selectedVendorName!,
      items: _items
          .map((i) => QuotationItem(
                productId: i.productId,
                productName: i.productName,
                productBrand: i.productBrand,
                unitPrice: i.unitPrice,
                quantity: i.quantity,
                totalPrice: i.unitPrice * i.quantity,
              ))
          .toList(),
      subtotal: _subtotal,
      taxPercent: 0,
      taxAmount: 0,
      discount: 0,
      total: _total,
      status: QuotationStatus.pending,
      notes: values['notes'],
      address: values['address'],
      city: values['city'],
      systemSizeKw: values['systemSizeKw'] != null &&
              values['systemSizeKw'].toString().isNotEmpty
          ? double.tryParse(values['systemSizeKw'].toString())
          : null,
      createdAt: DateTime.now(),
      validUntil: DateTime.now().add(const Duration(days: 30)),
    );

    final result =
        await ref.read(quotationRepositoryProvider).create(quotation);
    if (!mounted) return;
    setState(() => _isLoading = false);

    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message))),
      (id) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Order request sent!'),
              backgroundColor: Colors.green),
        );
        context.go('/quotations');
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Place Custom Order')),
      body: FormBuilder(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _SectionHeader('Select Vendor'),
              const SizedBox(height: 10),
              _isLoadingVendors
                  ? const Center(child: CircularProgressIndicator())
                  : DropdownButtonFormField<String>(
                      value: _selectedVendorId,
                      decoration: const InputDecoration(
                          labelText: 'Choose Vendor *',
                          prefixIcon: Icon(Icons.store)),
                      items: _vendors
                          .map((v) => DropdownMenuItem<String>(
                                value: v['id'] as String,
                                child: Text(v['name'] as String),
                              ))
                          .toList(),
                      onChanged: (id) {
                        if (id == null) return;
                        final vendor =
                            _vendors.firstWhere((v) => v['id'] == id);
                        setState(() {
                          _selectedVendorId = id;
                          _selectedVendorName = vendor['name'] as String;
                          _items.clear();
                          _vendorProducts.clear();
                        });
                        _loadVendorProducts(id);
                      },
                      validator: (v) =>
                          v == null ? 'Please select a vendor' : null,
                    ),
              const SizedBox(height: 20),

              _SectionHeader('Products'),
              const SizedBox(height: 10),

              if (_selectedVendorId != null) ...[
                if (_isLoadingProducts)
                  const Center(child: CircularProgressIndicator())
                else if (_vendorProducts.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                        'This vendor has no products listed yet',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey)),
                  )
                else
                  Column(
                    children: [
                      // Add product dropdown
                      _AddProductRow(
                        products: _vendorProducts,
                        onAdd: (product, qty) {
                          final existing = _items
                              .indexWhere((i) => i.productId == product.id);
                          if (existing >= 0) {
                            setState(() => _items[existing] =
                                _QuotationItemEntry(
                                  productId: product.id,
                                  productName: product.name,
                                  productBrand: product.brand,
                                  unitPrice: product.price,
                                  quantity:
                                      _items[existing].quantity + qty,
                                ));
                          } else {
                            setState(() => _items.add(_QuotationItemEntry(
                                  productId: product.id,
                                  productName: product.name,
                                  productBrand: product.brand,
                                  unitPrice: product.price,
                                  quantity: qty,
                                )));
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
              ] else
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('Select a vendor to see their products',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey)),
                ),

              // Items list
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
                                  horizontal: 16, vertical: 10),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(item.productName,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w500,
                                                fontSize: 14)),
                                        Text(item.productBrand,
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade500)),
                                      ],
                                    ),
                                  ),
                                  Row(
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.remove_circle_outline,
                                            size: 20),
                                        onPressed: item.quantity > 1
                                            ? () => setState(() =>
                                                _items[i] =
                                                    _QuotationItemEntry(
                                                      productId: item.productId,
                                                      productName: item.productName,
                                                      productBrand: item.productBrand,
                                                      unitPrice: item.unitPrice,
                                                      quantity: item.quantity - 1,
                                                    ))
                                            : null,
                                      ),
                                      Text('${item.quantity}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      IconButton(
                                        icon: const Icon(Icons.add_circle_outline,
                                            size: 20),
                                        onPressed: () => setState(() =>
                                            _items[i] = _QuotationItemEntry(
                                              productId: item.productId,
                                              productName: item.productName,
                                              productBrand: item.productBrand,
                                              unitPrice: item.unitPrice,
                                              quantity: item.quantity + 1,
                                            )),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 4),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                          'PKR ${_fmt(item.unitPrice * item.quantity)}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold)),
                                      Text('@ ${_fmt(item.unitPrice)}',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: Colors.grey.shade500)),
                                    ],
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline,
                                        color: Colors.red, size: 18),
                                    onPressed: () =>
                                        setState(() => _items.removeAt(i)),
                                  ),
                                ],
                              ),
                            ),
                            if (i < _items.length - 1)
                              const Divider(height: 1),
                          ],
                        );
                      }),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Estimated Total',
                                style: TextStyle(fontWeight: FontWeight.w600)),
                            Text(
                              'PKR ${_fmt(_total)}',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: AppTheme.secondaryColor),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              _SectionHeader('Installation Details'),
              const SizedBox(height: 10),
              FormBuilderTextField(
                name: 'systemSizeKw',
                decoration: const InputDecoration(
                    labelText: 'System Size Required (kW)',
                    prefixIcon: Icon(Icons.solar_power_outlined)),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 12),
              FormBuilderTextField(
                name: 'address',
                decoration: const InputDecoration(
                    labelText: 'Installation Address *',
                    prefixIcon: Icon(Icons.location_on_outlined)),
                validator: FormBuilderValidators.required(),
              ),
              const SizedBox(height: 12),
              FormBuilderTextField(
                name: 'city',
                decoration: const InputDecoration(
                    labelText: 'City *',
                    prefixIcon: Icon(Icons.location_city_outlined)),
                validator: FormBuilderValidators.required(),
              ),
              const SizedBox(height: 12),
              FormBuilderTextField(
                name: 'notes',
                decoration: const InputDecoration(
                    labelText: 'Additional Notes',
                    alignLabelWithHint: true),
                maxLines: 3,
              ),
              const SizedBox(height: 24),

              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _submit,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white))
                      : const Text('Submit Custom Order'),
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }
}

class _QuotationItemEntry {
  final String productId;
  final String productName;
  final String productBrand;
  final double unitPrice;
  final int quantity;

  _QuotationItemEntry({
    required this.productId,
    required this.productName,
    required this.productBrand,
    required this.unitPrice,
    required this.quantity,
  });
}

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
        color: AppTheme.primaryColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border:
            Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<ProductEntity>(
            value: _selected,
            isExpanded: true,
            decoration: const InputDecoration(
                labelText: 'Select Product', isDense: true),
            items: widget.products
                .map((p) => DropdownMenuItem<ProductEntity>(
                      value: p,
                      child: Text('${p.brand} ${p.name}  —  PKR ${_fmt(p.price)}',
                          overflow: TextOverflow.ellipsis),
                    ))
                .toList(),
            onChanged: (p) => setState(() => _selected = p),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Text('Qty:',
                  style: TextStyle(fontWeight: FontWeight.w500)),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: _qty > 1
                    ? () => setState(() => _qty--)
                    : null,
              ),
              Text('$_qty',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: () => setState(() => _qty++),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: _selected != null
                    ? () {
                        widget.onAdd(_selected!, _qty);
                        setState(() {
                          _selected = null;
                          _qty = 1;
                        });
                      }
                    : null,
                style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10)),
                child: const Text('Add'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmt(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(title,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(color: AppTheme.primaryColor));
  }
}
