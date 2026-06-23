import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/domain/entities/user_entity.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../constants/app_theme.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);
    final user = userAsync.valueOrNull;

    final isVendor = user?.role == UserRole.vendor;
    final isServiceProvider = user?.role == UserRole.serviceProvider;

    final navItems = isVendor
        ? _vendorDrawerItems
        : isServiceProvider
            ? _providerDrawerItems
            : _clientDrawerItems;

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.8),
        ),
        child: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(context, user),
                  const SizedBox(height: 16),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      itemCount: navItems.length,
                      itemBuilder: (context, index) {
                        final item = navItems[index];
                        return _DrawerItem(item: item);
                      },
                    ),
                  ),
                  const Divider(color: Colors.black12),
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: OutlinedButton.icon(
                      onPressed: () {
                        ref.read(authNotifierProvider.notifier).signOut();
                        context.go('/login');
                      },
                      icon: const Icon(Icons.logout, size: 20),
                      label: const Text('Logout'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.errorRed,
                        side: const BorderSide(color: AppTheme.errorRed),
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, UserEntity? user) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
      decoration: BoxDecoration(
        gradient: AppTheme.solarGradient,
        borderRadius: const BorderRadius.only(
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: Colors.white,
            backgroundImage: user?.photoUrl != null
                ? NetworkImage(user!.photoUrl!)
                : null,
            child: user?.photoUrl == null
                ? Icon(Icons.person, size: 30, color: AppTheme.solarBlue)
                : null,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.fullName ?? 'Guest User',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  user?.email ?? 'Sign in to sync your data',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    user?.role.toString().split('.').last.toUpperCase() ?? 'GUEST',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerItemWidget {
  final String title;
  final IconData icon;
  final String path;

  const _DrawerItemWidget({
    required this.title,
    required this.icon,
    required this.path,
  });
}

const _clientDrawerItems = [
  _DrawerItemWidget(title: 'Calculator', icon: Icons.calculate_outlined, path: '/home'),
  _DrawerItemWidget(title: 'Marketplace', icon: Icons.storefront_outlined, path: '/marketplace'),
  _DrawerItemWidget(title: 'My Requests', icon: Icons.assignment_outlined, path: '/requests'),
  _DrawerItemWidget(title: 'Custom Orders', icon: Icons.receipt_long_outlined, path: '/quotations'),
  _DrawerItemWidget(title: 'Service Providers', icon: Icons.handyman_outlined, path: '/providers'),
  _DrawerItemWidget(title: 'Profile Settings', icon: Icons.person_outline, path: '/profile'),
];

const _vendorDrawerItems = [
  _DrawerItemWidget(title: 'Dashboard', icon: Icons.dashboard_outlined, path: '/vendor-dashboard'),
  _DrawerItemWidget(title: 'My Products', icon: Icons.inventory_2_outlined, path: '/marketplace'),
  _DrawerItemWidget(title: 'Profile Settings', icon: Icons.person_outline, path: '/profile'),
];

const _providerDrawerItems = [
  _DrawerItemWidget(title: 'Available Jobs', icon: Icons.work_outline, path: '/provider-jobs'),
  _DrawerItemWidget(title: 'My Services', icon: Icons.dashboard_outlined, path: '/provider-dashboard'),
  _DrawerItemWidget(title: 'Profile Settings', icon: Icons.person_outline, path: '/profile'),
];

class _DrawerItem extends StatelessWidget {
  final _DrawerItemWidget item;

  const _DrawerItem({required this.item});

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).matchedLocation;
    final isActive = location.startsWith(item.path);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: isActive ? AppTheme.energyOrange.withValues(alpha: 0.1) : Colors.transparent,
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.energyOrange.withValues(alpha: 0.2) : AppTheme.solarBlue.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            item.icon,
            color: isActive ? AppTheme.energyOrange : AppTheme.solarBlue,
            size: 20,
          ),
        ),
        title: Text(
          item.title,
          style: TextStyle(
            color: isActive ? AppTheme.energyOrange : AppTheme.textPrimary,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
            fontSize: 15,
          ),
        ),
        onTap: () {
          Navigator.pop(context); // Close drawer
          context.go(item.path);
        },
      ),
    );
  }
}
