import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/widgets/gemini_background.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(currentUserProvider);

    return GeminiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      body: userAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data: (user) {
          if (user == null) {
            return const Center(child: Text('Not authenticated'));
          }
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 220,
                pinned: true,
                leading: Builder(
                  builder: (ctx) => IconButton(
                    icon: const Icon(Icons.menu_rounded, color: Colors.white),
                    onPressed: () {
                      ctx.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
                    },
                  ),
                ),
                flexibleSpace: FlexibleSpaceBar(
                  background: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color(0xFF0B0B1A), // deep dark space
                          Color(0xFF1D144A), // gemini dark violet
                          Color(0xFF4A2574), // gemini purple
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(height: 40),
                        Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            CircleAvatar(
                              radius: 48,
                              backgroundColor: Colors.white.withValues(alpha: 0.15),
                              backgroundImage: user.photoUrl != null
                                  ? CachedNetworkImageProvider(
                                      user.photoUrl!)
                                  : null,
                              child: user.photoUrl == null
                                  ? Text(
                                      user.fullName.isNotEmpty
                                          ? user.fullName[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                          fontSize: 36,
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold),
                                    )
                                  : null,
                            ),
                            GestureDetector(
                              onTap: () => context.push('/profile/edit'),
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: const BoxDecoration(
                                  color: AppTheme.primaryColor,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(Icons.edit,
                                    size: 14, color: Colors.white),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          user.fullName,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: user.isVendor
                                    ? AppTheme.solarBlue
                                    : user.isServiceProvider
                                        ? AppTheme.energyOrange
                                        : AppTheme.leafGreen,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                user.isVendor
                                    ? 'Vendor'
                                    : user.isServiceProvider
                                        ? 'Service Provider'
                                        : 'Client',
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                            if (user.isVerified) ...[
                              const SizedBox(width: 6),
                              const Icon(Icons.verified,
                                  color: Colors.lightBlueAccent,
                                  size: 18),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined,
                        color: Colors.white),
                    onPressed: () => context.push('/profile/edit'),
                  ),
                ],
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Vendor stats
                      if (user.isVendor && user.rating != null)
                        _VendorStatsCard(user: user),

                      // Info card
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Personal Information',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium),
                              const SizedBox(height: 12),
                              _ProfileInfoRow(
                                icon: Icons.email_outlined,
                                label: 'Email',
                                value: user.email,
                              ),
                              const Divider(),
                              _ProfileInfoRow(
                                icon: Icons.phone_outlined,
                                label: 'Phone',
                                value: user.phone.isNotEmpty
                                    ? user.phone
                                    : 'Not set',
                              ),
                              if (user.city != null) ...[
                                const Divider(),
                                _ProfileInfoRow(
                                  icon: Icons.location_city_outlined,
                                  label: 'City',
                                  value: user.city!,
                                ),
                              ],
                              if (user.address != null) ...[
                                const Divider(),
                                _ProfileInfoRow(
                                  icon: Icons.location_on_outlined,
                                  label: 'Address',
                                  value: user.address!,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      // Vendor business info
                      if (user.isVendor &&
                          (user.businessName != null ||
                              user.businessDescription != null)) ...[
                        const SizedBox(height: 12),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Business Information',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium),
                                const SizedBox(height: 12),
                                if (user.businessName != null) ...[
                                  _ProfileInfoRow(
                                    icon: Icons.business_outlined,
                                    label: 'Business',
                                    value: user.businessName!,
                                  ),
                                ],
                                if (user.businessDescription != null) ...[
                                  const Divider(),
                                  Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    child: Text(user.businessDescription!,
                                        style: TextStyle(
                                            color: Colors.grey.shade600,
                                            height: 1.5)),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],

                      const SizedBox(height: 12),

                      // Actions
                      Card(
                        child: Column(
                          children: [
                            _ActionTile(
                              icon: Icons.edit_outlined,
                              label: 'Edit Profile',
                              onTap: () => context.push('/profile/edit'),
                            ),
                            if (!user.isVendor) ...[
                              const Divider(height: 1),
                              _ActionTile(
                                icon: Icons.assignment_outlined,
                                label: user.isServiceProvider ? 'My Jobs & Requests' : 'My Requests',
                                onTap: () => context.go(user.isServiceProvider ? '/provider-jobs' : '/requests'),
                              ),
                            ],
                            if (!user.isVendor && !user.isServiceProvider) ...[
                              const Divider(height: 1),
                              _ActionTile(
                                icon: Icons.receipt_long_outlined,
                                label: 'My Quotations',
                                onTap: () => context.go('/quotations'),
                              ),
                            ],
                            if (user.isVendor) ...[
                              const Divider(height: 1),
                              _ActionTile(
                                icon: Icons.inventory_2_outlined,
                                label: 'My Products',
                                onTap: () => context.go('/marketplace'),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      Card(
                        child: _ActionTile(
                          icon: Icons.logout,
                          label: 'Sign Out',
                          color: Colors.red,
                          onTap: () => _confirmLogout(context, ref),
                        ),
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ));
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authNotifierProvider.notifier).signOut();
    if (context.mounted) context.go('/auth/login');
  }
}

class _VendorStatsCard extends StatelessWidget {
  final UserEntity user;
  const _VendorStatsCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _StatItem(
              value: user.rating?.toStringAsFixed(1) ?? '—',
              label: 'Rating',
              icon: Icons.star,
              color: Colors.amber,
            ),
            Container(width: 1, height: 40, color: Colors.grey.shade200),
            _StatItem(
              value: '${user.totalReviews ?? 0}',
              label: 'Reviews',
              icon: Icons.reviews_outlined,
              color: Colors.blue,
            ),
            Container(width: 1, height: 40, color: Colors.grey.shade200),
            _StatItem(
              value: user.isVerified ? 'Yes' : 'No',
              label: 'Verified',
              icon: Icons.verified_outlined,
              color: user.isVerified
                  ? AppTheme.secondaryColor
                  : Colors.grey,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  const _StatItem({
    required this.value,
    required this.label,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: color)),
        Text(label,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.grey.shade500),
          const SizedBox(width: 12),
          SizedBox(
              width: 64,
              child: Text(label,
                  style: TextStyle(
                      color: Colors.grey.shade500, fontSize: 13))),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.onSurface;
    return ListTile(
      leading: Icon(icon, color: c),
      title: Text(label,
          style: TextStyle(color: c, fontWeight: FontWeight.w500)),
      trailing: Icon(Icons.chevron_right, color: Colors.grey.shade300),
      onTap: onTap,
    );
  }
}
