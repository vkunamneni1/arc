import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/arc_design_system.dart';

/// Grid Frequency Arbitrage State
class ArbitrageState {
  final bool isActive;
  final double currentProfit;
  final double dailyProfit;
  final double monthlyProfit;
  final double gridFrequency;
  final double ancillaryRate;
  final double batteryCapacityKwh;
  final double currentSOC;
  final double targetSOC;
  final ArbitrageMode mode;
  final List<FrequencyEvent> recentEvents;
  final List<double> frequencyHistory;
  final List<double> profitHistory;
  final int regulationUps;
  final int regulationDowns;

  const ArbitrageState({
    this.isActive = false,
    this.currentProfit = 0,
    this.dailyProfit = 0,
    this.monthlyProfit = 0,
    this.gridFrequency = 60.0,
    this.ancillaryRate = 0.05,
    this.batteryCapacityKwh = 13.5,
    this.currentSOC = 50,
    this.targetSOC = 50,
    this.mode = ArbitrageMode.automatic,
    this.recentEvents = const [],
    this.frequencyHistory = const [],
    this.profitHistory = const [],
    this.regulationUps = 0,
    this.regulationDowns = 0,
  });

  ArbitrageState copyWith({
    bool? isActive,
    double? currentProfit,
    double? dailyProfit,
    double? monthlyProfit,
    double? gridFrequency,
    double? ancillaryRate,
    double? batteryCapacityKwh,
    double? currentSOC,
    double? targetSOC,
    ArbitrageMode? mode,
    List<FrequencyEvent>? recentEvents,
    List<double>? frequencyHistory,
    List<double>? profitHistory,
    int? regulationUps,
    int? regulationDowns,
  }) {
    return ArbitrageState(
      isActive: isActive ?? this.isActive,
      currentProfit: currentProfit ?? this.currentProfit,
      dailyProfit: dailyProfit ?? this.dailyProfit,
      monthlyProfit: monthlyProfit ?? this.monthlyProfit,
      gridFrequency: gridFrequency ?? this.gridFrequency,
      ancillaryRate: ancillaryRate ?? this.ancillaryRate,
      batteryCapacityKwh: batteryCapacityKwh ?? this.batteryCapacityKwh,
      currentSOC: currentSOC ?? this.currentSOC,
      targetSOC: targetSOC ?? this.targetSOC,
      mode: mode ?? this.mode,
      recentEvents: recentEvents ?? this.recentEvents,
      frequencyHistory: frequencyHistory ?? this.frequencyHistory,
      profitHistory: profitHistory ?? this.profitHistory,
      regulationUps: regulationUps ?? this.regulationUps,
      regulationDowns: regulationDowns ?? this.regulationDowns,
    );
  }
}

enum ArbitrageMode {
  automatic,
  manual,
  regulationOnly,
  priceOnly,
  disabled,
}

class FrequencyEvent {
  final DateTime timestamp;
  final double frequency;
  final String action;
  final double powerKw;
  final double profit;

  FrequencyEvent({
    required this.timestamp,
    required this.frequency,
    required this.action,
    required this.powerKw,
    required this.profit,
  });
}

/// Arbitrage Provider
final arbitrageProvider = StateNotifierProvider<ArbitrageNotifier, ArbitrageState>((ref) {
  return ArbitrageNotifier();
});

class ArbitrageNotifier extends StateNotifier<ArbitrageState> {
  Timer? _simulationTimer;
  final _random = Random();

  ArbitrageNotifier() : super(const ArbitrageState());

  void toggleActive() {
    if (state.isActive) {
      _stopSimulation();
    } else {
      _startSimulation();
    }
    state = state.copyWith(isActive: !state.isActive);
  }

  void setMode(ArbitrageMode mode) {
    state = state.copyWith(mode: mode);
  }

  void setTargetSOC(double soc) {
    state = state.copyWith(targetSOC: soc.clamp(20, 80));
  }

