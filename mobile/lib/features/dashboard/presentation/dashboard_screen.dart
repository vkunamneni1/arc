import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'dart:math';
import '../../../core/theme/arc_design_system.dart';

// Energy state provider
final energyStateProvider = StateNotifierProvider<EnergyStateNotifier, EnergyState>((ref) {
  return EnergyStateNotifier();
});

class EnergyState {
  final double solarProduction;
  final double gridPower;
  final double batteryLevel;
  final double batteryPower;
  final double homeUsage;
  final bool isExporting;
  final List<double> hourlyProduction;
  final List<double> hourlyConsumption;
  final double dailyProduced;
  final double dailyConsumed;
  final double dailySavings;

  EnergyState({
    this.solarProduction = 0,
    this.gridPower = 0,
    this.batteryLevel = 0,
    this.batteryPower = 0,
    this.homeUsage = 0,
    this.isExporting = false,
    this.hourlyProduction = const [],
    this.hourlyConsumption = const [],
    this.dailyProduced = 0,
    this.dailyConsumed = 0,
    this.dailySavings = 0,
  });

  EnergyState copyWith({
    double? solarProduction,
    double? gridPower,
    double? batteryLevel,
    double? batteryPower,
    double? homeUsage,
    bool? isExporting,
    List<double>? hourlyProduction,
    List<double>? hourlyConsumption,
    double? dailyProduced,
    double? dailyConsumed,
    double? dailySavings,
  }) {
    return EnergyState(
      solarProduction: solarProduction ?? this.solarProduction,
      gridPower: gridPower ?? this.gridPower,
      batteryLevel: batteryLevel ?? this.batteryLevel,
      batteryPower: batteryPower ?? this.batteryPower,
      homeUsage: homeUsage ?? this.homeUsage,
      isExporting: isExporting ?? this.isExporting,
      hourlyProduction: hourlyProduction ?? this.hourlyProduction,
      hourlyConsumption: hourlyConsumption ?? this.hourlyConsumption,
      dailyProduced: dailyProduced ?? this.dailyProduced,
      dailyConsumed: dailyConsumed ?? this.dailyConsumed,
      dailySavings: dailySavings ?? this.dailySavings,
    );
  }
}

class EnergyStateNotifier extends StateNotifier<EnergyState> {
  Timer? _timer;
  final Random _random = Random();

  EnergyStateNotifier() : super(EnergyState(
    solarProduction: 4.2,
    gridPower: -0.8,
    batteryLevel: 78,
    batteryPower: 1.2,
    homeUsage: 3.2,
    isExporting: true,
    hourlyProduction: List.generate(24, (i) => _generateHourlyProd(i)),
    hourlyConsumption: List.generate(24, (i) => 1.5 + Random().nextDouble() * 2),
    dailyProduced: 28.4,
    dailyConsumed: 18.6,
    dailySavings: 12.40,
  )) {
    _startSimulation();
  }

  static double _generateHourlyProd(int hour) {
    if (hour < 6 || hour > 20) return 0;
    final peak = 13;
    final diff = (hour - peak).abs();
    return max(0, 5.0 - diff * 0.7 + Random().nextDouble() * 0.5);
  }

