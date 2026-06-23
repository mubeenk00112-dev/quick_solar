import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../data/repositories/quotation_repository_impl.dart';
import '../../domain/entities/quotation_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../../core/constants/app_theme.dart';

// Ye provider backend (Firebase) se quotation ka mukammal data (details) lata hai
final quotationDetailProvider = FutureProvider.family<QuotationEntity, String>((
  ref,
  id,
) async {
  final repo = ref.watch(quotationRepositoryProvider);
  final result = await repo.getById(id);
  return result.fold((f) => throw f.message, (q) => q);
});

class QuotationDetailPage extends ConsumerWidget {
  final String quotationId;
  const QuotationDetailPage({super.key, required this.quotationId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quotationAsync = ref.watch(quotationDetailProvider(quotationId));
    final user = ref.watch(currentUserProvider).valueOrNull;
    final isVendor = user?.role == UserRole.vendor;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Quotation Details'),
        actions: [
          // Share karne ka button (WhatsApp, Email waghera par bhejne ke liye)
          quotationAsync.maybeWhen(
            data:
                (q) => IconButton(
                  icon: const Icon(Icons.share_outlined),
                  onPressed: () => _shareQuotation(context, q),
                ),
            orElse: () => const SizedBox.shrink(),
          ),
          // PDF download karne ka button
          quotationAsync.maybeWhen(
            data:
                (q) => IconButton(
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  onPressed: () => _downloadPdf(context, q),
                ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: quotationAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(e.toString())),
        data:
            (quotation) => SingleChildScrollView(
              padding: const EdgeInsets.only(
                top: 16,
                left: 16,
                right: 16,
                bottom: 130,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status Banner
                  _StatusBanner(status: quotation.status),
                  const SizedBox(height: 16),

                  // Header card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'QT-${quotation.id.substring(0, 8).toUpperCase()}',
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                DateFormat(
                                  'dd MMM yyyy',
                                ).format(quotation.createdAt),
                                style: TextStyle(color: Colors.grey.shade500),
                              ),
                            ],
                          ),
                          const Divider(height: 20),
                          _DetailRow(
                            label: 'Client',
                            value: quotation.clientName,
                          ),
                          _DetailRow(
                            label: 'Email',
                            value: quotation.clientEmail,
                          ),
                          _DetailRow(
                            label: 'Phone',
                            value: quotation.clientPhone,
                          ),
                          _DetailRow(
                            label: 'Vendor',
                            value: quotation.vendorName,
                          ),
                          if (quotation.address != null)
                            _DetailRow(
                              label: 'Address',
                              value: quotation.address!,
                            ),
                          if (quotation.city != null)
                            _DetailRow(label: 'City', value: quotation.city!),
                          if (quotation.systemSizeKw != null)
                            _DetailRow(
                              label: 'System Size',
                              value:
                                  '${quotation.systemSizeKw!.toStringAsFixed(1)} kW',
                            ),
                          if (quotation.validUntil != null)
                            _DetailRow(
                              label: 'Valid Until',
                              value: DateFormat(
                                'dd MMM yyyy',
                              ).format(quotation.validUntil!),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Items
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Products',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          ...quotation.items.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.productName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          item.productBrand,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '× ${item.quantity}',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'PKR ${_fmt(item.totalPrice)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(),
                          _TotalRow(
                            label: 'Subtotal',
                            value: _fmt(quotation.subtotal),
                          ),
                          if (quotation.taxAmount > 0)
                            _TotalRow(
                              label:
                                  'Tax (${quotation.taxPercent.toStringAsFixed(0)}%)',
                              value: _fmt(quotation.taxAmount),
                            ),
                          if (quotation.discount > 0)
                            _TotalRow(
                              label: 'Discount',
                              value: '-${_fmt(quotation.discount)}',
                              isDiscount: true,
                            ),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Total',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                'PKR ${_fmt(quotation.total)}',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: AppTheme.secondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (quotation.notes != null &&
                      quotation.notes!.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notes',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              quotation.notes!,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  // Client actions (Accept/Reject Quotation)
                  // Agar user Client hai aur quotation uski apni hai, aur status "pending" hai tou usay Accept/Reject karne ka option milega (sirf tab agar Vendor ne bheji ho)
                  if (!isVendor &&
                      quotation.clientId == user?.uid &&
                      quotation.status == QuotationStatus.pending &&
                      quotation.requestId.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                            ),
                            onPressed:
                                () => _updateStatus(
                                  context,
                                  ref,
                                  QuotationStatus.rejected,
                                ), // Reject karna
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Reject'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.secondaryColor,
                            ),
                            onPressed:
                                () => _updateStatus(
                                  context,
                                  ref,
                                  QuotationStatus.accepted,
                                ), // Accept karna
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Accept Quote'),
                          ),
                        ),
                      ],
                    ),
                  ],

                  // Vendor actions (Accept/Reject Direct Order from Client)
                  if (isVendor &&
                      quotation.vendorId == user?.uid &&
                      quotation.status == QuotationStatus.pending &&
                      (quotation.requestId.isEmpty)) ...[
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                            ),
                            onPressed:
                                () => _updateStatus(
                                  context,
                                  ref,
                                  QuotationStatus.rejected,
                                ),
                            icon: const Icon(Icons.close, size: 18),
                            label: const Text('Reject Order'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.secondaryColor,
                            ),
                            onPressed:
                                () => _updateStatus(
                                  context,
                                  ref,
                                  QuotationStatus.accepted,
                                ),
                            icon: const Icon(Icons.check, size: 18),
                            label: const Text('Accept Order'),
                          ),
                        ),
                      ],
                    ),
                  ],

                  if (isVendor &&
                      quotation.vendorId == user?.uid &&
                      quotation.status == QuotationStatus.accepted) ...[
                    const SizedBox(height: 20),
                    ElevatedButton.icon(
                      onPressed:
                          () => _updateStatus(
                            context,
                            ref,
                            QuotationStatus.completed,
                          ),
                      icon: const Icon(Icons.done_all),
                      label: const Text('Mark as Completed'),
                    ),
                  ],

                  const SizedBox(height: 32),
                ],
              ),
            ),
      ),
    );
  }

  // Quotation ka status (Accept, Reject, Completed) update karne ka function
  Future<void> _updateStatus(
    BuildContext context,
    WidgetRef ref,
    QuotationStatus status,
  ) async {
    // Faisla lene se pehle user se confirmation pucho
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('${status.displayName} Quotation'),
            content: Text(
              'Are you sure you want to ${status.name} this quotation?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
    );
    if (confirmed != true) return;

    final result = await ref
        .read(quotationRepositoryProvider)
        .updateStatus(quotationId, status);
    if (!context.mounted) return;
    result.fold(
      (f) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(f.message))),
      (_) {
        ref.invalidate(quotationDetailProvider(quotationId));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Quotation ${status.displayName.toLowerCase()}'),
            backgroundColor: Colors.green,
          ),
        );
      },
    );
  }

  // Quotation ko PDF ki shakal mein save/download karne ka function
  Future<void> _downloadPdf(BuildContext context, QuotationEntity q) async {
    final pdf = pw.Document(); // PDF document banaya
    final df = DateFormat('dd MMM yyyy');

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4, // A4 size ka safha (page)
        build:
            (pw.Context ctx) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'SOLAR PLANNER',
                          style: pw.TextStyle(
                            fontSize: 22,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Solar Planning & Vendor Marketplace',
                          style: const pw.TextStyle(
                            fontSize: 11,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'QUOTATION',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.orange800,
                          ),
                        ),
                        pw.Text(
                          'QT-${q.id.substring(0, 8).toUpperCase()}',
                          style: const pw.TextStyle(fontSize: 12),
                        ),
                        pw.Text(
                          df.format(q.createdAt),
                          style: const pw.TextStyle(fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Divider(),
                pw.SizedBox(height: 12),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Bill To:',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(q.clientName),
                          pw.Text(q.clientEmail),
                          pw.Text(q.clientPhone),
                          if (q.address != null) pw.Text(q.address!),
                          if (q.city != null) pw.Text(q.city!),
                        ],
                      ),
                    ),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'From:',
                            style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(q.vendorName),
                          if (q.systemSizeKw != null)
                            pw.Text(
                              'System Size: ${q.systemSizeKw!.toStringAsFixed(1)} kW',
                            ),
                          if (q.validUntil != null)
                            pw.Text('Valid Until: ${df.format(q.validUntil!)}'),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 20),
                pw.Table(
                  border: pw.TableBorder.all(color: PdfColors.grey300),
                  columnWidths: {
                    0: const pw.FlexColumnWidth(4),
                    1: const pw.FlexColumnWidth(1),
                    2: const pw.FlexColumnWidth(2),
                    3: const pw.FlexColumnWidth(2),
                  },
                  children: [
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.orange800,
                      ),
                      children:
                          ['Product', 'Qty', 'Unit Price', 'Total']
                              .map(
                                (h) => pw.Padding(
                                  padding: const pw.EdgeInsets.all(8),
                                  child: pw.Text(
                                    h,
                                    style: pw.TextStyle(
                                      color: PdfColors.white,
                                      fontWeight: pw.FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                    ...q.items.map(
                      (item) => pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  item.productName,
                                  style: const pw.TextStyle(fontSize: 11),
                                ),
                                pw.Text(
                                  item.productBrand,
                                  style: const pw.TextStyle(
                                    fontSize: 9,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(
                              '${item.quantity}',
                              style: const pw.TextStyle(fontSize: 11),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(
                              'PKR ${_fmt(item.unitPrice)}',
                              style: const pw.TextStyle(fontSize: 11),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(
                              'PKR ${_fmt(item.totalPrice)}',
                              style: const pw.TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 12),
                pw.Align(
                  alignment: pw.Alignment.centerRight,
                  child: pw.Container(
                    width: 200,
                    child: pw.Column(
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text('Subtotal:'),
                            pw.Text('PKR ${_fmt(q.subtotal)}'),
                          ],
                        ),
                        if (q.discount > 0) ...[
                          pw.SizedBox(height: 4),
                          pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text('Discount:'),
                              pw.Text('-PKR ${_fmt(q.discount)}'),
                            ],
                          ),
                        ],
                        pw.Divider(),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              'TOTAL:',
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            pw.Text(
                              'PKR ${_fmt(q.total)}',
                              style: pw.TextStyle(
                                fontWeight: pw.FontWeight.bold,
                                fontSize: 13,
                                color: PdfColors.green800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (q.notes != null && q.notes!.isNotEmpty) ...[
                  pw.SizedBox(height: 16),
                  pw.Text(
                    'Notes:',
                    style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    q.notes!,
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ],
            ),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'quotation_${q.id.substring(0, 8)}.pdf',
    );
  }

  Future<void> _shareQuotation(BuildContext context, QuotationEntity q) async {
    final text = '''
SOLAR PLANNER — QUOTATION
QT-${q.id.substring(0, 8).toUpperCase()}

Client: ${q.clientName}
Vendor: ${q.vendorName}
Date: ${DateFormat('dd MMM yyyy').format(q.createdAt)}

Products:
${q.items.map((i) => '  • ${i.productName} x${i.quantity} = PKR ${_fmt(i.totalPrice)}').join('\n')}

Total: PKR ${_fmt(q.total)}
Status: ${q.status.displayName}
''';
    await Share.share(
      text,
      subject: 'Solar Quotation QT-${q.id.substring(0, 8).toUpperCase()}',
    );
  }

  String _fmt(double price) {
    if (price >= 1000000) return '${(price / 1000000).toStringAsFixed(1)}M';
    if (price >= 1000) return '${(price / 1000).toStringAsFixed(0)}K';
    return price.toStringAsFixed(0);
  }
}

class _StatusBanner extends StatelessWidget {
  final QuotationStatus status;
  const _StatusBanner({required this.status});

  @override
  Widget build(BuildContext context) {
    Color color;
    IconData icon;
    switch (status) {
      case QuotationStatus.pending:
        color = Colors.orange;
        icon = Icons.hourglass_empty;
        break;
      case QuotationStatus.accepted:
        color = Colors.green;
        icon = Icons.check_circle_outline;
        break;
      case QuotationStatus.rejected:
        color = Colors.red;
        icon = Icons.cancel_outlined;
        break;
      case QuotationStatus.completed:
        color = Colors.blue;
        icon = Icons.done_all;
        break;
      case QuotationStatus.withdrawn:
        color = Colors.grey;
        icon = Icons.cancel;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Text(
            status.displayName,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isDiscount;
  const _TotalRow({
    required this.label,
    required this.value,
    this.isDiscount = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          Text(
            'PKR $value',
            style: TextStyle(color: isDiscount ? Colors.red : null),
          ),
        ],
      ),
    );
  }
}
