import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/repositories/request_repository_impl.dart';
import '../../domain/entities/request_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/constants/app_theme.dart';


// Use the provider from the repository; avoid duplicate definition

class RequestDetailPage extends ConsumerWidget {
  final String requestId;
  const RequestDetailPage({super.key, required this.requestId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestAsync = ref.watch(requestDetailProvider(requestId));
    final user = ref.watch(currentUserProvider).valueOrNull;
    final isVendor = user?.role == UserRole.vendor;

    return Scaffold(
      appBar: AppBar(title: const Text('Request Details')),
      body: requestAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.red),
              const SizedBox(height: 8),
              Text(e.toString()),
              TextButton(
                onPressed: () =>
                    ref.invalidate(requestDetailProvider(requestId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (request) => SingleChildScrollView(
          padding: const EdgeInsets.only(top: 16, left: 16, right: 16, bottom: 130),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Status + Type header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_typeIcon(request.type),
                        color: AppTheme.primaryColor, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(request.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge),
                        const SizedBox(height: 2),
                        Text(request.type.displayName,
                            style: TextStyle(color: Colors.grey.shade500)),
                      ],
                    ),
                  ),
                  _StatusPill(status: request.status),
                ],
              ),
              const SizedBox(height: 16),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Details',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      _InfoRow(
                          icon: Icons.person_outline,
                          label: 'Client',
                          value: request.clientName),
                      _InfoRow(
                          icon: Icons.phone_outlined,
                          label: 'Phone',
                          value: request.clientPhone,
                          trailing: IconButton(
                            icon: const Icon(Icons.phone, color: AppTheme.energyOrange, size: 20),
                            onPressed: () async {
                              final url = Uri.parse('tel:${request.clientPhone}');
                              if (await canLaunchUrl(url)) {
                                await launchUrl(url);
                              }
                            },
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                      ),
                      _InfoRow(
                          icon: Icons.location_on_outlined,
                          label: 'Address',
                          value: request.address),
                      _InfoRow(
                          icon: Icons.location_city_outlined,
                          label: 'City',
                          value: request.city),
                      if (request.systemSizeKw != null)
                        _InfoRow(
                            icon: Icons.solar_power_outlined,
                            label: 'System Size',
                            value:
                                '${request.systemSizeKw!.toStringAsFixed(1)} kW'),
                      if (request.preferredDate != null)
                        _InfoRow(
                            icon: Icons.calendar_today_outlined,
                            label: 'Preferred Date',
                            value: request.preferredDate!),
                      _InfoRow(
                          icon: Icons.access_time_outlined,
                          label: 'Submitted',
                          value: DateFormat('dd MMM yyyy, hh:mm a')
                              .format(request.createdAt)),
                      if (request.vendorName != null)
                        _InfoRow(
                            icon: Icons.store_outlined,
                            label: 'Assigned To',
                            value: request.vendorName!),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Description',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Text(request.description,
                          style: TextStyle(
                              color: Colors.grey.shade700,
                              height: 1.5)),
                    ],
                  ),
                ),
              ),

              if (request.vendorResponse != null &&
                  request.vendorResponse!.isNotEmpty) ...[
                const SizedBox(height: 12),
                Card(
                  color: AppTheme.secondaryColor.withOpacity(0.05),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.store_outlined,
                                size: 18, color: AppTheme.secondaryColor),
                            const SizedBox(width: 6),
                            Text('Vendor Response',
                                style: TextStyle(
                                    color: AppTheme.secondaryColor,
                                    fontWeight: FontWeight.w600)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(request.vendorResponse!,
                            style: TextStyle(
                                color: Colors.grey.shade700,
                                height: 1.5)),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 20),

              // Vendor actions for open/quoted requests
              if (isVendor &&
                  (request.status == RequestStatus.open ||
                      request.status == RequestStatus.quoted)) ...[
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showAcceptDialog(context, ref, request, user),
                        icon: const Icon(Icons.thumb_up_outlined, size: 18),
                        label: const Text('Accept Request'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppTheme.solarBlue),
                          foregroundColor: AppTheme.solarBlue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            context.push('/requests/${request.id}/quote'),
                        icon: const Icon(Icons.send_outlined, size: 18),
                        label: const Text('Send Quote'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: AppTheme.energyOrange,
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              // Vendor: mark in progress → resolved
              if (isVendor &&
                  request.vendorId == user?.uid &&
                  request.status == RequestStatus.inProgress) ...[
                ElevatedButton.icon(
                  onPressed: () => _updateStatus(
                      context, ref, RequestStatus.resolved),
                  icon: const Icon(Icons.done_all),
                  label: const Text('Mark as Resolved'),
                  style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.all(14),
                      backgroundColor: AppTheme.secondaryColor),
                ),
              ],

              // Client: cancel open request
              if (!isVendor &&
                  request.clientId == user?.uid &&
                  (request.status == RequestStatus.open ||
                      request.status == RequestStatus.inProgress)) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.all(14)),
                  onPressed: () =>
                      _updateStatus(context, ref, RequestStatus.cancelled),
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Cancel Request'),
                ),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAcceptDialog(BuildContext context, WidgetRef ref,
      RequestEntity request, dynamic user) async {
    final responseCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Accept Request'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Add an optional response to the client:'),
            const SizedBox(height: 12),
            TextField(
              controller: responseCtrl,
              decoration: const InputDecoration(
                  labelText: 'Response (optional)',
                  hintText: 'e.g. I can visit on Tuesday...'),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Accept')),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final result = await ref.read(requestRepositoryProvider).updateStatus(
          request.id,
          RequestStatus.inProgress,
          vendorId: user.uid,
          vendorName: user.businessName ?? user.fullName,
          vendorResponse: responseCtrl.text.trim().isNotEmpty
              ? responseCtrl.text.trim()
              : 'Request accepted. I will be in touch shortly to assist you.',
        );

    if (!context.mounted) return;
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message))),
      (_) {
        ref.invalidate(requestDetailProvider(requestId));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Request accepted!'),
              backgroundColor: Colors.green),
        );
      },
    );
  }

  Future<void> _updateStatus(BuildContext context, WidgetRef ref,
      RequestStatus status) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${status.displayName} Request'),
        content: Text(
            'Are you sure you want to mark this request as ${status.displayName.toLowerCase()}?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirm')),
        ],
      ),
    );
    if (confirmed != true) return;

    final result = await ref
        .read(requestRepositoryProvider)
        .updateStatus(requestId, status);

    if (!context.mounted) return;
    result.fold(
      (f) => ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(f.message))),
      (_) {
        ref.invalidate(requestDetailProvider(requestId));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Status updated to ${status.displayName}'),
            backgroundColor: Colors.green));
      },
    );
  }

  IconData _typeIcon(RequestType type) {
    switch (type) {
      case RequestType.installation: return Icons.construction;
      case RequestType.maintenance: return Icons.build_outlined;
      case RequestType.inspection: return Icons.search;
      case RequestType.consultation: return Icons.support_agent;
      case RequestType.other: return Icons.help_outline;
    }
  }
}

class _StatusPill extends StatelessWidget {
  final RequestStatus status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (status) {
      case RequestStatus.open: color = Colors.blue; break;
      case RequestStatus.quoted: color = Colors.amber; break;
      case RequestStatus.inProgress: color = Colors.orange; break;
      case RequestStatus.resolved: color = Colors.green; break;
      case RequestStatus.cancelled: color = Colors.red; break;
    }
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(status.displayName,
          style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12)),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Widget? trailing;
  const _InfoRow(
      {required this.icon, required this.label, required this.value, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 10),
          SizedBox(
            width: 80,
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, color: Colors.grey.shade500)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}
