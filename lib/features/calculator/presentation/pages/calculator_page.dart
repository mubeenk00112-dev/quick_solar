import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/constants/app_theme.dart';

import '../../../../core/widgets/gemini_background.dart';

import '../../data/appliance_provider.dart';

// Ye class aik 'Model' hai jo Solar Calculator ke nateeje (results) ko store karti hai.
// Isme panels, battery, inverter, aur qeemat waghera ka hisaab save hota hai.
class SolarRecommendation {
  final double totalLoadWatts;
  final double dailyEnergyKwh;
  final double systemSizeKw;
  final int panelsRequired;
  final double batteryCapacityKwh;
  final double inverterSizeKw;
  final double estimatedCostMin;
  final double estimatedCostMax;
  final double tiltAngle;
  final String systemType; // On-grid, Off-grid, ya Hybrid
  final double expectedSavings;
  final String reasoning;

  const SolarRecommendation({
    required this.totalLoadWatts,
    required this.dailyEnergyKwh,
    required this.systemSizeKw,
    required this.panelsRequired,
    required this.batteryCapacityKwh,
    required this.inverterSizeKw,
    required this.estimatedCostMin,
    required this.estimatedCostMax,
    required this.tiltAngle,
    required this.systemType,
    required this.expectedSavings,
    required this.reasoning,
  });
}

// Providers are in appliance_provider.dart

final selectedCityProvider = StateProvider<String>((ref) => 'Default');
final selectedPanelWattsProvider = StateProvider<double>((ref) => 550);

// Ye provider calculate karta hai ke user ko kitne aur kon se solar system ki zaroorat hai
final calculatorResultProvider = Provider<SolarRecommendation?>((ref) {
  // User ne jo appliances (pankhay, ac, light) add ki hain wo get karo
  final appliancesAsync = ref.watch(userAppliancesProvider);
  final appliances = appliancesAsync.valueOrNull ?? [];
  if (appliances.isEmpty) return null; // Agar koi appliance nahi hai tou result khali hoga

  final city = ref.watch(selectedCityProvider);
  final panelWatts = ref.watch(selectedPanelWattsProvider);
  
  // Kis shehar mein sooraj kitni der tak nikalta hai (sun hours)
  final sunHours =
      AppConstants.regionSunHours[city] ??
      AppConstants.regionSunHours['Default']!;

  // Din mein kul kitni bijli istemal hogi
  final totalDailyWh = appliances.fold(0.0, (sum, a) => sum + a.dailyWh);
  
  // Ek hi waqt mein sab se zyada kitna load chalega
  final totalLoadWatts = appliances.fold(
    0.0,
    (sum, a) => sum + a.watts * a.quantity,
  );
  final dailyEnergyKwh = totalDailyWh / 1000;

  // System size with losses (Bijli banane mein jo waste hota hai use shamil karke hisaab)
  final systemSizeKw =
      (dailyEnergyKwh / sunHours) / (1 - AppConstants.systemLossDefault);
  final panelsRequired = (systemSizeKw * 1000 / panelWatts).ceil();

  // Battery (1 day backup, 80% DOD - matlab battery poori tarah discharge na ho)
  final batteryCapacityKwh = dailyEnergyKwh / AppConstants.batteryDodDefault;

  // Inverter (1.25x peak load - Inverter load se thora bara hona chahiye)
  final inverterSizeKw = (totalLoadWatts * 1.25) / 1000;

  // Cost estimate (PKR) - Ye andazatan qeemat nikal raha hai
  final panelCost = panelsRequired * panelWatts * 80; // ~80 PKR/W (1 Watt ki qeemat)
  final batteryCost = batteryCapacityKwh * 50000; // ~50K PKR/kWh
  final inverterCost = inverterSizeKw * 30000; // ~30K PKR/kW
  final installCost = (panelCost + batteryCost + inverterCost) * 0.15; // 15% mazdoori (installation)
  
  final totalMin = panelCost + batteryCost + inverterCost + installCost;
  final totalMax = totalMin * 1.3; // Maximum qeemat 30% zyada ho sakti hai

  // Tilt angle for Pakistan (latitude ~30°N) - Solar panel kis angle pe lagana chahiye
  const latitude = 30.0;
  final tiltAngle = latitude + 5; // Rule of thumb: lat + 5-10 for Pakistan

  // Recommendation Logic
  String systemType;
  String reasoning;
  if (batteryCapacityKwh > 10) {
    systemType = 'Off-Grid System';
    reasoning =
        'High energy demand requiring substantial battery backup. An off-grid system provides complete independence.';
  } else if (batteryCapacityKwh > 3) {
    systemType = 'Hybrid System';
    reasoning =
        'Balanced load with moderate backup needs. A hybrid system ensures power during outages while saving on grid costs.';
  } else {
    systemType = 'On-Grid System';
    reasoning =
        'Low backup requirements. An on-grid system offers the best ROI through net metering without expensive batteries.';
  }

  // Expected Savings per month (PKR) - Assuming 50 PKR per unit
  final expectedSavings = dailyEnergyKwh * 30 * 50;

  return SolarRecommendation(
    totalLoadWatts: totalLoadWatts,
    dailyEnergyKwh: dailyEnergyKwh,
    systemSizeKw: systemSizeKw,
    panelsRequired: panelsRequired,
    batteryCapacityKwh: batteryCapacityKwh,
    inverterSizeKw: inverterSizeKw,
    estimatedCostMin: totalMin,
    estimatedCostMax: totalMax,
    tiltAngle: tiltAngle,
    systemType: systemType,
    expectedSavings: expectedSavings,
    reasoning: reasoning,
  );
});

