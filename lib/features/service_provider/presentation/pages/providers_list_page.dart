import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/constants/app_theme.dart';
import '../providers/service_providers_provider.dart';

class ProvidersListPage extends ConsumerWidget {
  const ProvidersListPage({super.key});

  Future<void> _contactProvider(String phone) async {
    if (phone.isEmpty) return;
    final Uri url = Uri.parse('tel:$phone');
    if (await canLaunchUrl(url)) {
      await launchUrl(url);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final providersAsync = ref.watch(serviceProvidersProvider);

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
        title: const Text('Service Providers', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        flexibleSpace: ClipRRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(color: Colors.black.withValues(alpha: 0.2)),
          ),
        ),
      ),
      body: providersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.energyOrange)),
        error: (e, st) => Center(child: Text('Error: $e', style: const TextStyle(color: Colors.white))),
        data: (providers) {
          if (providers.isEmpty) {
            return const Center(child: Text('No service providers found.', style: TextStyle(color: Colors.white)));
          }
          return ListView.builder(
            padding: const EdgeInsets.only(top: 16, bottom: 100, left: 16, right: 16),
            itemCount: providers.length,
            itemBuilder: (context, index) {
              final provider = providers[index];
              final rating = provider.rating ?? 0.0;
              final reviews = provider.totalReviews ?? 0;
              final services = provider.servicesOffered ?? [];
              
              return InkWell(
                onTap: () => context.go('/providers/${provider.uid}'),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: AppTheme.elevatedShadow,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: AppTheme.solarBlue.withValues(alpha: 0.1),
                            backgroundImage: provider.photoUrl != null ? NetworkImage(provider.photoUrl!) : null,
                            child: provider.photoUrl == null
                                ? const Icon(Icons.person, size: 30, color: AppTheme.solarBlue)
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  provider.fullName,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.star, color: Colors.amber, size: 18),
                                    const SizedBox(width: 4),
                                    Text('$rating ($reviews reviews)', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.phone, color: AppTheme.energyOrange),
                            onPressed: () => _contactProvider(provider.phone),
                          ),
                        ],
                      ),
                      if (provider.experience != null && provider.experience!.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Text('Experience', style: TextStyle(fontWeight: FontWeight.bold, color: AppTheme.solarBlueMid, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(provider.experience!, style: TextStyle(color: AppTheme.textPrimary, fontSize: 14)),
                      ],
                      if (services.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: services.map((service) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.goldenYellow.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppTheme.goldenYellow),
                            ),
                            child: Text(service, style: const TextStyle(fontSize: 12, color: AppTheme.textPrimary)),
                          )).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
            },
          );
        },
      ),
    );
  }
}
