import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'dart:io';
import '../../data/models/product_model.dart';
import '../../data/repositories/marketplace_repository_impl.dart';
import '../../domain/entities/product_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/constants/app_theme.dart';

class AddEditProductPage extends ConsumerStatefulWidget {
  final String? productId;
  const AddEditProductPage({super.key, this.productId});

  @override
  ConsumerState<AddEditProductPage> createState() => _AddEditProductPageState();
}

class _AddEditProductPageState extends ConsumerState<AddEditProductPage> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _isLoading = false;
  bool _isFetchingProduct = false;
  ProductEntity? _existingProduct;
  XFile? _selectedImage;
  ProductCategory _selectedCategory = ProductCategory.solarPanel;

  // Dynamic specification rows
  final List<Map<String, TextEditingController>> _specControllers = [];

  @override
  void initState() {
    super.initState();
    if (widget.productId != null) _loadProduct();
  }

  Future<void> _loadProduct() async {
    setState(() => _isFetchingProduct = true);
    final result = await ref
        .read(marketplaceRepositoryProvider)
        .getProductById(widget.productId!);
    result.fold(
      (f) {
        setState(() => _isFetchingProduct = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(f.message)));
      },
      (product) {
        setState(() {
          _existingProduct = product;
          _selectedCategory = product.category;
          _isFetchingProduct = false;
          for (final entry in product.specifications.entries) {
            _specControllers.add({
              'key': TextEditingController(text: entry.key),
              'value': TextEditingController(text: entry.value.toString()),
            });
          }
        });
      },
    );
  }

  @override
  void dispose() {
    for (final row in _specControllers) {
      row['key']?.dispose();
      row['value']?.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
    );
    if (picked != null) {
      // Extension check removed to allow any file type

      final size = await picked.length();
      if (size > 5 * 1024 * 1024) { // 5MB limit
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Image is too large. Max size is 5MB.'), backgroundColor: Colors.red),
          );
        }
        return;
      }

      final croppedFile = await ImageCropper().cropImage(
        sourcePath: picked.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1),
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Crop Product Image',
            toolbarColor: AppTheme.primaryColor,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: false,
          ),
          IOSUiSettings(
            title: 'Crop Product Image',
            aspectRatioLockEnabled: false,
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() => _selectedImage = XFile(croppedFile.path));
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.saveAndValidate()) return;
    final values = _formKey.currentState!.value;
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    setState(() => _isLoading = true);

    final repo = ref.read(marketplaceRepositoryProvider);
    String? imageUrl = _existingProduct?.imageUrl;

    // Build specs map
    final specs = <String, dynamic>{};
    for (final row in _specControllers) {
      final k = row['key']!.text.trim();
      final v = row['value']!.text.trim();
      if (k.isNotEmpty && v.isNotEmpty) specs[k] = v;
    }

    final product = ProductModel(
      id: widget.productId ?? '',
      vendorId: user.uid,
      vendorName: user.businessName ?? user.fullName,
      name: values['name'],
      brand: values['brand'],
      category: _selectedCategory,
      description: values['description'],
      price: double.parse(values['price'].toString()),
      originalPrice: values['originalPrice'] != null &&
              values['originalPrice'].toString().isNotEmpty
          ? double.tryParse(values['originalPrice'].toString())
          : null,
      imageUrl: imageUrl,
      imageUrls: imageUrl != null ? [imageUrl] : [],
      specifications: specs,
      powerOutput: values['powerOutput'] != null &&
              values['powerOutput'].toString().isNotEmpty
          ? double.tryParse(values['powerOutput'].toString())
          : null,
      capacity: values['capacity'] != null &&
              values['capacity'].toString().isNotEmpty
          ? double.tryParse(values['capacity'].toString())
          : null,
      efficiency: values['efficiency'] != null &&
              values['efficiency'].toString().isNotEmpty
          ? double.tryParse(values['efficiency'].toString())
          : null,
      warranty: values['warranty'],
      isAvailable: values['isAvailable'] ?? true,
      stock: int.tryParse(values['stock']?.toString() ?? '0') ?? 0,
      rating: _existingProduct?.rating ?? 0,
      totalReviews: _existingProduct?.totalReviews ?? 0,
      createdAt: _existingProduct?.createdAt ?? DateTime.now(),
    );

    if (widget.productId == null) {
      // Create new
      final addResult = await repo.addProduct(product);
      await addResult.fold(
        (f) async {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(f.message), backgroundColor: Colors.red));
          }
        },
        (newId) async {
          // Upload image if selected
          if (_selectedImage != null) {
            final imgResult = await repo.uploadProductImage(newId, _selectedImage!.path);
            imgResult.fold(
              (_) {},
              (url) async => await repo.updateProduct(newId, {'imageUrl': url, 'imageUrls': [url]}),
            );
          }
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Product added successfully'), backgroundColor: Colors.green),
            );
            context.pop();
          }
        },
      );
    } else {
      // Upload image if changed
      if (_selectedImage != null) {
        final imgResult = await repo.uploadProductImage(widget.productId!, _selectedImage!.path);
        imgResult.fold(
          (_) {},
          (url) => imageUrl = url,
        );
      }

      final updateData = product.toFirestore();
      if (imageUrl != null) {
        updateData['imageUrl'] = imageUrl;
        updateData['imageUrls'] = [imageUrl];
      }

      final updateResult = await repo.updateProduct(widget.productId!, updateData);
      updateResult.fold(
        (f) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(f.message), backgroundColor: Colors.red));
          }
        },
        (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Product updated'), backgroundColor: Colors.green),
            );
            context.pop();
          }
        },
      );
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isFetchingProduct) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // RBAC: only vendors can add/edit products
    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user != null && !user.isVendor) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add Product')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: Colors.grey),
              const SizedBox(height: 16),
              const Text('Vendor accounts only',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('Only vendors can add or edit products.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.productId == null ? 'Add Product' : 'Edit Product'),
        actions: [
          if (widget.productId != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _confirmDelete,
            ),
        ],
      ),
      body: FormBuilder(
        key: _formKey,
        initialValue: _existingProduct != null
            ? {
                'name': _existingProduct!.name,
                'brand': _existingProduct!.brand,
                'description': _existingProduct!.description,
                'price': _existingProduct!.price.toString(),
                'originalPrice': _existingProduct!.originalPrice?.toString() ?? '',
                'powerOutput': _existingProduct!.powerOutput?.toString() ?? '',
                'capacity': _existingProduct!.capacity?.toString() ?? '',
                'efficiency': _existingProduct!.efficiency?.toString() ?? '',
                'warranty': _existingProduct!.warranty ?? '',
                'stock': _existingProduct!.stock.toString(),
                'isAvailable': _existingProduct!.isAvailable,
              }
            : {'isAvailable': true, 'stock': '0'},
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Image picker
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: AppTheme.primaryColor.withOpacity(0.3),
                        style: BorderStyle.solid),
                  ),
                  child: _selectedImage != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: kIsWeb 
                              ? Image.network(_selectedImage!.path, fit: BoxFit.cover)
                              : Image.file(File(_selectedImage!.path), fit: BoxFit.cover),
                        )
                      : (_existingProduct?.imageUrl != null
                          ? ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Image.network(
                                _existingProduct!.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    _imagePlaceholder(),
                              ),
                            )
                          : _imagePlaceholder()),
                ),
              ),
              const SizedBox(height: 20),

              _SectionTitle('Basic Information'),
              const SizedBox(height: 12),

              // Category
              const Text('Category',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ProductCategory.values
                    .map((cat) => ChoiceChip(
                          label: Text(cat.displayName),
                          selected: _selectedCategory == cat,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                          selectedColor: AppTheme.primaryColor.withOpacity(0.2),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),

              FormBuilderTextField(
                name: 'name',
                decoration: const InputDecoration(labelText: 'Product Name *'),
                validator: FormBuilderValidators.required(),
              ),
              const SizedBox(height: 12),
              FormBuilderTextField(
                name: 'brand',
                decoration: const InputDecoration(labelText: 'Brand *'),
                validator: FormBuilderValidators.required(),
              ),
              const SizedBox(height: 12),
              FormBuilderTextField(
                name: 'description',
                decoration: const InputDecoration(
                    labelText: 'Description *',
                    alignLabelWithHint: true),
                maxLines: 4,
                validator: FormBuilderValidators.required(),
              ),
              const SizedBox(height: 20),

              _SectionTitle('Pricing & Stock'),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: FormBuilderTextField(
                      name: 'price',
                      decoration: const InputDecoration(
                          labelText: 'Price (PKR) *',
                          prefixText: 'PKR '),
                      keyboardType: TextInputType.number,
                      validator: FormBuilderValidators.compose([
                        FormBuilderValidators.required(),
                        FormBuilderValidators.numeric(),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FormBuilderTextField(
                      name: 'originalPrice',
                      decoration: const InputDecoration(
                          labelText: 'Original Price',
                          prefixText: 'PKR ',
                          helperText: 'For discount display'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FormBuilderTextField(
                      name: 'stock',
                      decoration: const InputDecoration(labelText: 'Stock Qty'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FormBuilderSwitch(
                      name: 'isAvailable',
                      title: const Text('Available',
                          style: TextStyle(fontSize: 14)),
                      activeColor: AppTheme.secondaryColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              _SectionTitle('Technical Specifications'),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: FormBuilderTextField(
                      name: 'powerOutput',
                      decoration: const InputDecoration(
                          labelText: 'Power Output', suffixText: 'W'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FormBuilderTextField(
                      name: 'capacity',
                      decoration: const InputDecoration(
                          labelText: 'Capacity', suffixText: 'kWh'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FormBuilderTextField(
                      name: 'efficiency',
                      decoration: const InputDecoration(
                          labelText: 'Efficiency', suffixText: '%'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FormBuilderTextField(
                      name: 'warranty',
                      decoration:
                          const InputDecoration(labelText: 'Warranty'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Additional Specs
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SectionTitle('Additional Specs'),
                  TextButton.icon(
                    onPressed: () {
                      setState(() => _specControllers.add({
                            'key': TextEditingController(),
                            'value': TextEditingController(),
                          }));
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Add Row'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ..._specControllers.asMap().entries.map((entry) {
                final i = entry.key;
                final row = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: row['key'],
                          decoration: const InputDecoration(
                              labelText: 'Property', isDense: true),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: row['value'],
                          decoration: const InputDecoration(
                              labelText: 'Value', isDense: true),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline,
                            color: Colors.red, size: 20),
                        onPressed: () => setState(
                            () => _specControllers.removeAt(i)),
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 24),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _save,
                  child: _isLoading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5, color: Colors.white))
                      : Text(widget.productId == null
                          ? 'Add Product'
                          : 'Save Changes'),
                ),
              ),
              const SizedBox(height: 120),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePlaceholder() => Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.add_photo_alternate_outlined,
              size: 48, color: Colors.grey.shade400),
          const SizedBox(height: 8),
          Text('Tap to add product image',
              style: TextStyle(color: Colors.grey.shade500)),
        ],
      );

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product'),
        content:
            const Text('This product will be permanently deleted. Continue?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final result = await ref
        .read(marketplaceRepositoryProvider)
        .deleteProduct(widget.productId!);
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message))),
      (_) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Product deleted')));
        context.go('/marketplace');
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(title,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(color: AppTheme.primaryColor));
  }
}
