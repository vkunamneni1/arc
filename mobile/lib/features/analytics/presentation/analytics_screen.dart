import 'package:flutter/material.dart';
import 'dart:math';
import '../../../core/theme/arc_design_system.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  String _selectedPeriod = 'Week';
  final List<String> _periods = ['Day', 'Week', 'Month', 'Year'];

  // Sample data
  final Map<String, dynamic> _stats = {
    'totalProduced': 186.4,
    'totalConsumed': 142.8,
    'gridExport': 58.2,
    'gridImport': 14.6,
    'selfConsumption': 68.7,
    'savings': 87.50,
    'co2Avoided': 124.6,
    'peakProduction': 7.2,
  };

  final List<Map<String, dynamic>> _dailyData = List.generate(7, (i) {
    final r = Random(i);
    return {
      'day': ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i],
      'produced': 20 + r.nextDouble() * 15,
      'consumed': 15 + r.nextDouble() * 10,
    };
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(ARCSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              const SizedBox(height: ARCSpacing.md),
              _buildPeriodSelector(context),
              const SizedBox(height: ARCSpacing.md),
              _buildOverviewCards(context),
              const SizedBox(height: ARCSpacing.md),
              _buildBarChart(context),
              const SizedBox(height: ARCSpacing.md),
              _buildEnergyBreakdown(context),
              const SizedBox(height: ARCSpacing.md),
              _buildInsights(context),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(bottom: ARCSpacing.md),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.secondary, width: ARCBorders.medium),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ANALYTICS',
            style: ARCTypography.mono(
              size: 24,
              weight: FontWeight.w900,
              color: ARCColors.textPrimary,
            ),
          ),
          Text(
            'ENERGY PERFORMANCE DATA',
            style: ARCTypography.mono(
              size: 11,
              weight: FontWeight.w600,
              color: ARCColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector(BuildContext context) {
    return Row(
      children: _periods.map((period) {
        final isSelected = period == _selectedPeriod;
        return Expanded(
          child: GestureDetector(
            onTap: () => setState(() => _selectedPeriod = period),
            child: Container(
              margin: EdgeInsets.only(right: period != _periods.last ? ARCSpacing.xs : 0),
              padding: const EdgeInsets.symmetric(vertical: ARCSpacing.sm),
              decoration: BoxDecoration(
                color: isSelected ? ARCColors.secondary : ARCColors.surface,
                border: Border.all(
                  color: isSelected ? Colors.black : ARCColors.surfaceBorder,
                  width: 2,
                ),
                boxShadow: isSelected ? ARCShadows.brutal(Colors.black.withOpacity(0.2)) : null,
              ),
              child: Text(
                period.toUpperCase(),
                textAlign: TextAlign.center,
                style: ARCTypography.mono(
                  size: 11,
                  weight: FontWeight.w800,
                  color: isSelected ? Colors.white : ARCColors.textSecondary,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOverviewCards(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildStatCard(context, 'PRODUCED', '${_stats['totalProduced']} kWh', ARCColors.solar, Icons.wb_sunny, '+12%')),
            const SizedBox(width: ARCSpacing.sm),
            Expanded(child: _buildStatCard(context, 'CONSUMED', '${_stats['totalConsumed']} kWh', ARCColors.consumption, Icons.bolt, '-5%')),
          ],
        ),
        const SizedBox(height: ARCSpacing.sm),
        Row(
          children: [
            Expanded(child: _buildStatCard(context, 'SAVINGS', '\$${_stats['savings']}', ARCColors.primary, Icons.attach_money, '+18%')),
            const SizedBox(width: ARCSpacing.sm),
            Expanded(child: _buildStatCard(context, 'CO2', '${_stats['co2Avoided']} kg', ARCColors.battery, Icons.eco, '+15%')),
          ],
        ),
      ],
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value, Color color, IconData icon, String change) {
    final isPositive = change.startsWith('+');
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: color, width: ARCBorders.medium),
        boxShadow: ARCShadows.brutal(color.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: color),
                child: Icon(icon, color: Colors.white, size: 16),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isPositive ? ARCColors.success : ARCColors.error,
                  border: Border.all(color: Colors.black, width: 1),
                ),
                child: Text(
                  change,
                  style: ARCTypography.mono(
                    size: 10,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: ARCSpacing.sm),
          Text(
            value,
            style: ARCTypography.mono(
              size: 18,
              weight: FontWeight.w900,
              color: ARCColors.textPrimary,
            ),
          ),
          Text(
            label,
            style: ARCTypography.mono(
              size: 10,
              weight: FontWeight.w600,
              color: ARCColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(BuildContext context) {
    final maxVal = _dailyData.map((d) => max(d['produced'] as double, d['consumed'] as double)).reduce(max);
    
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: ARCColors.secondary, width: ARCBorders.medium),
        boxShadow: ARCShadows.brutal(ARCColors.secondary.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'PROD VS CONS',
                style: ARCTypography.mono(
                  size: 12,
                  weight: FontWeight.w800,
                  color: ARCColors.textPrimary,
                ),
              ),
              Row(
                children: [
                  _buildLegend(context, 'PROD', ARCColors.solar),
                  const SizedBox(width: ARCSpacing.sm),
                  _buildLegend(context, 'CONS', ARCColors.consumption),
                ],
              ),
            ],
          ),
          const SizedBox(height: ARCSpacing.md),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: _dailyData.map((data) {
                final prodHeight = (data['produced'] as double) / maxVal * 120;
                final consHeight = (data['consumed'] as double) / maxVal * 120;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              width: 10,
                              height: prodHeight,
                              decoration: BoxDecoration(
                                color: ARCColors.solar,
                                border: Border.all(color: Colors.black, width: 1),
                              ),
                            ),
                            const SizedBox(width: 2),
                            Container(
                              width: 10,
                              height: consHeight,
                              decoration: BoxDecoration(
                                color: ARCColors.consumption,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          data['day'] as String,
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegend(BuildContext context, String label, Color color) {
    return Row(
      children: [
        Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }

  Widget _buildEnergyBreakdown(BuildContext context) {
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
          Text('Energy Breakdown', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 20),
          _buildBreakdownRow(context, 'Self-Consumption', '${_stats['selfConsumption']}%', ARCColors.accent, _stats['selfConsumption'] / 100),
          const SizedBox(height: 16),
          _buildBreakdownRow(context, 'Grid Export', '${_stats['gridExport']} kWh', ARCColors.solar, _stats['gridExport'] / _stats['totalProduced']),
          const SizedBox(height: 16),
          _buildBreakdownRow(context, 'Grid Import', '${_stats['gridImport']} kWh', ARCColors.consumption, _stats['gridImport'] / _stats['totalConsumed']),
        ],
      ),
    );
  }

  Widget _buildBreakdownRow(BuildContext context, String label, String value, Color color, double progress) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: progress.clamp(0, 1),
          backgroundColor: ARCColors.surfaceBorder,
          valueColor: AlwaysStoppedAnimation(color),
          borderRadius: BorderRadius.circular(4),
        ),
      ],
    );
  }

  Widget _buildInsights(BuildContext context) {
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
            children: [
              Icon(Icons.lightbulb_rounded, color: ARCColors.solar, size: 22),
              const SizedBox(width: 8),
              Text('AI Insights', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),
          _buildInsightItem(context, 'Your self-consumption rate increased by 8% this week. Great job!', ARCColors.accent),
          const SizedBox(height: 12),
          _buildInsightItem(context, 'Consider running high-load appliances between 11am-2pm for maximum solar usage.', ARCColors.primary),
          const SizedBox(height: 12),
          _buildInsightItem(context, 'Peak production was 7.2 kW on Wednesday. Weather looks good for similar production tomorrow.', ARCColors.solar),
        ],
      ),
    );
  }

  Widget _buildInsightItem(BuildContext context, String text, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 6),
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ARCColors.textSecondary)),
        ),
      ],
    );
  }
}
