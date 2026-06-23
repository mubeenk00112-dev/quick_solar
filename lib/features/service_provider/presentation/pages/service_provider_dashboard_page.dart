import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../providers/service_providers_provider.dart';

// Ye page Service Provider (maslan Solar lagane wala mistri) ka dashboard hai.
// Yahan wo apna tajarba (experience) aur khidmaat (services) update karta hai.
class ServiceProviderDashboardPage extends ConsumerStatefulWidget {
  const ServiceProviderDashboardPage({super.key});

  @override
  ConsumerState<ServiceProviderDashboardPage> createState() => _ServiceProviderDashboardPageState();
}

class _ServiceProviderDashboardPageState extends ConsumerState<ServiceProviderDashboardPage> {
  final _experienceController = TextEditingController(); // Tajarba likhne ke liye text box
  List<String> _services = []; // Jo jo services wo deta hai unki list
  bool _isLoading = false; // Save hote waqt loading dikhane ke liye

  // Ye wo services hain jo mistri select kar sakta hai
  final List<String> _availableServices = [
    'Install full Solar system',
    'AC Installation',
    'Maintenance & Cleaning',
    'Inverter Repair',
    'Battery Replacement',
    'Wiring & Electrical',
  ];

  @override
  void initState() {
    super.initState();
    // Page load hone par pehle se maujood data (agar koi hai) text box mein daal do
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(currentUserProvider).valueOrNull; // Current mistri ka data
      if (user != null) {
        if (user.experience != null) {
          _experienceController.text = user.experience!;
        }
        if (user.servicesOffered != null) {
          setState(() {
            _services = List.from(user.servicesOffered!);
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _experienceController.dispose();
    super.dispose();
  }

  // Jab "Save Profile" ka button dabaya jaye tou ye chale ga
  Future<void> _saveProfile() async {
    final user = ref.read(currentUserProvider).valueOrNull;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // Database (Firebase) mein profile update ki request
      await ref.read(updateServiceProviderProfileProvider({
        'uid': user.uid,
        'updates': {
          'experience': _experienceController.text.trim(),
          'servicesOffered': _services,
        }
      }).future);
      
      // Update hone ke baad app ko batao ke naya data aa gaya hai taake screen refresh ho
      ref.invalidate(currentUserProvider);

      if (mounted) {
        // Kamyabi ka message
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated successfully!'), backgroundColor: AppTheme.success),
        );
      }
    } catch (e) {
      if (mounted) {
        // Agar error ajaye tou lal rang ka error message
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update: $e'), backgroundColor: AppTheme.errorColor),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false); // Loading band kar do
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () {
              ctx.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
            },
          ),
        ),
        title: const Text('Service Provider', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.black.withValues(alpha: 0.2)),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 24, left: 24, right: 24, bottom: 100),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(20),
            boxShadow: AppTheme.elevatedShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'My Experience & Services',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                'Tell clients about your expertise in solar systems to get more jobs.',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _experienceController,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Your Experience',
                  hintText: 'E.g., 5 years installing residential solar panels...',
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Services Offered',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _availableServices.map((service) {
                  final isSelected = _services.contains(service);
                  return FilterChip(
                    label: Text(service),
                    selected: isSelected,
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _services.add(service);
                        } else {
                          _services.remove(service);
                        }
                      });
                    },
                    selectedColor: AppTheme.energyOrange.withValues(alpha: 0.15),
                    checkmarkColor: AppTheme.energyOrange,
                    labelStyle: TextStyle(
                      color: isSelected ? AppTheme.energyOrange : AppTheme.textPrimary,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(
                        color: isSelected ? AppTheme.energyOrange : Colors.grey.withValues(alpha: 0.3),
                      ),
                    ),
                    backgroundColor: Colors.white,
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.solarBlue,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Save Profile', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