  void _startSimulation() {
    _simulationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateSimulation();
    });
  }

  void _stopSimulation() {
    _simulationTimer?.cancel();
  }

  void _updateSimulation() {
    // Simulate grid frequency variations
    final baseFreq = 60.0;
    final variation = (_random.nextDouble() - 0.5) * 0.15;
    final newFreq = baseFreq + variation;
    
    // Calculate response based on frequency deviation
    double powerResponse = 0;
    String action = 'STANDBY';
    double profit = 0;
    
    if (state.mode != ArbitrageMode.disabled) {
      if (newFreq < 59.95 && state.currentSOC > 25) {
        // Under-frequency: discharge to support grid
        powerResponse = (59.95 - newFreq) * 100; // kW
        powerResponse = powerResponse.clamp(0, 5);
        action = 'REG-UP';
        profit = powerResponse * state.ancillaryRate * 0.1;
      } else if (newFreq > 60.05 && state.currentSOC < 85) {
        // Over-frequency: absorb excess power
        powerResponse = (newFreq - 60.05) * -100;
        powerResponse = powerResponse.clamp(-5, 0);
        action = 'REG-DOWN';
        profit = powerResponse.abs() * state.ancillaryRate * 0.08;
      }
    }
    
    // Update SOC
    double newSOC = state.currentSOC - (powerResponse * 0.1);
    newSOC = newSOC.clamp(0, 100);
    
    // Update histories
    final newFreqHistory = [...state.frequencyHistory, newFreq];
    if (newFreqHistory.length > 120) newFreqHistory.removeAt(0);
    
    final newProfitHistory = [...state.profitHistory, state.currentProfit + profit];
    if (newProfitHistory.length > 120) newProfitHistory.removeAt(0);
    
    // Add event if action taken
    List<FrequencyEvent> newEvents = [...state.recentEvents];
    if (action != 'STANDBY') {
      newEvents.insert(0, FrequencyEvent(
        timestamp: DateTime.now(),
        frequency: newFreq,
        action: action,
        powerKw: powerResponse.abs(),
        profit: profit,
      ));
      if (newEvents.length > 20) newEvents = newEvents.sublist(0, 20);
    }
    
    state = state.copyWith(
      gridFrequency: newFreq,
      currentSOC: newSOC,
      currentProfit: state.currentProfit + profit,
      dailyProfit: state.dailyProfit + profit,
      monthlyProfit: state.monthlyProfit + profit,
      frequencyHistory: newFreqHistory,
      profitHistory: newProfitHistory,
      recentEvents: newEvents,
      regulationUps: state.regulationUps + (action == 'REG-UP' ? 1 : 0),
      regulationDowns: state.regulationDowns + (action == 'REG-DOWN' ? 1 : 0),
    );
  }

  @override
  void dispose() {
    _simulationTimer?.cancel();
    super.dispose();
  }
}

/// Arbitrage Screen - Grid Frequency Arbitrage Agent
class ArbitrageScreen extends ConsumerWidget {
  const ArbitrageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(arbitrageProvider);

