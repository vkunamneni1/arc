import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'dart:math';
import '../../../core/theme/arc_design_system.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// STATE MANAGEMENT
// ═══════════════════════════════════════════════════════════════════════════════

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
  final NeuralPrediction prediction;
  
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
    this.prediction = const NeuralPrediction(),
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
    NeuralPrediction? prediction,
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
      prediction: prediction ?? this.prediction,
    );
  }
}

class NeuralPrediction {
  final double nextHourSolar;
  final double peakPriceTime;
  final double confidence;
  final String recommendation;
  final int inferenceMs;
  
  const NeuralPrediction({
    this.nextHourSolar = 4.8,
    this.peakPriceTime = 17,
    this.confidence = 0.94,
    this.recommendation = 'CHARGE',
    this.inferenceMs = 3,
  });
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
    prediction: const NeuralPrediction(),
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
        prediction: NeuralPrediction(
          nextHourSolar: newSolar + _random.nextDouble() * 0.5,
          peakPriceTime: 17 + _random.nextInt(2).toDouble(),
          confidence: 0.92 + _random.nextDouble() * 0.06,
          recommendation: netFlow > 0 ? 'STORE' : 'DISCHARGE',
          inferenceMs: 2 + _random.nextInt(4),
        ),
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DASHBOARD SCREEN
// ═══════════════════════════════════════════════════════════════════════════════

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> 
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
  }
  
  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final energy = ref.watch(energyStateProvider);
    
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader(context)),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.md),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildNeuralStatusCard(context, energy),
                    _buildEnergyFlowVisualization(context, energy),
                    _buildMetricsGrid(context, energy),
                    _buildPredictionCard(context, energy),
                    _buildProductionChart(context, energy),
                    const SizedBox(height: ARCSpacing.xxl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: ARCColors.surfaceBorder, width: 2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'COMMAND CENTER',
                style: ARCTypography.display.copyWith(
                  color: ARCColors.primary,
                ),
              ),
              Text(
                'NEURAL OS v4.2 // ONLINE',
                style: ARCTypography.label.copyWith(
                  color: ARCColors.textMuted,
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.md, vertical: ARCSpacing.sm),
            decoration: BoxDecoration(
              color: ARCColors.success.withOpacity(0.15),
              border: Border.all(color: ARCColors.success, width: 2),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  color: ARCColors.success,
                ),
                const SizedBox(width: 6),
                Text(
                  'LIVE',
                  style: ARCTypography.label.copyWith(color: ARCColors.success),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNeuralStatusCard(BuildContext context, EnergyState energy) {
    return Container(
      margin: const EdgeInsets.only(bottom: ARCSpacing.md),
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: ARCColors.secondary, width: 3),
        boxShadow: ARCShadows.brutal(ARCColors.secondary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          // Neural indicator - square brutal
          AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: ARCColors.secondary.withOpacity(0.1 + 0.1 * _pulseController.value),
                  border: Border.all(color: ARCColors.secondary, width: 2),
                ),
                child: Icon(
                  Icons.memory,
                  color: ARCColors.secondary,
                  size: 24,
                ),
              );
            },
          ),
          const SizedBox(width: ARCSpacing.md),
          
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'NEURAL ENGINE',
                  style: ARCTypography.label.copyWith(color: ARCColors.secondary),
                ),
                Text(
                  'LiquidCFC-64 // DOPRI5',
                  style: ARCTypography.caption.copyWith(color: ARCColors.textMuted),
                ),
              ],
            ),
          ),
          
          // Latency box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.md, vertical: ARCSpacing.sm),
            decoration: BoxDecoration(
              color: ARCColors.background,
              border: Border.all(color: ARCColors.secondary, width: 2),
            ),
            child: Row(
              children: [
                Text(
                  '${energy.prediction.inferenceMs}',
                  style: ARCTypography.mono(size: 20, weight: FontWeight.w700, color: ARCColors.secondary),
                ),
                Text('MS', style: ARCTypography.label.copyWith(color: ARCColors.secondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnergyFlowVisualization(BuildContext context, EnergyState energy) {
    return Container(
      margin: const EdgeInsets.only(bottom: ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: ARCColors.primary, width: ARCBorders.thick),
        boxShadow: ARCShadows.brutal(ARCColors.primary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(ARCSpacing.md),
            decoration: BoxDecoration(
              color: ARCColors.primary,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'ENERGY FLOW',
                  style: ARCTypography.mono(
                    size: 16,
                    weight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ARCSpacing.sm,
                    vertical: ARCSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        energy.isExporting ? Icons.arrow_upward : Icons.arrow_downward,
                        size: 14,
                        color: energy.isExporting ? ARCColors.success : ARCColors.warning,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        energy.isExporting ? 'EXPORT' : 'IMPORT',
                        style: ARCTypography.mono(
                          size: 11,
                          weight: FontWeight.w700,
                          color: Colors.black,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Flow diagram
          Padding(
            padding: const EdgeInsets.all(ARCSpacing.md),
            child: SizedBox(
              height: 160,
              child: Stack(
                children: [
                  // Connection lines (custom painted)
                  CustomPaint(
                    size: Size.infinite,
                    painter: _ElegantFlowPainter(
                      solarPower: energy.solarProduction,
                      batteryPower: energy.batteryPower,
                      gridPower: energy.gridPower,
                      isExporting: energy.isExporting,
                    ),
                  ),
                  // Solar node - top center
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _buildBrutalNode(
                        icon: Icons.wb_sunny,
                        value: energy.solarProduction.toStringAsFixed(1),
                        unit: 'kW',
                        label: 'SOLAR',
                        color: ARCColors.solar,
                        isActive: energy.solarProduction > 0.5,
                      ),
                    ),
                  ),
                  // Battery node - left
                  Positioned(
                    top: 60,
                    left: 4,
                    child: _buildBrutalNode(
                      icon: Icons.battery_charging_full,
                      value: energy.batteryLevel.toStringAsFixed(0),
                      unit: '%',
                      label: 'BATTERY',
                      color: ARCColors.battery,
                      isActive: true,
                    ),
                  ),
                  // Home node - right
                  Positioned(
                    top: 60,
                    right: 4,
                    child: _buildBrutalNode(
                      icon: Icons.home,
                      value: energy.homeUsage.toStringAsFixed(1),
                      unit: 'kW',
                      label: 'HOME',
                      color: ARCColors.consumption,
                      isActive: energy.homeUsage > 0.5,
                    ),
                  ),
                  // Grid node - bottom center
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: _buildBrutalNode(
                        icon: energy.isExporting ? Icons.arrow_upward : Icons.arrow_downward,
                        value: energy.gridPower.abs().toStringAsFixed(1),
                        unit: 'kW',
                        label: 'GRID',
                        color: energy.isExporting ? ARCColors.export : ARCColors.import_,
                        isActive: energy.gridPower.abs() > 0.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrutalNode({
    required IconData icon,
    required String value,
    required String unit,
    required String label,
    required Color color,
    bool isActive = true,
  }) {
    return Container(
      width: 80,
      padding: const EdgeInsets.all(ARCSpacing.sm),
      decoration: BoxDecoration(
        color: ARCColors.background,
        border: Border.all(
          color: isActive ? color : ARCColors.surfaceBorder,
          width: ARCBorders.medium,
        ),
        boxShadow: isActive ? ARCShadows.brutal(color.withOpacity(0.4)) : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: color,
            ),
            child: Icon(icon, color: Colors.white, size: 16),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: ARCTypography.mono(
                  size: 16,
                  weight: FontWeight.w700,
                  color: color,
                ),
              ),
              Text(
                unit,
                style: ARCTypography.mono(
                  size: 10,
                  weight: FontWeight.w500,
                  color: color.withOpacity(0.8),
                ),
              ),
            ],
          ),
          Text(
            label,
            style: ARCTypography.mono(
              size: 9,
              weight: FontWeight.w600,
              color: ARCColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsGrid(BuildContext context, EnergyState energy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Container(
          margin: const EdgeInsets.only(bottom: ARCSpacing.sm),
          padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.sm, vertical: ARCSpacing.xs),
          decoration: BoxDecoration(
            color: ARCColors.secondary,
          ),
          child: Text(
            'TODAY\'S STATS',
            style: ARCTypography.mono(
              size: 12,
              weight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ),
        
        Row(
          children: [
            Expanded(
              child: _buildBrutalMetricCard(
                label: 'GENERATED',
                value: energy.dailyProduced.toStringAsFixed(1),
                unit: 'kWh',
                icon: Icons.wb_sunny,
                color: ARCColors.solar,
              ),
            ),
            const SizedBox(width: ARCSpacing.sm),
            Expanded(
              child: _buildBrutalMetricCard(
                label: 'CONSUMED',
                value: energy.dailyConsumed.toStringAsFixed(1),
                unit: 'kWh',
                icon: Icons.bolt,
                color: ARCColors.consumption,
              ),
            ),
          ],
        ),
        const SizedBox(height: ARCSpacing.sm),
        Row(
          children: [
            Expanded(
              child: _buildBrutalMetricCard(
                label: 'SAVINGS',
                value: '\$${energy.dailySavings.toStringAsFixed(2)}',
                unit: '',
                icon: Icons.attach_money,
                color: ARCColors.primary,
                highlighted: true,
              ),
            ),
            const SizedBox(width: ARCSpacing.sm),
            Expanded(
              child: _buildBrutalMetricCard(
                label: 'EFFICIENCY',
                value: ((energy.dailyProduced - energy.dailyConsumed.abs()) / energy.dailyProduced * 100).clamp(0, 100).toStringAsFixed(0),
                unit: '%',
                icon: Icons.eco,
                color: ARCColors.battery,
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  Widget _buildBrutalMetricCard({
    required String label,
    required String value,
    required String unit,
    required IconData icon,
    required Color color,
    bool highlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        color: highlighted ? color : ARCColors.surface,
        border: Border.all(
          color: highlighted ? Colors.black : color,
          width: highlighted ? ARCBorders.thick : ARCBorders.medium,
        ),
        boxShadow: ARCShadows.brutal(highlighted ? Colors.black.withOpacity(0.3) : color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: ARCTypography.mono(
                  size: 10,
                  weight: FontWeight.w700,
                  color: highlighted ? Colors.white.withOpacity(0.8) : ARCColors.textMuted,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  color: highlighted ? Colors.white : color,
                ),
                child: Icon(icon, color: highlighted ? color : Colors.white, size: 14),
              ),
            ],
          ),
          const SizedBox(height: ARCSpacing.xs),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: ARCTypography.mono(
                  size: 24,
                  weight: FontWeight.w900,
                  color: highlighted ? Colors.white : ARCColors.textPrimary,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 2),
                Text(
                  unit,
                  style: ARCTypography.mono(
                    size: 12,
                    weight: FontWeight.w600,
                    color: highlighted ? Colors.white.withOpacity(0.7) : ARCColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPredictionCard(BuildContext context, EnergyState energy) {
    final pred = energy.prediction;
    
    return Container(
      margin: const EdgeInsets.only(top: ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: ARCColors.info, width: ARCBorders.thick),
        boxShadow: ARCShadows.brutal(ARCColors.info.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(ARCSpacing.md),
            decoration: BoxDecoration(
              color: ARCColors.info,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.black, width: 2),
                      ),
                      child: Icon(Icons.auto_graph, color: ARCColors.info, size: 16),
                    ),
                    const SizedBox(width: ARCSpacing.sm),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'AI PREDICTIONS',
                          style: ARCTypography.mono(
                            size: 14,
                            weight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${(pred.confidence * 100).toStringAsFixed(0)}% CONFIDENCE',
                          style: ARCTypography.mono(
                            size: 10,
                            weight: FontWeight.w600,
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Recommendation badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ARCSpacing.sm,
                    vertical: ARCSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: pred.recommendation == 'STORE' 
                        ? ARCColors.primary 
                        : ARCColors.warning,
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: Text(
                    pred.recommendation,
                    style: ARCTypography.mono(
                      size: 12,
                      weight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Content grid
          Padding(
            padding: const EdgeInsets.all(ARCSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: _buildPredictionMetric(
                    label: 'NEXT HR SOLAR',
                    value: pred.nextHourSolar.toStringAsFixed(1),
                    unit: 'kW',
                    color: ARCColors.solar,
                  ),
                ),
                Container(
                  width: 2,
                  height: 40,
                  color: ARCColors.surfaceBorder,
                ),
                Expanded(
                  child: _buildPredictionMetric(
                    label: 'PEAK PRICE',
                    value: '${pred.peakPriceTime.toInt()}:00',
                    unit: '',
                    color: ARCColors.warning,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildPredictionMetric({
    required String label,
    required String value,
    required String unit,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: ARCTypography.mono(
              size: 10,
              weight: FontWeight.w700,
              color: ARCColors.textMuted,
            ),
          ),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: ARCTypography.mono(
                  size: 20,
                  weight: FontWeight.w900,
                  color: color,
                ),
              ),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 2),
                Text(
                  unit,
                  style: ARCTypography.mono(
                    size: 11,
                    weight: FontWeight.w600,
                    color: color.withOpacity(0.8),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProductionChart(BuildContext context, EnergyState energy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header with legend
        Container(
          margin: const EdgeInsets.only(top: ARCSpacing.md, bottom: ARCSpacing.sm),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.sm, vertical: ARCSpacing.xs),
                decoration: BoxDecoration(
                  color: ARCColors.secondary,
                ),
                child: Text(
                  'PRODUCTION // 24H',
                  style: ARCTypography.mono(
                    size: 12,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              Row(
                children: [
                  _buildLegendItem('GEN', ARCColors.solar),
                  const SizedBox(width: ARCSpacing.sm),
                  _buildLegendItem('USE', ARCColors.consumption),
                ],
              ),
            ],
          ),
        ),
        Container(
          height: 140,
          padding: const EdgeInsets.all(ARCSpacing.md),
          decoration: BoxDecoration(
            color: ARCColors.surface,
            border: Border.all(color: ARCColors.secondary, width: ARCBorders.medium),
            boxShadow: ARCShadows.brutal(ARCColors.secondary.withOpacity(0.3)),
          ),
          child: CustomPaint(
            size: Size.infinite,
            painter: ProductionChartPainter(
              production: energy.hourlyProduction,
              consumption: energy.hourlyConsumption,
              currentHour: DateTime.now().hour,
            ),
          ),
        ),
      ],
    );
  }
  
  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            border: Border.all(color: Colors.black, width: 1),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: ARCTypography.mono(
            size: 10,
            weight: FontWeight.w700,
            color: ARCColors.textMuted,
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CUSTOM PAINTERS
// ═══════════════════════════════════════════════════════════════════════════════

class _ElegantFlowPainter extends CustomPainter {
  final double solarPower;
  final double batteryPower;
  final double gridPower;
  final bool isExporting;
  
  _ElegantFlowPainter({
    required this.solarPower,
    required this.batteryPower,
    required this.gridPower,
    required this.isExporting,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    
    final center = Offset(size.width / 2, size.height / 2);
    final top = Offset(size.width / 2, 45);
    final left = Offset(55, 105);
    final right = Offset(size.width - 55, 105);
    final bottom = Offset(size.width / 2, size.height - 25);
    
    // Draw curved connection lines with gradients
    // Solar to center
    paint.color = ARCColors.surfaceBorder.withOpacity(0.4);
    _drawCurvedLine(canvas, top, center, paint);
    
    // Center to Battery
    _drawCurvedLine(canvas, center, left, paint);
    
    // Center to Home
    _drawCurvedLine(canvas, center, right, paint);
    
    // Center to Grid
    _drawCurvedLine(canvas, center, bottom, paint);
    
    // Draw center node
    canvas.drawCircle(
      center, 
      4, 
      Paint()..color = ARCColors.primary.withOpacity(0.3),
    );
  }
  
  void _drawCurvedLine(Canvas canvas, Offset start, Offset end, Paint paint) {
    final path = Path();
    path.moveTo(start.dx, start.dy);
    
    final midX = (start.dx + end.dx) / 2;
    final midY = (start.dy + end.dy) / 2;
    
    // Create a subtle curve
    path.quadraticBezierTo(midX, midY, end.dx, end.dy);
    
    canvas.drawPath(path, paint);
  }
  
  @override
  bool shouldRepaint(covariant _ElegantFlowPainter oldDelegate) {
    return oldDelegate.solarPower != solarPower ||
           oldDelegate.batteryPower != batteryPower ||
           oldDelegate.gridPower != gridPower;
  }
}

class NeuralActivityPainter extends CustomPainter {
  final double progress;
  
  NeuralActivityPainter({required this.progress});
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.fill;
    
    // Draw grid of dots representing neurons
    final cols = 5;
    final rows = 5;
    
    for (var i = 0; i < cols; i++) {
      for (var j = 0; j < rows; j++) {
        final x = (i + 0.5) * size.width / cols;
        final y = (j + 0.5) * size.height / rows;
        
        // Create wave effect
        final wave = sin((i + j) * 0.5 + progress * 2 * pi);
        final isActive = wave > 0.3;
        
        paint.color = isActive 
            ? ARCColors.secondary.withOpacity(0.3 + 0.7 * wave.abs())
            : ARCColors.surfaceBorder;
        
        canvas.drawCircle(Offset(x, y), isActive ? 3 : 2, paint);
      }
    }
  }
  
  @override
  bool shouldRepaint(covariant NeuralActivityPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class EnergyFlowPainter extends CustomPainter {
  final double solarPower;
  final double batteryLevel;
  final double batteryPower;
  final double gridPower;
  final double homePower;
  final double animation;
  
  EnergyFlowPainter({
    required this.solarPower,
    required this.batteryLevel,
    required this.batteryPower,
    required this.gridPower,
    required this.homePower,
    required this.animation,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    // This would draw animated energy flow lines
    // For now, just draw connection lines
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = ARCColors.surfaceBorder;
    
    final center = Offset(size.width / 2, size.height / 2);
    final top = Offset(size.width / 2, 40);
    final left = Offset(60, 100);
    final right = Offset(size.width - 60, 100);
    final bottom = Offset(size.width / 2, size.height - 40);
    
    // Draw connecting lines
    canvas.drawLine(top, center, paint);
    canvas.drawLine(center, left, paint);
    canvas.drawLine(center, right, paint);
    canvas.drawLine(center, bottom, paint);
  }
  
  @override
  bool shouldRepaint(covariant EnergyFlowPainter oldDelegate) {
    return oldDelegate.animation != animation;
  }
}

class ProductionChartPainter extends CustomPainter {
  final List<double> production;
  final List<double> consumption;
  final int currentHour;
  
  ProductionChartPainter({
    required this.production,
    required this.consumption,
    required this.currentHour,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    if (production.isEmpty) return;
    
    final maxVal = [...production, ...consumption].reduce(max).clamp(1.0, double.infinity);
    final barWidth = size.width / 24 - 2;
    
    // Draw production bars
    final prodPaint = Paint()..color = ARCColors.solar.withOpacity(0.6);
    final consPaint = Paint()..color = ARCColors.consumption.withOpacity(0.4);
    final currentPaint = Paint()..color = ARCColors.primary;
    
    for (var i = 0; i < 24; i++) {
      final x = i * size.width / 24 + 1;
      
      // Production bar
      if (i < production.length) {
        final prodHeight = (production[i] / maxVal) * size.height * 0.9;
        canvas.drawRect(
          Rect.fromLTWH(x, size.height - prodHeight, barWidth / 2 - 1, prodHeight),
          i == currentHour ? currentPaint : prodPaint,
        );
      }
      
      // Consumption bar (offset)
      if (i < consumption.length) {
        final consHeight = (consumption[i] / maxVal) * size.height * 0.9;
        canvas.drawRect(
          Rect.fromLTWH(x + barWidth / 2, size.height - consHeight, barWidth / 2 - 1, consHeight),
          consPaint,
        );
      }
    }
    
    // Draw current hour indicator
    final currentX = currentHour * size.width / 24 + barWidth / 2;
    canvas.drawLine(
      Offset(currentX, 0),
      Offset(currentX, size.height),
      Paint()
        ..color = ARCColors.primary.withOpacity(0.3)
        ..strokeWidth = 1,
    );
  }
  
  @override
  bool shouldRepaint(covariant ProductionChartPainter oldDelegate) {
    return oldDelegate.currentHour != currentHour;
  }
}