  void _startSimulation() {
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      final hour = DateTime.now().hour;
      final newSolar = _generateHourlyProd(hour) + _random.nextDouble() * 0.3;
      final newUsage = 2.0 + _random.nextDouble() * 2;
      final netFlow = newSolar - newUsage;
      
      state = state.copyWith(
        solarProduction: newSolar,
        homeUsage: newUsage,
        gridPower: netFlow > 0 ? -netFlow * 0.5 : netFlow.abs(),
        batteryPower: netFlow > 0 ? netFlow * 0.5 : -0.5,
        batteryLevel: (state.batteryLevel + (_random.nextDouble() - 0.4) * 1).clamp(20, 100),
        isExporting: netFlow > 0,
        dailyProduced: state.dailyProduced + newSolar * 0.001,
        dailyConsumed: state.dailyConsumed + newUsage * 0.001,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final energy = ref.watch(energyStateProvider);
    
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              _buildLiveStatus(context, energy),
              const SizedBox(height: 16),
              _buildEnergyFlowCard(context, energy),
              const SizedBox(height: 16),
              _buildStatsRow(context, energy),
              const SizedBox(height: 16),
              _buildProductionChart(context, energy),
              const SizedBox(height: 16),
              _buildQuickActions(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good Morning' : hour < 18 ? 'Good Afternoon' : 'Good Evening';
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              greeting,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: ARCColors.textSecondary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Energy Dashboard',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: ARCColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ARCColors.surfaceBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: ARCColors.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'System Online',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: ARCColors.success,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLiveStatus(BuildContext context, EnergyState energy) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: energy.isExporting 
            ? [ARCColors.accent.withOpacity(0.15), ARCColors.accent.withOpacity(0.05)]
            : [ARCColors.warning.withOpacity(0.15), ARCColors.warning.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: energy.isExporting ? ARCColors.accent.withOpacity(0.3) : ARCColors.warning.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          Icon(
            energy.isExporting ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            color: energy.isExporting ? ARCColors.accent : ARCColors.warning,
            size: 32,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  energy.isExporting ? 'Exporting to Grid' : 'Importing from Grid',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: energy.isExporting ? ARCColors.accent : ARCColors.warning,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  energy.isExporting 
                    ? 'Generating surplus energy'
                    : 'Using grid power to supplement',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Text(
            '${energy.gridPower.abs().toStringAsFixed(1)} kW',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
              color: energy.isExporting ? ARCColors.accent : ARCColors.warning,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnergyFlowCard(BuildContext context, EnergyState energy) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ARCColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Live Energy Flow',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildEnergySource(
                context,
                Icons.wb_sunny_rounded,
                'Solar',
                '${energy.solarProduction.toStringAsFixed(1)} kW',
                ARCColors.solar,
              ),
              _buildFlowIndicator(energy.solarProduction > 0),
              _buildEnergySource(
                context,
                Icons.home_rounded,
                'Home',
                '${energy.homeUsage.toStringAsFixed(1)} kW',
                ARCColors.consumption,
              ),
              _buildFlowIndicator(energy.gridPower != 0, reverse: energy.gridPower > 0),
              _buildEnergySource(
                context,
                Icons.electrical_services_rounded,
                'Grid',
                '${energy.gridPower.abs().toStringAsFixed(1)} kW',
                ARCColors.grid,
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Battery indicator
          _buildBatteryStatus(context, energy),
        ],
      ),
    );
  }

  Widget _buildEnergySource(BuildContext context, IconData icon, String label, String value, Color color) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildFlowIndicator(bool active, {bool reverse = false}) {
    return SizedBox(
      width: 40,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (i) {
          final idx = reverse ? 2 - i : i;
          return AnimatedContainer(
            duration: Duration(milliseconds: 300 + idx * 100),
            width: 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: active 
                ? ARCColors.primary.withOpacity(0.3 + idx * 0.25)
                : ARCColors.surfaceBorder,
            ),
          );
        }),
      ),
    );
  }

  Widget _buildBatteryStatus(BuildContext context, EnergyState energy) {
    final isCharging = energy.batteryPower > 0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: CircularProgressIndicator(
                  value: energy.batteryLevel / 100,
                  strokeWidth: 4,
                  backgroundColor: ARCColors.surfaceBorder,
                  valueColor: AlwaysStoppedAnimation(
                    energy.batteryLevel > 20 ? ARCColors.battery : ARCColors.error,
                  ),
                ),
              ),
              Icon(
                isCharging ? Icons.battery_charging_full_rounded : Icons.battery_std_rounded,
                color: energy.batteryLevel > 20 ? ARCColors.battery : ARCColors.error,
                size: 24,
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Battery Storage',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 4),
                Text(
                  '${energy.batteryLevel.toStringAsFixed(0)}% • ${isCharging ? "Charging" : "Discharging"} ${energy.batteryPower.abs().toStringAsFixed(1)} kW',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isCharging ? ARCColors.accent.withOpacity(0.15) : ARCColors.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isCharging ? '+${energy.batteryPower.toStringAsFixed(1)} kW' : '-${energy.batteryPower.abs().toStringAsFixed(1)} kW',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: isCharging ? ARCColors.accent : ARCColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, EnergyState energy) {
    return Row(
      children: [
        Expanded(child: _buildStatCard(context, 'Produced', '${energy.dailyProduced.toStringAsFixed(1)} kWh', Icons.wb_sunny_rounded, ARCColors.solar)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(context, 'Consumed', '${energy.dailyConsumed.toStringAsFixed(1)} kWh', Icons.bolt_rounded, ARCColors.consumption)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard(context, 'Saved', '\$${energy.dailySavings.toStringAsFixed(2)}', Icons.savings_rounded, ARCColors.accent)),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ARCColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 12),
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildProductionChart(BuildContext context, EnergyState energy) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: ARCColors.surfaceBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Today\'s Production', style: Theme.of(context).textTheme.titleMedium),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: ARCColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('Live', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: ARCColors.accent)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 120,
            child: CustomPaint(
              size: const Size(double.infinity, 120),
              painter: _ChartPainter(energy.hourlyProduction),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('6am', style: Theme.of(context).textTheme.labelSmall),
              Text('12pm', style: Theme.of(context).textTheme.labelSmall),
              Text('6pm', style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quick Actions', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildActionCard(context, 'Optimize', Icons.auto_fix_high_rounded, ARCColors.primary)),
            const SizedBox(width: 12),
            Expanded(child: _buildActionCard(context, 'Schedule', Icons.schedule_rounded, ARCColors.accent)),
            const SizedBox(width: 12),
            Expanded(child: _buildActionCard(context, 'Report', Icons.assessment_rounded, ARCColors.solar)),
          ],
        ),
      ],
    );
  }

  Widget _buildActionCard(BuildContext context, String label, IconData icon, Color color) {
    return InkWell(
      onTap: () => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$label action triggered')),
      ),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ARCColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: ARCColors.surfaceBorder),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 8),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> data;
  _ChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final paint = Paint()
      ..color = ARCColors.solar
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [ARCColors.solar.withOpacity(0.3), ARCColors.solar.withOpacity(0.0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final maxValue = data.reduce(max);
    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final normalizedY = maxValue > 0 ? data[i] / maxValue : 0;
      final y = size.height - (normalizedY * size.height * 0.85);

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
