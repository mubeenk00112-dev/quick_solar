import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_form_builder/flutter_form_builder.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:form_builder_validators/form_builder_validators.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/constants/app_theme.dart';

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _formKey = GlobalKey<FormBuilderState>();
  bool _isLoading = false;
  File? _selectedImage;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
    );
    if (picked != null) {
      // Extension check removed to allow any file type

      
      final file = File(picked.path);
      final size = await file.length();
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
            toolbarTitle: 'Crop Profile Picture',
            toolbarColor: AppTheme.primaryColor,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Crop Profile Picture',
            aspectRatioLockEnabled: true,
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() => _selectedImage = File(croppedFile.path));
      }
    }
  }

  Future<void> _save(UserEntity user) async {
    if (!_formKey.currentState!.saveAndValidate()) return;
    final values = _formKey.currentState!.value;

    setState(() => _isLoading = true);
    final repo = ref.read(authRepositoryProvider);

    String? photoUrl = user.photoUrl;
    if (_selectedImage != null) {
      final uploadResult = await repo.uploadProfileImage(
        uid: user.uid,
        imagePath: _selectedImage!.path,
      );
      uploadResult.fold(
        (f) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(f.message), backgroundColor: Colors.red),
            );
          }
        },
        (url) => photoUrl = url,
      );
    }

    final data = <String, dynamic>{
      'fullName': values['fullName'],
      'phone': values['phone'],
      'address': values['address'] ?? '',
      'city': values['city'] ?? '',
    };
    if (photoUrl != null) data['photoUrl'] = photoUrl;

    if (user.isVendor) {
      data['businessName'] = values['businessName'] ?? '';
      data['businessDescription'] = values['businessDescription'] ?? '';
    }

    final result = await repo.updateProfile(uid: user.uid, data: data);
    if (!mounted) return;
    setState(() => _isLoading = false);

    result.fold(
      (f) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(f.message), backgroundColor: Colors.red),
      ),
      (_) {
        ref.invalidate(authStateProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Profile updated successfully'),
              backgroundColor: Colors.green),
        );
        context.pop();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final userAsync = ref.watch(currentUserProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Edit Profile')),
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (user) {
          if (user == null) return const Center(child: Text('Not authenticated'));

          return SingleChildScrollView(
            padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 100),
            child: FormBuilder(
              key: _formKey,
              initialValue: {
                'fullName': user.fullName,
                'phone': user.phone,
                'address': user.address ?? '',
                'city': user.city ?? '',
                'businessName': user.businessName ?? '',
                'businessDescription': user.businessDescription ?? '',
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile photo
                  Center(
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        CircleAvatar(
                          radius: 56,
                          backgroundColor:
                              AppTheme.primaryColor.withOpacity(0.1),
                          backgroundImage: _selectedImage != null
                              ? FileImage(_selectedImage!)
                              : (user.photoUrl != null
                                  ? CachedNetworkImageProvider(
                                      user.photoUrl!)
                                  : null) as ImageProvider?,
                          child: _selectedImage == null && user.photoUrl == null
                              ? Text(
                                  user.fullName.isNotEmpty
                                      ? user.fullName[0].toUpperCase()
                                      : 'U',
                                  style: TextStyle(
                                      fontSize: 40,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primaryColor),
                                )
                              : null,
                        ),
                        GestureDetector(
                          onTap: _pickImage,
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2),
                            ),
                            child: const Icon(Icons.camera_alt,
                                size: 18, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  _SectionTitle('Personal Information'),
                  const SizedBox(height: 12),
                  FormBuilderTextField(
                    name: 'fullName',
                    decoration: const InputDecoration(
                        labelText: 'Full Name *',
                        prefixIcon: Icon(Icons.person_outline)),
                    validator: FormBuilderValidators.required(),
                  ),
                  const SizedBox(height: 12),
                  FormBuilderTextField(
                    name: 'phone',
                    decoration: const InputDecoration(
                        labelText: 'Phone Number *',
                        prefixIcon: Icon(Icons.phone_outlined)),
                    keyboardType: TextInputType.phone,
                    validator: FormBuilderValidators.required(),
                  ),
                  const SizedBox(height: 12),
                  FormBuilderTextField(
                    name: 'address',
                    decoration: const InputDecoration(
                        labelText: 'Address',
                        prefixIcon: Icon(Icons.location_on_outlined)),
                  ),
                  const SizedBox(height: 12),
                  FormBuilderTextField(
                    name: 'city',
                    decoration: const InputDecoration(
                        labelText: 'City',
                        prefixIcon: Icon(Icons.location_city_outlined)),
                  ),

                  if (user.isVendor) ...[
                    const SizedBox(height: 24),
                    _SectionTitle('Business Information'),
                    const SizedBox(height: 12),
                    FormBuilderTextField(
                      name: 'businessName',
                      decoration: const InputDecoration(
                          labelText: 'Business Name',
                          prefixIcon: Icon(Icons.business_outlined)),
                    ),
                    const SizedBox(height: 12),
                    FormBuilderTextField(
                      name: 'businessDescription',
                      decoration: const InputDecoration(
                          labelText: 'Business Description',
                          alignLabelWithHint: true,
                          prefixIcon: Icon(Icons.description_outlined)),
                      maxLines: 4,
                    ),
                  ],

                  const SizedBox(height: 28),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : () => _save(user),
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.5, color: Colors.white))
                          : const Text('Save Changes'),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          );
        },
      ),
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
