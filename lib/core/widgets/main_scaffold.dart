import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../constants/app_theme.dart';
import 'app_drawer.dart';

class MainScaffold extends ConsumerWidget {
  final Widget child;
  const MainScaffold({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.valueOrNull;
    final isVendor = user?.role == UserRole.vendor;
    final isServiceProvider = user?.role == UserRole.serviceProvider;
    final location = GoRouterState.of(context).matchedLocation;

    final navItems = isVendor 
        ? _vendorItems 
        : isServiceProvider 
            ? _providerItems 
            : _clientItems;
    final currentIndex = _currentIndex(location, navItems);

    return Scaffold(
      extendBodyBehindAppBar: true,
      extendBody: true,
      drawer: const AppDrawer(),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Global Background Image
          Image.asset(
            'assets/images/auth_bg.png',
            fit: BoxFit.cover,
          ),
          
          // Global Frosted Glass Blur Overlay
          ClipRRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                color: Colors.white.withValues(alpha: 0.65),
              ),
            ),
          ),
          
          // The actual page content
          child,
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(32),
            boxShadow: [
              BoxShadow(
                color: AppTheme.solarBlue.withValues(alpha: 0.15),
                blurRadius: 24,
                offset: const Offset(0, 8),
              )
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.8),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: navItems.asMap().entries.map((entry) {
                    final i = entry.key;
                    final item = entry.value;
                    final isActive = i == currentIndex;
                    return _NavItem(
                      icon: item.icon,
                      activeIcon: item.activeIcon,
                      label: item.label,
                      isActive: isActive,
                      onTap: () => context.go(item.path),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  int _currentIndex(String location, List<_NavDef> items) {
    for (int i = 0; i < items.length; i++) {
      if (location.startsWith(items[i].path)) return i;
    }
    return 0;
  }

  static const _clientItems = [
    _NavDef(
      path: '/home',
      label: 'Calculator',
      icon: Icons.calculate_outlined,
      activeIcon: Icons.calculate,
    ),
    _NavDef(
      path: '/marketplace',
      label: 'Marketplace',
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront,
    ),
    _NavDef(
      path: '/quotations',
      label: 'Orders',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
    ),
    _NavDef(
      path: '/profile',
      label: 'Profile',
      icon: Icons.person_outline,
      activeIcon: Icons.person,
    ),
  ];

  static const _vendorItems = [
    _NavDef(
      path: '/vendor-dashboard',
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
    ),
    _NavDef(
      path: '/marketplace',
      label: 'My Products',
      icon: Icons.inventory_2_outlined,
      activeIcon: Icons.inventory_2,
    ),
    _NavDef(
      path: '/quotations',
      label: 'Orders',
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
    ),
    _NavDef(
      path: '/profile',
      label: 'Profile',
      icon: Icons.person_outline,
      activeIcon: Icons.person,
    ),
  ];

  static const _providerItems = [
    _NavDef(
      path: '/provider-jobs',
      label: 'Jobs',
      icon: Icons.work_outline,
      activeIcon: Icons.work,
    ),
    _NavDef(
      path: '/provider-dashboard',
      label: 'My Services',
      icon: Icons.dashboard_outlined,
      activeIcon: Icons.dashboard,
    ),
    _NavDef(
      path: '/profile',
      label: 'Profile',
      icon: Icons.person_outline,
      activeIcon: Icons.person,
    ),
  ];
}

class _NavDef {
  final String path;
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavDef({
    required this.path,
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: isActive
                    ? Container(
                        key: const ValueKey('active'),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppTheme.energyOrange.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Icon(activeIcon, color: AppTheme.energyOrange, size: 22),
                      )
                    : Padding(
                        key: const ValueKey('inactive'),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                        child: Icon(icon, color: AppTheme.solarBlueMid, size: 22),
                      ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: isActive ? AppTheme.energyOrange : AppTheme.solarBlueMid,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
