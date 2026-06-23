import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../quotation/data/repositories/quotation_repository_impl.dart';
import '../../../quotation/domain/entities/quotation_entity.dart';
import '../../../requests/data/repositories/request_repository_impl.dart';
import '../../../requests/domain/entities/request_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/widgets/quick_animations.dart';

class ProviderJobsPage extends ConsumerStatefulWidget {
  const ProviderJobsPage({super.key});

  @override
  ConsumerState<ProviderJobsPage> createState() => _ProviderJobsPageState();
}

class _ProviderJobsPageState extends ConsumerState<ProviderJobsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider).valueOrNull;
    if (user == null) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    
    if (!user.isServiceProvider) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 56, color: AppTheme.textTertiary),
              const SizedBox(height: 16),
              const Text('Provider access only', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              const Text('This dashboard is only available for service provider accounts.',
                  textAlign: TextAlign.center, style: TextStyle(color: AppTheme.textSecondary)),
              const SizedBox(height: 20),
              ElevatedButton(onPressed: () => context.go('/home'), child: const Text('Go Home')),
            ],
          ),
        ),
      );
    }

    final openRequestsAsync = ref.watch(openRequestsProvider);
    final vendorQuotesAsync = ref.watch(vendorQuotationsProvider(user.uid));
    final inProgressAsync = ref.watch(vendorInProgressProvider(user.uid));

    return Scaffold(
      backgroundColor: AppTheme.backgroundLight,
      appBar: AppBar(
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu_rounded, color: AppTheme.solarBlue),
            onPressed: () {
              ctx.findRootAncestorStateOfType<ScaffoldState>()?.openDrawer();
            },
          ),
        ),
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(gradient: AppTheme.orangeGradient, borderRadius: BorderRadius.circular(8)),
              child: const Icon(Icons.handyman_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Provider Jobs'),
          ],
        ),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          tabs: const [
            Tab(text: 'Requests'),
            Tab(text: 'My Quotes'),
            Tab(text: 'In Progress'),
            Tab(text: 'History'),
          ],
        ),
      ),
      body: Column(
        children: [
          // ── Stats Bar ─────────────────────────────────────────────────
          _buildStatsBar(openRequestsAsync, vendorQuotesAsync, inProgressAsync),
          // ── Tabs ──────────────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                _LeadsTab(vendorId: user.uid),
                _MyQuotesTab(vendorId: user.uid, tabController: _tabs),
                _InProgressTab(vendorId: user.uid),
                _HistoryTab(vendorId: user.uid),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBar(
    AsyncValue<List<RequestEntity>> openAsync,
    AsyncValue<List<QuotationEntity>> quotesAsync,
    AsyncValue<List<RequestEntity>> inProgressAsync,
  ) {
    final leads = openAsync.valueOrNull?.length ?? 0;
    final quotes = quotesAsync.valueOrNull?.where((q) => q.status == QuotationStatus.pending).length ?? 0;
    final accepted = quotesAsync.valueOrNull?.where((q) => q.status == QuotationStatus.accepted).length ?? 0;
    final inProgress = inProgressAsync.valueOrNull?.length ?? 0;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      child: Row(
        children: [
          _StatChip(label: 'Requests', value: '$leads', color: AppTheme.solarBlueLight),
          _StatChip(label: 'Quotes Sent', value: '$quotes', color: AppTheme.goldenYellow),
          _StatChip(label: 'Accepted', value: '$accepted', color: AppTheme.leafGreen),
          _StatChip(label: 'Active Jobs', value: '$inProgress', color: AppTheme.energyOrange),
        ],
      ),
    );
  }
}

