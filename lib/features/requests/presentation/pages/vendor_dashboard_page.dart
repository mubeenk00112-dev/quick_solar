import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/constants/app_theme.dart';

// Ye page Vendor ka Dashboard hai
class VendorDashboardPage extends ConsumerWidget {
  const VendorDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Current user ka data yahan se get kar rahe hain
    final user = ref.watch(currentUserProvider).valueOrNull;
    
    // Agar user ka data abhi load ho raha hai tou Loading Indicator (gol ghoomne wala icon) dikhao
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    // Agar user "Vendor" nahi hai (matlab Client ya Service Provider hai), tou error screen dikhao
    if (!user.isVendor) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: AppTheme.textTertiary),
              const SizedBox(height: 16),
              const Text('Vendor access only', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This dashboard is only available for vendor accounts.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              // Wapas home page pe janay ka button
              ElevatedButton(onPressed: () => context.go('/home'), child: const Text('Go Home')),
            ],
          ),
        ),
      );
    }

    // Yahan se Vendor ka main Dashboard shuru hota hai
    return Scaffold(
      backgroundColor: Colors.transparent, // Background transparent rakha hai taake app ka global background (jaise GeminiBackground) dikhe
      
      // Top bar (App Bar) jahan title aur menu icon hota hai
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: Colors.white),
            onPressed: () {
              // Menu icon pe click karne se side drawer open ho jayega
              ctx.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
            },
          ),
        ),
        title: const Text('Vendor Dashboard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0, // Shadow khatam karne ke liye
      ),
      
      // Dashboard ka main hissa (Body)
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 130), // Navigation bar ki wajah se neechay thori jagah chhori hai
        child: Center(
        child: Container(
          margin: const EdgeInsets.all(24), // Box ke bahar ka faasla
          padding: const EdgeInsets.all(32), // Box ke andar ka faasla
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9), // Safaid rang thora transparent
            borderRadius: BorderRadius.circular(20), // Box ke konay gol (round) karne ke liye
            boxShadow: AppTheme.elevatedShadow, // Box ke neechay shadow (saaya) dene ke liye
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Ek gol icon banaya hai jisme dukaan (store) ka logo hai
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.solarBlue.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.store_mall_directory_outlined, size: 64, color: AppTheme.solarBlue),
              ),
              const SizedBox(height: 24), // Thori space di
              
              // Vendor ka naam dikhaya ja raha hai (Agar business name hai tou wo warna full name)
              Text(
                'Welcome, ${user.businessName ?? user.fullName}!',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 16),
              
              // Thori tafseel (Description)
              const Text(
                'Manage your solar products, inventory, and storefront directly from the Marketplace tab.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: AppTheme.textSecondary, height: 1.5),
              ),
              const SizedBox(height: 32),
              
              // 'Marketplace' wale page pe janay ka button (Kyunke vendor apne products wahin se manage karta hai)
              SizedBox(
                width: double.infinity, // Button ko poori chaurai (width) dene ke liye
                height: 54, // Button ki unchai
                child: ElevatedButton.icon(
                  onPressed: () => context.go('/marketplace'), // Click karne pe Marketplace page khul jaye
                  icon: const Icon(Icons.inventory_2_outlined, color: Colors.white),
                  label: const Text('Go to My Products', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.energyOrange, // Button ka rang narangi (Orange)
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), // Button ke konay gol
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Customer Orders wale page pe janay ka button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/quotations'),
                  icon: const Icon(Icons.receipt_long_outlined, color: AppTheme.solarBlue),
                  label: const Text('View Customer Orders', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.solarBlue)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.solarBlue, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Service Requests wale page pe janay ka button
              SizedBox(
                width: double.infinity,
                height: 54,
                child: OutlinedButton.icon(
                  onPressed: () => context.go('/requests'),
                  icon: const Icon(Icons.handyman_outlined, color: AppTheme.solarBlue),
                  label: const Text('Service Requests', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.solarBlue)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppTheme.solarBlue, width: 2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      ),
    );
  }
}