    return Scaffold(
      backgroundColor: ARCColors.pureBlack,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _buildHeader(context, state, ref),
            ),
            SliverToBoxAdapter(
              child: _buildFrequencyGauge(context, state),
            ),
            SliverToBoxAdapter(
              child: _buildStats(context, state),
            ),
            SliverToBoxAdapter(
              child: _buildModeSelector(context, state, ref),
            ),
            SliverToBoxAdapter(
              child: _buildFrequencyChart(context, state),
            ),
            SliverToBoxAdapter(
              child: _buildEventLog(context, state),
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ArbitrageState state, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'GRID ARBITRAGE',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ARCColors.cyberMagenta,
                  letterSpacing: 2,
                ),
              ),
              Text(
                'FREQUENCY REGULATION AGENT',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 9,
                  color: ARCColors.textGray,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
          const Spacer(),
          // Main toggle
          GestureDetector(
            onTap: () => ref.read(arbitrageProvider.notifier).toggleActive(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: state.isActive 
                    ? ARCColors.voltGreen.withOpacity(0.1)
                    : ARCColors.criticalRed.withOpacity(0.1),
                border: Border.all(
                  color: state.isActive ? ARCColors.voltGreen : ARCColors.criticalRed,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: state.isActive ? ARCColors.voltGreen : ARCColors.criticalRed,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    state.isActive ? 'ACTIVE' : 'INACTIVE',
                    style: TextStyle(
                      fontFamily: 'BerkeleyMono',
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: state.isActive ? ARCColors.voltGreen : ARCColors.criticalRed,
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

  Widget _buildFrequencyGauge(BuildContext context, ArbitrageState state) {
    final deviation = state.gridFrequency - 60.0;
    final deviationColor = deviation.abs() < 0.02 
        ? ARCColors.voltGreen 
        : deviation.abs() < 0.05 
            ? ARCColors.warningOrange 
            : ARCColors.criticalRed;

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: ARCColors.darkGray,
        border: Border.all(color: deviationColor.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Text(
            'GRID FREQUENCY',
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 10,
              color: ARCColors.textGray,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 16),
          // Large frequency display
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                state.gridFrequency.toStringAsFixed(3),
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: deviationColor,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  'Hz',
                  style: TextStyle(
                    fontFamily: 'BerkeleyMono',
                    fontSize: 18,
                    color: ARCColors.textGray,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Deviation bar
          Container(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Background
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: ARCColors.lightGray,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                // Range markers
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('59.85', style: TextStyle(fontFamily: 'BerkeleyMono', fontSize: 8, color: ARCColors.textGray)),
                    Text('60.00', style: TextStyle(fontFamily: 'BerkeleyMono', fontSize: 8, color: ARCColors.voltGreen)),
                    Text('60.15', style: TextStyle(fontFamily: 'BerkeleyMono', fontSize: 8, color: ARCColors.textGray)),
                  ],
                ),
                // Indicator
                Positioned(
                  left: ((state.gridFrequency - 59.85) / 0.3 * (MediaQuery.of(context).size.width - 100)).clamp(0, MediaQuery.of(context).size.width - 100),
                  child: Container(
                    width: 4,
                    height: 24,
                    decoration: BoxDecoration(
                      color: deviationColor,
                      boxShadow: [
                        BoxShadow(
                          color: deviationColor.withOpacity(0.5),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Status
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: deviationColor.withOpacity(0.1),
              border: Border.all(color: deviationColor),
            ),
            child: Text(
              deviation.abs() < 0.02 
                  ? 'NOMINAL - STANDBY' 
                  : deviation < 0 
                      ? 'UNDER-FREQUENCY - REG UP' 
                      : 'OVER-FREQUENCY - REG DOWN',
              style: TextStyle(
                fontFamily: 'BerkeleyMono',
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: deviationColor,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 300.ms);
  }

  Widget _buildStats(BuildContext context, ArbitrageState state) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(child: _buildStatCard('SESSION', '\$${state.currentProfit.toStringAsFixed(2)}', ARCColors.voltGreen)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('TODAY', '\$${state.dailyProfit.toStringAsFixed(2)}', ARCColors.cyberMagenta)),
          const SizedBox(width: 12),
          Expanded(child: _buildStatCard('MONTH', '\$${state.monthlyProfit.toStringAsFixed(2)}', ARCColors.gridBlue)),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.darkGray,
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 9,
              color: ARCColors.textGray,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeSelector(BuildContext context, ArbitrageState state, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ARBITRAGE MODE',
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 10,
              color: ARCColors.textGray,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ArbitrageMode.values.map((mode) {
              final isSelected = state.mode == mode;
              return GestureDetector(
                onTap: () => ref.read(arbitrageProvider.notifier).setMode(mode),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected ? ARCColors.voltGreen.withOpacity(0.1) : Colors.transparent,
                    border: Border.all(
                      color: isSelected ? ARCColors.voltGreen : ARCColors.lightGray,
                    ),
                  ),
                  child: Text(
                    mode.name.toUpperCase().replaceAll('only', ' ONLY'),
                    style: TextStyle(
                      fontFamily: 'BerkeleyMono',
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? ARCColors.voltGreen : ARCColors.textGray,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFrequencyChart(BuildContext context, ArbitrageState state) {
    if (state.frequencyHistory.isEmpty) return const SizedBox.shrink();

    final spots = state.frequencyHistory.asMap().entries.map((e) {
      return FlSpot(e.key.toDouble(), e.value);
    }).toList();

    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.darkGray,
        border: Border.all(color: ARCColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'FREQUENCY HISTORY',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 10,
                  color: ARCColors.textGray,
                  letterSpacing: 1,
                ),
              ),
              const Spacer(),
              _buildLegendItem('REG-UP', ARCColors.voltGreen),
              const SizedBox(width: 16),
              _buildLegendItem('REG-DOWN', ARCColors.criticalRed),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: LineChart(
              LineChartData(
                minY: 59.85,
                maxY: 60.15,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 0.05,
                  getDrawingHorizontalLine: (value) {
                    final isCenter = value == 60.0;
                    return FlLine(
                      color: isCenter 
                          ? ARCColors.voltGreen.withOpacity(0.3) 
                          : ARCColors.lightGray.withOpacity(0.2),
                      strokeWidth: isCenter ? 2 : 1,
                    );
                  },
                ),
                titlesData: const FlTitlesData(show: false),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    color: ARCColors.cyberMagenta,
                    barWidth: 2,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: ARCColors.cyberMagenta.withOpacity(0.1),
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

  Widget _buildLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 4,
          color: color,
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 8,
            color: ARCColors.textGray,
          ),
        ),
      ],
    );
  }

  Widget _buildEventLog(BuildContext context, ArbitrageState state) {
    if (state.recentEvents.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.darkGray,
        border: Border.all(color: ARCColors.lightGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: ARCColors.lightGray),
              ),
            ),
            child: Row(
              children: [
                Text(
                  'EVENT LOG',
                  style: TextStyle(
                    fontFamily: 'BerkeleyMono',
                    fontSize: 10,
                    color: ARCColors.textGray,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                Text(
                  '${state.regulationUps} UP / ${state.regulationDowns} DOWN',
                  style: TextStyle(
                    fontFamily: 'BerkeleyMono',
                    fontSize: 9,
                    color: ARCColors.voltGreen,
                  ),
                ),
              ],
            ),
          ),
          ...state.recentEvents.take(10).map((event) => _buildEventRow(event)),
        ],
      ),
    );
  }

  Widget _buildEventRow(FrequencyEvent event) {
    final color = event.action == 'REG-UP' ? ARCColors.voltGreen : ARCColors.criticalRed;
    final timeStr = '${event.timestamp.hour.toString().padLeft(2, '0')}:${event.timestamp.minute.toString().padLeft(2, '0')}:${event.timestamp.second.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.lightGray.withOpacity(0.3)),
        ),
      ),
      child: Row(
        children: [
          Text(
            timeStr,
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 9,
              color: ARCColors.textGray,
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            color: color.withOpacity(0.2),
            child: Text(
              event.action,
              style: TextStyle(
                fontFamily: 'BerkeleyMono',
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${event.frequency.toStringAsFixed(3)} Hz',
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 9,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '${event.powerKw.toStringAsFixed(1)} kW',
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 9,
              color: ARCColors.cyberMagenta,
            ),
          ),
          const Spacer(),
          Text(
            '+\$${event.profit.toStringAsFixed(3)}',
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 9,
              fontWeight: FontWeight.bold,
              color: ARCColors.voltGreen,
            ),
          ),
        ],
      ),
    );
  }
}