// ── Stat Chip ─────────────────────────────────────────────────────────────────
class _StatChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatChip({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.textSecondary),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// ── Leads Tab: open requests from marketplace ─────────────────────────────────
class _LeadsTab extends ConsumerWidget {
  final String vendorId;
  const _LeadsTab({required this.vendorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final requestsAsync = ref.watch(openRequestsProvider);
    return requestsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (requests) {
        if (requests.isEmpty) {
          return const _EmptyState(
            icon: Icons.inbox_outlined,
            title: 'No open requests',
            subtitle: 'New client requests will appear here',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: requests.length,
          itemBuilder: (ctx, i) => QuickFadeSlide(
            index: i,
            child: _RequestLeadCard(request: requests[i], vendorId: vendorId),
          ),
        );
      },
    );
  }
}

// ── My Quotes Tab ─────────────────────────────────────────────────────────────
class _MyQuotesTab extends ConsumerStatefulWidget {
  final String vendorId;
  final TabController tabController;
  const _MyQuotesTab({required this.vendorId, required this.tabController});

  @override
  ConsumerState<_MyQuotesTab> createState() => _MyQuotesTabState();
}

class _MyQuotesTabState extends ConsumerState<_MyQuotesTab>
    with SingleTickerProviderStateMixin {
  late TabController _innerTabs;

  @override
  void initState() {
    super.initState();
    _innerTabs = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _innerTabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allAsync = ref.watch(vendorQuotationsProvider(widget.vendorId));
    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _innerTabs,
            tabs: const [Tab(text: 'Pending'), Tab(text: 'Accepted'), Tab(text: 'Rejected')],
          ),
        ),
        Expanded(
          child: allAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text(e.toString())),
            data: (all) {
              return TabBarView(
                controller: _innerTabs,
                children: [
                  _QuotesList(
                    quotes: all.where((q) => q.status == QuotationStatus.pending).toList(),
                    isVendor: true, emptyLabel: 'No pending quotes',
                  ),
                  _QuotesList(
                    quotes: all.where((q) => q.status == QuotationStatus.accepted).toList(),
                    isVendor: true, emptyLabel: 'No accepted quotes yet',
                  ),
                  _QuotesList(
                    quotes: all.where((q) => q.status == QuotationStatus.rejected || q.status == QuotationStatus.withdrawn).toList(),
                    isVendor: true, emptyLabel: 'No rejected quotes',
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

// ── In Progress Tab ───────────────────────────────────────────────────────────
class _InProgressTab extends ConsumerWidget {
  final String vendorId;
  const _InProgressTab({required this.vendorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(vendorInProgressProvider(vendorId));
    return async.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (requests) {
        if (requests.isEmpty) {
          return const _EmptyState(
            icon: Icons.work_outline,
            title: 'No active jobs',
            subtitle: 'Jobs where clients accepted your quotation appear here',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
          itemCount: requests.length,
          itemBuilder: (ctx, i) => QuickFadeSlide(
            index: i,
            child: _RequestLeadCard(request: requests[i], vendorId: vendorId, showMarkComplete: true),
          ),
        );
      },
    );
  }
}

// ── History Tab ───────────────────────────────────────────────────────────────
class _HistoryTab extends ConsumerWidget {
  final String vendorId;
  const _HistoryTab({required this.vendorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allAsync = ref.watch(vendorQuotationsProvider(vendorId));
    return allAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text(e.toString())),
      data: (all) {
        final completed = all.where((q) => q.status == QuotationStatus.completed).toList();
        if (completed.isEmpty) {
          return const _EmptyState(icon: Icons.history, title: 'No completed jobs', subtitle: 'Completed work history will appear here');
        }
        return _QuotesList(quotes: completed, isVendor: true, emptyLabel: '');
      },
    );
  }
}

// ── Request Lead Card ─────────────────────────────────────────────────────────
class _RequestLeadCard extends ConsumerWidget {
  final RequestEntity request;
  final String vendorId;
  final bool showMarkComplete;

  const _RequestLeadCard({
    required this.request,
    required this.vendorId,
    this.showMarkComplete = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sc = request.status.statusColor;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.dividerLight.withValues(alpha: 0.6)),
        boxShadow: AppTheme.cardShadow,
      ),
      child: InkWell(
        onTap: () => context.push('/requests/${request.id}'),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.solarBlue.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(_typeIcon(request.type), color: AppTheme.solarBlue, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(request.title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        Text(request.type.displayName,
                            style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: sc.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(request.status.displayName,
                        style: TextStyle(color: sc, fontSize: 11, fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(request.description, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 14, color: AppTheme.textTertiary),
                  const SizedBox(width: 4),
                  Text(request.clientName, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  const SizedBox(width: 12),
                  const Icon(Icons.location_on_outlined, size: 14, color: AppTheme.textTertiary),
                  const SizedBox(width: 4),
                  Text(request.city, style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  if (request.systemSizeKw != null) ...[
                    const SizedBox(width: 12),
                    const Icon(Icons.solar_power_outlined, size: 14, color: AppTheme.textTertiary),
                    const SizedBox(width: 4),
                    Text('${request.systemSizeKw!.toStringAsFixed(1)} kW',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                  if (request.budget != null) ...[
                    const SizedBox(width: 12),
                    const Icon(Icons.account_balance_wallet_outlined, size: 14, color: AppTheme.textTertiary),
                    const SizedBox(width: 4),
                    Text('PKR ${_fmt(request.budget!)}',
                        style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary)),
                  ],
                  const Spacer(),
                  Text(DateFormat('dd MMM').format(request.createdAt),
                      style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  if (request.quotationCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppTheme.goldenYellow.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('${request.quotationCount} quote${request.quotationCount > 1 ? 's' : ''} submitted',
                          style: const TextStyle(fontSize: 11, color: AppTheme.goldenYellow, fontWeight: FontWeight.w600)),
                    ),
                  const Spacer(),
                  if (showMarkComplete)
                    TextButton.icon(
                      onPressed: () => _markComplete(context, ref),
                      icon: const Icon(Icons.check_circle_outline, size: 16),
                      label: const Text('Mark Complete'),
                      style: TextButton.styleFrom(foregroundColor: AppTheme.leafGreen),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => context.push('/requests/${request.id}'),
                      icon: const Icon(Icons.send_outlined, size: 16),
                      label: const Text('Submit Quote'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.energyOrange,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _markComplete(BuildContext context, WidgetRef ref) async {
    await ref.read(requestRepositoryProvider).markResolved(request.id);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job marked as complete'), backgroundColor: AppTheme.leafGreen),
      );
    }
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

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

// ── Quotes List ───────────────────────────────────────────────────────────────
class _QuotesList extends ConsumerWidget {
  final List<QuotationEntity> quotes;
  final bool isVendor;
  final String emptyLabel;

  const _QuotesList({required this.quotes, required this.isVendor, required this.emptyLabel});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (quotes.isEmpty) {
      return _EmptyState(icon: Icons.receipt_long_outlined, title: emptyLabel, subtitle: '');
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: quotes.length,
      itemBuilder: (ctx, i) {
        final q = quotes[i];
        final sc = _statusColor(q.status);
        return QuickFadeSlide(
          index: i,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              border: Border.all(color: AppTheme.dividerLight.withValues(alpha: 0.6)),
              boxShadow: AppTheme.cardShadow,
            ),
            child: InkWell(
              onTap: () => context.push('/quotations/${q.id}'),
              borderRadius: BorderRadius.circular(AppTheme.radiusMd),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(isVendor ? q.clientName : q.vendorName,
                              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                          const SizedBox(height: 2),
                          Text('QT-${q.id.substring(0, 8).toUpperCase()}',
                              style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
                          const SizedBox(height: 6),
                          Text('PKR ${_fmt(q.total)}',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppTheme.leafGreen)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: sc.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(q.status.displayName,
                              style: TextStyle(color: sc, fontSize: 11, fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(height: 6),
                        Text(DateFormat('dd MMM').format(q.createdAt),
                            style: const TextStyle(fontSize: 12, color: AppTheme.textTertiary)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Color _statusColor(QuotationStatus s) {
    switch (s) {
      case QuotationStatus.pending: return AppTheme.goldenYellow;
      case QuotationStatus.accepted: return AppTheme.leafGreen;
      case QuotationStatus.rejected: return AppTheme.errorRed;
      case QuotationStatus.withdrawn: return AppTheme.textSecondary;
      case QuotationStatus.completed: return AppTheme.solarBlueLight;
    }
  }

  String _fmt(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(1)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(0)}K';
    return v.toStringAsFixed(0);
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EmptyState({required this.icon, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppTheme.solarBlue.withValues(alpha: 0.06),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 48, color: AppTheme.solarBlue.withValues(alpha: 0.3)),
          ),
          const SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          if (subtitle.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary)),
          ],
        ],
      ),
    );
  }
}