class CalculatorPage extends ConsumerStatefulWidget {
  const CalculatorPage({super.key});

  @override
  ConsumerState<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends ConsumerState<CalculatorPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GeminiBackground(
      child: SafeArea(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(
            backgroundColor: Colors.white.withValues(
              alpha: 0.45,
            ), // Made slightly white so tabs are visible
            elevation: 0,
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
                  decoration: BoxDecoration(
                    gradient: AppTheme.orangeGradient,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.calculate_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Text('Load Calculator'),
              ],
            ),
            bottom: TabBar(
              controller: _tabController,
              labelColor: AppTheme.solarBlue,
              unselectedLabelColor: AppTheme.textSecondary,
              indicatorColor: AppTheme.energyOrange,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold),
              // Screen pe do tabs (hissay) nazar ayenge
              tabs: const [
                Tab(text: 'Add Appliances'), // Pehla hissa: Cheezein add karne ke liye
                Tab(text: 'Recommendation'), // Doosra hissa: Result dekhne ke liye
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabController,
            children: [
              // Jab Calculate ka button dabaya jaye, tou doosre tab (Result) pe chala jaye
              _ApplianceTab(onCalculate: () => _tabController.animateTo(1)),
              const _RecommendationTab(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplianceTab extends ConsumerWidget {
  final VoidCallback onCalculate;
  const _ApplianceTab({required this.onCalculate});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appliancesAsync = ref.watch(userAppliancesProvider);
    final appliances = appliancesAsync.valueOrNull ?? [];
    final city = ref.watch(selectedCityProvider);

    final totalWatts = appliances.fold(0.0, (s, a) => s + a.watts * a.quantity);
    final totalDailyKwh = appliances.fold(0.0, (s, a) => s + a.dailyWh) / 1000;

    return Column(
      children: [
        // City + Summary bar
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border(
              bottom: BorderSide(
                color: AppTheme.dividerLight.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.backgroundLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.dividerLight),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: AppTheme.solarBlueLight,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: DropdownButton<String>(
                          value: city,
                          isDense: true,
                          isExpanded: true,
                          underline: const SizedBox(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.textPrimary,
                          ),
                          items:
                              AppConstants.regionSunHours.keys
                                  .map(
                                    (c) => DropdownMenuItem(
                                      value: c,
                                      child: Text(c),
                                    ),
                                  )
                                  .toList(),
                          onChanged:
                              (val) =>
                                  ref
                                      .read(selectedCityProvider.notifier)
                                      .state = val!,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              _SummaryChip(
                label: 'Load',
                value: '${totalWatts.toStringAsFixed(0)}W',
                color: AppTheme.energyOrange,
              ),
              const SizedBox(width: 8),
              _SummaryChip(
                label: 'Daily',
                value: '${totalDailyKwh.toStringAsFixed(2)} kWh',
                color: AppTheme.solarBlueLight,
              ),
            ],
          ),
        ),

        // Appliance list
        Expanded(
          child:
              appliances.isEmpty
                  ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppTheme.solarBlue.withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.electrical_services_rounded,
                            size: 48,
                            color: AppTheme.solarBlue.withValues(alpha: 0.3),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'No appliances added',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Add your appliances to calculate system size',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  )
                  : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: appliances.length,
                    itemBuilder:
                        (context, index) => _ApplianceTile(
                          appliance: appliances[index],
                          onEdit:
                              () => _showAddEditDialog(
                                context,
                                ref,
                                appliances[index],
                              ),
                          onDelete:
                              () => ref
                                  .read(applianceNotifierProvider.notifier)
                                  .remove(appliances[index].id),
                        ),
                  ),
        ),

        // Bottom buttons
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
          decoration: BoxDecoration(
            color: Colors.transparent,
            border: Border(
              top: BorderSide(
                color: AppTheme.dividerLight.withValues(alpha: 0.3),
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showAddEditDialog(context, ref, null),
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('Add Appliance'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: appliances.isEmpty ? null : onCalculate,
                  icon: const Icon(Icons.calculate_rounded, size: 20),
                  label: const Text('Calculate'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.energyOrange,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _showAddEditDialog(
    BuildContext context,
    WidgetRef ref,
    ApplianceItem? editItem,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (ctx) => _AddApplianceSheet(
            existing: editItem,
            onSave: (item) {
              if (editItem != null) {
                ref
                    .read(applianceNotifierProvider.notifier)
                    .update(editItem.id, item);
              } else {
                ref.read(applianceNotifierProvider.notifier).add(item);
              }
            },
          ),
    );
  }
}

class _ApplianceTile extends StatelessWidget {
  final ApplianceItem appliance;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ApplianceTile({
    required this.appliance,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.dividerLight.withValues(alpha: 0.3)),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        leading: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppTheme.solarBlue.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.electrical_services_rounded,
            color: AppTheme.solarBlue,
            size: 22,
          ),
        ),
        title: Text(
          appliance.name,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          '${appliance.watts}W × ${appliance.hoursPerDay}h × ${appliance.quantity} unit${appliance.quantity > 1 ? 's' : ''}',
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.leafGreen.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${appliance.dailyWh.toStringAsFixed(0)} Wh',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.leafGreen,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              onPressed: onEdit,
              icon: Icon(
                Icons.edit_outlined,
                size: 18,
                color: AppTheme.textSecondary,
              ),
            ),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(
                Icons.delete_outline,
                size: 18,
                color: AppTheme.errorRed,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddApplianceSheet extends StatefulWidget {
  final ApplianceItem? existing;
  final Function(ApplianceItem) onSave;

  const _AddApplianceSheet({this.existing, required this.onSave});

  @override
  State<_AddApplianceSheet> createState() => _AddApplianceSheetState();
}

class _AddApplianceSheetState extends State<_AddApplianceSheet> {
  late TextEditingController _nameCtrl;
  late TextEditingController _wattsCtrl;
  late TextEditingController _hoursCtrl;
  late TextEditingController _qtyCtrl;
  String? _selectedPreset;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _wattsCtrl = TextEditingController(
      text: widget.existing?.watts.toString() ?? '',
    );
    _hoursCtrl = TextEditingController(
      text: widget.existing?.hoursPerDay.toString() ?? '',
    );
    _qtyCtrl = TextEditingController(
      text: widget.existing?.quantity.toString() ?? '1',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _wattsCtrl.dispose();
    _hoursCtrl.dispose();
    _qtyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 20,
        right: 20,
        top: 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.existing != null ? 'Edit Appliance' : 'Add Appliance',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),

          // Presets
          const Text(
            'Quick Select:',
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children:
                  AppConstants.commonAppliances.entries
                      .map(
                        (e) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ActionChip(
                            label: Text(
                              e.key,
                              style: const TextStyle(fontSize: 12),
                            ),
                            onPressed: () {
                              setState(() => _selectedPreset = e.key);
                              _nameCtrl.text = e.key;
                              _wattsCtrl.text = e.value.toString();
                            },
                            backgroundColor:
                                _selectedPreset == e.key
                                    ? AppTheme.primaryColor.withOpacity(0.15)
                                    : null,
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _nameCtrl,
            decoration: const InputDecoration(labelText: 'Appliance Name'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _wattsCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Watts',
                    suffixText: 'W',
                  ),
                  keyboardType: TextInputType.number,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _hoursCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Hours/Day',
                    suffixText: 'h',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _qtyCtrl,
                  decoration: const InputDecoration(labelText: 'Qty'),
                  keyboardType: TextInputType.number,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              final name = _nameCtrl.text.trim();
              final watts = double.tryParse(_wattsCtrl.text) ?? 0;
              final hours = double.tryParse(_hoursCtrl.text) ?? 0;
              final qty = int.tryParse(_qtyCtrl.text) ?? 1;
              if (name.isEmpty || watts <= 0 || hours <= 0) return;
              widget.onSave(
                ApplianceItem(
                  name: name,
                  watts: watts,
                  hoursPerDay: hours,
                  quantity: qty,
                ),
              );
              Navigator.pop(context);
            },
            child: const Text('Save Appliance'),
          ),
          const SizedBox(height: 16),
          if (MediaQuery.of(context).viewInsets.bottom == 0)
            const SizedBox(height: 90),
        ],
      ),
    );
  }
}

class _RecommendationTab extends ConsumerWidget {
  const _RecommendationTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(calculatorResultProvider);

    if (result == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.solar_power, size: 72, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text(
              'Add appliances first',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            const Text(
              'Go to the Appliances tab and add your home appliances',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Hero card
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: AppTheme.heroGradient,
              borderRadius: BorderRadius.circular(AppTheme.radiusLg),
              boxShadow: [
                BoxShadow(
                  color: AppTheme.solarBlue.withValues(alpha: 0.3),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.wb_sunny_rounded,
                    color: Colors.amber,
                    size: 36,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    result.systemType,
                    style: const TextStyle(
                      color: Colors.amber,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${result.systemSizeKw.toStringAsFixed(1)} kW',
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -1,
                  ),
                ),
                const Text(
                  'Recommended System Size',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 16,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _HeroStat(
                        label: 'Daily Energy',
                        value:
                            '${result.dailyEnergyKwh.toStringAsFixed(2)} kWh',
                      ),
                      Container(
                        width: 1,
                        height: 30,
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      _HeroStat(
                        label: 'Peak Load',
                        value: '${result.totalLoadWatts.toStringAsFixed(0)} W',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Specifications
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'System Components',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  _SpecRow(
                    icon: Icons.solar_power,
                    color: Colors.orange,
                    label: 'Solar Panels',
                    value: '${result.panelsRequired} panels',
                    sub: '(550W each)',
                  ),
                  const Divider(),
                  _SpecRow(
                    icon: Icons.battery_charging_full,
                    color: Colors.green,
                    label: 'Battery Bank',
                    value:
                        '${result.batteryCapacityKwh.toStringAsFixed(1)} kWh',
                    sub: '(1 day backup)',
                  ),
                  const Divider(),
                  _SpecRow(
                    icon: Icons.electrical_services,
                    color: Colors.blue,
                    label: 'Inverter Size',
                    value: '${result.inverterSizeKw.toStringAsFixed(1)} kW',
                    sub: '(with safety margin)',
                  ),
                  const Divider(),
                  _SpecRow(
                    icon: Icons.rotate_90_degrees_ccw,
                    color: Colors.purple,
                    label: 'Panel Tilt Angle',
                    value: '${result.tiltAngle.toStringAsFixed(0)}°',
                    sub: '(optimal for Pakistan)',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Recommendation Reasoning
          Card(
            color: AppTheme.primaryColor.withOpacity(0.05),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: AppTheme.primaryColor.withOpacity(0.2)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: AppTheme.primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Why ${result.systemType}?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    result.reasoning,
                    style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Expected Monthly Savings',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            fontSize: 13,
                          ),
                        ),
                        Text(
                          'PKR ${_formatMoney(result.expectedSavings)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.leafGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Cost estimate
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Estimated Cost',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Min Estimate'),
                      Text(
                        'PKR ${_formatMoney(result.estimatedCostMin)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.leafGreen,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Max Estimate'),
                      Text(
                        'PKR ${_formatMoney(result.estimatedCostMax)}',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.energyOrange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '* Estimates include panels, batteries, inverter & installation. Prices vary by brand.',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          ElevatedButton.icon(
            onPressed: () => context.push('/marketplace'),
            icon: const Icon(Icons.storefront),
            label: const Text('Browse Products in Marketplace'),
            style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(16)),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => context.push('/requests'),
            icon: const Icon(Icons.receipt_long),
            label: const Text('Request Quotation from Vendors'),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.all(16)),
          ),
        ],
      ),
    );
  }

  String _formatMoney(double amount) {
    if (amount >= 1000000) return '${(amount / 1000000).toStringAsFixed(1)}M';
    if (amount >= 1000) return '${(amount / 1000).toStringAsFixed(0)}K';
    return amount.toStringAsFixed(0);
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class _SpecRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String sub;

  const _SpecRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  sub,
                  style: TextStyle(fontSize: 11, color: AppTheme.textSecondary),
                ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 15,
              color: AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: color,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
