import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../data/repositories/quotation_repository_impl.dart';
import '../../domain/entities/quotation_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/widgets/gemini_background.dart';

class QuotationsPage extends ConsumerWidget {
  const QuotationsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final isVendor = user.role == UserRole.vendor;
    final quotationsAsync = isVendor
        ? ref.watch(vendorQuotationsProvider(user.uid))
        : ref.watch(clientQuotationsProvider(user.uid));

    return GeminiBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppTheme.solarBlue),
            onPressed: () {
              ctx.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
            },
          ),
        ),
        title: Text(isVendor ? 'Vendor Orders' : 'My Custom Orders'),
      ),
      floatingActionButton: !isVendor
          ? Padding(
              padding: const EdgeInsets.only(bottom: 110),
              child: FloatingActionButton.extended(
                onPressed: () => context.push('/quotations/create'),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Place Order'),
                backgroundColor: AppTheme.solarBlue,
              ),
            )
          : null,
      body: quotationsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) {
          final isOffline = e.toString().toLowerCase().contains('offline') ||
              e.toString().toLowerCase().contains('unavailable');
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.errorRed.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isOffline ? Icons.cloud_off_rounded : Icons.error_outline_rounded,
                      size: 40,
                      color: AppTheme.errorRed,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    isOffline ? 'Connection Offline' : 'Error Occurred',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.solarBlue,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isOffline
                        ? 'Failed to connect to server. Please check your internet connection or VPN and try again.'
                        : e.toString(),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 140,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        if (isVendor) {
                          ref.invalidate(vendorQuotationsProvider(user.uid));
                        } else {
                          ref.invalidate(clientQuotationsProvider(user.uid));
                        }
                      },
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        data: (quotations) {
          if (quotations.isEmpty) {
            return _EmptyQuotations(isVendor: isVendor);
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
            itemCount: quotations.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _QuotationTile(
              quotation: quotations[index],
              isVendor: isVendor,
              onTap: () =>
                  context.push('/quotations/${quotations[index].id}'),
            ),
          );
        },
      ),
    ));
  }
}

class _QuotationTile extends StatelessWidget {
  final QuotationEntity quotation;
  final bool isVendor;
  final VoidCallback onTap;

  const _QuotationTile({
    required this.quotation,
    required this.isVendor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _statusColor(quotation.status);
    final df = DateFormat('dd MMM yyyy');

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isVendor
                              ? quotation.clientName
                              : quotation.vendorName,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'QT-${quotation.id.substring(0, 8).toUpperCase()}',
                          style: TextStyle(
                              fontSize: 12, color: Colors.grey.shade500),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      quotation.status.displayName,
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _InfoChip(
                    icon: Icons.inventory_2_outlined,
                    label: '${quotation.items.length} item${quotation.items.length > 1 ? 's' : ''}',
                  ),
                  const SizedBox(width: 8),
                  if (quotation.systemSizeKw != null)
                    _InfoChip(
                      icon: Icons.solar_power_outlined,
                      label: '${quotation.systemSizeKw!.toStringAsFixed(1)} kW',
                    ),
                  const Spacer(),
                  Text(
                    'PKR ${_fmt(quotation.total)}',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppTheme.secondaryColor),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.calendar_today_outlined,
                      size: 13, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(
                    df.format(quotation.createdAt),
                    style: TextStyle(
                        fontSize: 12, color: Colors.grey.shade500),
                  ),
                  if (quotation.validUntil != null) ...[
                    const SizedBox(width: 12),
                    Icon(Icons.timer_outlined,
                        size: 13, color: Colors.grey.shade500),
                    const SizedBox(width: 4),
                    Text(
                      'Valid till ${df.format(quotation.validUntil!)}',
                      style: TextStyle(
                          fontSize: 12, color: Colors.grey.shade500),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _statusColor(QuotationStatus status) {
    switch (status) {
      case QuotationStatus.pending:
        return Colors.orange;
      case QuotationStatus.accepted:
        return Colors.green;
      case QuotationStatus.rejected:
        return Colors.red;
      case QuotationStatus.completed:
        return Colors.blue;
      case QuotationStatus.withdrawn:
        return Colors.grey;
    }
  }

  String _fmt(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.grey.shade600),
          const SizedBox(width: 4),
          Text(label,
              style:
                  TextStyle(fontSize: 12, color: Colors.grey.shade700)),
        ],
      ),
    );
  }
}

class _EmptyQuotations extends StatelessWidget {
  final bool isVendor;
  const _EmptyQuotations({required this.isVendor});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.receipt_long_outlined,
              size: 72, color: Colors.grey.shade300),
          const SizedBox(height: 16),
          Text(
            isVendor ? 'No quotations received yet' : 'No quotations yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            isVendor
                ? 'Quotation requests from clients will appear here'
                : 'Request a quotation from a vendor to get started',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}
