import 'dart:math';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import '../theme/arc_design_system.dart';

/// Dynamic Widget Builder
/// Converts JSON widget definitions into Flutter widgets at runtime
class DynamicWidgetBuilder {
  /// Build a widget from JSON definition
  static Widget build(
    Map<String, dynamic> definition,
    Map<String, dynamic> bindings,
  ) {
    final type = definition['type'] as String?;
    
    return switch (type) {
      'DeviceCard' => _buildDeviceCard(definition, bindings),
      'BatteryRing' => _buildBatteryRing(definition, bindings),
      'PowerFlowGauge' => _buildPowerFlowGauge(definition, bindings),
      'V2GControlPanel' => _buildV2GControlPanel(definition, bindings),
      'StatsRow' => _buildStatsRow(definition, bindings),
      'StatsGrid' => _buildStatsGrid(definition, bindings),
      'BatteryVisualization' => _buildBatteryVisualization(definition, bindings),
      'BidirectionalPowerBar' => _buildBidirectionalPowerBar(definition, bindings),
      'ModeSelector' => _buildModeSelector(definition, bindings),
      'ReserveSlider' => _buildReserveSlider(definition, bindings),
      'SolarDial' => _buildSolarDial(definition, bindings),
      'ProductionChart' => _buildProductionChart(definition, bindings),
      'GridPowerFlow' => _buildGridPowerFlow(definition, bindings),
      'GridQuality' => _buildGridQuality(definition, bindings),
      'TemperatureDial' => _buildTemperatureDial(definition, bindings),
      'StatusIndicator' => _buildStatusIndicator(definition, bindings),
      _ => _buildPlaceholder(definition),
    };
  }
  
  /// Build a list of widgets from children definitions
  static List<Widget> buildChildren(
    List<dynamic>? children,
    Map<String, dynamic> bindings,
  ) {
    if (children == null) return [];
    
    return children
        .whereType<Map<String, dynamic>>()
        .map((child) => build(child, bindings))
        .toList();
  }
  
  // === Widget Builders ===
  
  static Widget _buildDeviceCard(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final title = def['title'] as String? ?? 'Device';
    final subtitle = def['subtitle'] as String? ?? '';
    final accentColorStr = def['accentColor'] as String? ?? '#CCFF00';
    final accentColor = _parseColor(accentColorStr);
    final children = def['children'] as List<dynamic>?;
    final actions = def['actions'] as List<dynamic>?;
    
    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: ARCColors.darkGray,
        border: Border.all(color: accentColor.withOpacity(0.3), width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: accentColor.withOpacity(0.2)),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 40,
                  color: accentColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: const TextStyle(
                          fontFamily: 'BerkeleyMono',
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: ARCColors.offWhite,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontFamily: 'BerkeleyMono',
                          fontSize: 11,
                          color: ARCColors.textGray,
                        ),
                      ),
                    ],
                  ),
                ),
                // Status indicator
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: accentColor.withOpacity(0.1),
                    border: Border.all(color: accentColor),
                  ),
                  child: Text(
                    'ONLINE',
                    style: TextStyle(
                      fontFamily: 'BerkeleyMono',
                      fontSize: 9,
                      color: accentColor,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          // Children
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: buildChildren(children, bindings),
            ),
          ),
          
          // Actions
          if (actions != null && actions.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: accentColor.withOpacity(0.2)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: actions.map((action) {
                  final iconName = action['icon'] as String? ?? 'circle';
                  final label = action['label'] as String? ?? '';
                  return _buildActionButton(iconName, label, accentColor);
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }
  
  static Widget _buildActionButton(String iconName, String label, Color color) {
    return TextButton.icon(
      onPressed: () {},
      icon: Icon(_getIconData(iconName), size: 16, color: color),
      label: Text(
        label,
        style: TextStyle(
          fontFamily: 'BerkeleyMono',
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
  
  static Widget _buildBatteryRing(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final size = (def['size'] as num?)?.toDouble() ?? 100.0;
    final bindTo = def['bindTo'] as String? ?? 'soc';
    final value = (bindings[bindTo] as num?)?.toDouble() ?? 0.0;
    final maxValue = (def['maxValue'] as num?)?.toDouble() ?? 100.0;
    final unit = def['unit'] as String? ?? '%';
    
    final percentage = (value / maxValue).clamp(0.0, 1.0);
    final color = _getSOCColor(percentage);
    
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background ring
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: 1.0,
              strokeWidth: 8,
              backgroundColor: ARCColors.mediumGray,
              valueColor: AlwaysStoppedAnimation(ARCColors.mediumGray),
            ),
          ),
          // Progress ring
          SizedBox(
            width: size,
            height: size,
            child: CircularProgressIndicator(
              value: percentage,
              strokeWidth: 8,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          // Center text
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${value.toStringAsFixed(0)}',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: size / 4,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                unit,
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: size / 10,
                  color: ARCColors.textGray,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  static Widget _buildPowerFlowGauge(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final bindTo = def['bindTo'] as String? ?? 'powerKw';
    final value = (bindings[bindTo] as num?)?.toDouble() ?? 0.0;
    final minValue = (def['minValue'] as num?)?.toDouble() ?? -11.0;
    final maxValue = (def['maxValue'] as num?)?.toDouble() ?? 11.0;
    final unit = def['unit'] as String? ?? 'kW';
    
    final isDischarging = value < 0;
    final color = isDischarging ? ARCColors.cyberMagenta : ARCColors.voltGreen;
    final label = isDischarging ? 'DISCHARGING' : 'CHARGING';
    
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          // Value display
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value.abs().toStringAsFixed(1),
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: value.abs() < 0.1 ? ARCColors.textGray : color,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 14,
                  color: ARCColors.textGray,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Label
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Text(
              value.abs() < 0.1 ? 'IDLE' : label,
              style: TextStyle(
                fontFamily: 'BerkeleyMono',
                fontSize: 10,
                color: value.abs() < 0.1 ? ARCColors.textGray : color,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Power bar
          _buildPowerBar(value, minValue, maxValue),
        ],
      ),
    );
  }
  
  static Widget _buildPowerBar(double value, double min, double max) {
    final range = max - min;
    final normalizedValue = (value - min) / range;
    final centerPoint = (0 - min) / range;
    
    return Container(
      height: 8,
      decoration: BoxDecoration(
        color: ARCColors.mediumGray,
      ),
      child: Stack(
        children: [
          // Center line
          Positioned(
            left: centerPoint * 200,
            top: 0,
            bottom: 0,
            child: Container(
              width: 2,
              color: ARCColors.offWhite.withOpacity(0.5),
            ),
          ),
          // Value indicator
          if (value != 0)
            Positioned(
              left: value < 0 ? normalizedValue * 200 : centerPoint * 200,
              width: ((normalizedValue - centerPoint).abs() * 200).clamp(0, 200),
              top: 0,
              bottom: 0,
              child: Container(
                color: value < 0 ? ARCColors.cyberMagenta : ARCColors.voltGreen,
              ),
            ),
        ],
      ),
    );
  }
  
  static Widget _buildV2GControlPanel(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final modes = (def['modes'] as List<dynamic>?)?.cast<String>() ?? [];
    final currentMode = bindings[def['bindModeTo']] as String? ?? modes.firstOrNull ?? 'charge';
    
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ARCColors.pureBlack,
        border: Border.all(color: ARCColors.cyberMagenta.withOpacity(0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'V2G CONTROL',
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 10,
              color: ARCColors.cyberMagenta,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: modes.map((mode) {
              final isSelected = mode == currentMode;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? ARCColors.cyberMagenta : Colors.transparent,
                  border: Border.all(
                    color: ARCColors.cyberMagenta,
                    width: isSelected ? 2 : 1,
                  ),
                ),
                child: Text(
                  mode.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'BerkeleyMono',
                    fontSize: 10,
                    color: isSelected ? ARCColors.pureBlack : ARCColors.cyberMagenta,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
  
  static Widget _buildStatsRow(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final stats = def['stats'] as List<dynamic>? ?? [];
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: stats.map((stat) {
        final label = stat['label'] as String? ?? '';
        final bindTo = stat['bindTo'] as String? ?? '';
        final unit = stat['unit'] as String? ?? '';
        final value = bindings[bindTo];
        
        return _buildStatItem(label, value, unit);
      }).toList(),
    );
  }
  
  static Widget _buildStatsGrid(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final stats = def['stats'] as List<dynamic>? ?? [];
    final columns = (def['columns'] as num?)?.toInt() ?? 2;
    
    return GridView.count(
      crossAxisCount: columns,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.5,
      children: stats.map((stat) {
        final label = stat['label'] as String? ?? '';
        final bindTo = stat['bindTo'] as String? ?? '';
        final unit = stat['unit'] as String? ?? '';
        final value = bindings[bindTo];
        
        return _buildStatItem(label, value, unit);
      }).toList(),
    );
  }
  
  static Widget _buildStatItem(String label, dynamic value, String unit) {
    final displayValue = value is num 
        ? value.toStringAsFixed(1) 
        : value?.toString() ?? '--';
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 9,
            color: ARCColors.textGray,
            letterSpacing: 1.0,
          ),
        ),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: displayValue,
                style: const TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: ARCColors.offWhite,
                ),
              ),
              TextSpan(
                text: ' $unit',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 10,
                  color: ARCColors.textGray,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  static Widget _buildBatteryVisualization(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final soc = (bindings[def['bindSocTo']] as num?)?.toDouble() ?? 50.0;
    final cellCount = (def['cellCount'] as num?)?.toInt() ?? 16;
    final filledCells = (soc / 100 * cellCount).round();
    
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(cellCount, (index) {
          final isFilled = index < filledCells;
          return Container(
            width: 12,
            height: 40,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: isFilled ? _getSOCColor(soc / 100) : ARCColors.mediumGray,
              border: Border.all(
                color: ARCColors.lightGray,
                width: 1,
              ),
            ),
          );
        }),
      ),
    );
  }
  
  static Widget _buildBidirectionalPowerBar(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final value = (bindings[def['bindTo']] as num?)?.toDouble() ?? 0.0;
    final maxPower = (def['maxPower'] as num?)?.toDouble() ?? 11.0;
    
    return _buildPowerBar(value, -maxPower, maxPower);
  }
  
  static Widget _buildModeSelector(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final modes = def['modes'] as List<dynamic>? ?? [];
    final currentMode = bindings[def['bindTo']] as String? ?? '';
    
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: modes.map((mode) {
        final modeMap = mode as Map<String, dynamic>;
        final id = modeMap['id'] as String;
        final label = modeMap['label'] as String;
        final iconName = modeMap['icon'] as String? ?? 'circle';
        final isSelected = id == currentMode;
        
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? ARCColors.voltGreen : Colors.transparent,
            border: Border.all(
              color: isSelected ? ARCColors.voltGreen : ARCColors.lightGray,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _getIconData(iconName),
                size: 14,
                color: isSelected ? ARCColors.pureBlack : ARCColors.textGray,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 10,
                  color: isSelected ? ARCColors.pureBlack : ARCColors.textGray,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
  
  static Widget _buildReserveSlider(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final label = def['label'] as String? ?? 'RESERVE';
    final value = (bindings[def['bindTo']] as num?)?.toDouble() ?? 20.0;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontFamily: 'BerkeleyMono',
                fontSize: 10,
                color: ARCColors.textGray,
                letterSpacing: 1.0,
              ),
            ),
            Text(
              '${value.toStringAsFixed(0)}%',
              style: const TextStyle(
                fontFamily: 'BerkeleyMono',
                fontSize: 12,
                color: ARCColors.voltGreen,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          ),
          child: Slider(
            value: value,
            min: 0,
            max: 100,
            divisions: 20,
            onChanged: (_) {},
          ),
        ),
      ],
    );
  }
  
  static Widget _buildSolarDial(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final power = (bindings[def['bindPowerTo']] as num?)?.toDouble() ?? 0.0;
    final maxPower = (def['maxPower'] as num?)?.toDouble() ?? 10.0;
    final percentage = (power / maxPower).clamp(0.0, 1.0);
    
    return Container(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Sun rays (animated in real implementation)
          ...List.generate(8, (index) {
            final angle = index * 45.0 * 3.14159 / 180;
            return Positioned(
              left: 75 + 55 * (percentage > 0 ? 1 : 0.5) * (index.isEven ? 1 : 0.8) * cos(angle),
              top: 75 + 55 * (percentage > 0 ? 1 : 0.5) * (index.isEven ? 1 : 0.8) * sin(angle),
              child: Container(
                width: 4,
                height: percentage > 0 ? 20 : 10,
                color: Color.lerp(ARCColors.textGray, const Color(0xFFFFD700), percentage),
              ),
            );
          }),
          // Center circle
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.lerp(ARCColors.mediumGray, const Color(0xFFFFD700), percentage),
              boxShadow: percentage > 0.1
                  ? [
                      BoxShadow(
                        color: const Color(0xFFFFD700).withOpacity(0.3),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ]
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  power.toStringAsFixed(1),
                  style: TextStyle(
                    fontFamily: 'BerkeleyMono',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: percentage > 0.5 ? ARCColors.pureBlack : ARCColors.offWhite,
                  ),
                ),
                Text(
                  'kW',
                  style: TextStyle(
                    fontFamily: 'BerkeleyMono',
                    fontSize: 10,
                    color: percentage > 0.5 ? ARCColors.pureBlack : ARCColors.textGray,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  static Widget _buildProductionChart(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final height = (def['height'] as num?)?.toDouble() ?? 100.0;
    
    // Mock data - in real implementation, this comes from bindings
    final spots = List.generate(24, (i) {
      final hour = i.toDouble();
      final production = i >= 6 && i <= 18
          ? (5 * (1 - ((hour - 12).abs() / 6))).clamp(0.0, 5.0)
          : 0.0;
      return FlSpot(hour, production);
    });
    
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: false),
          titlesData: FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              color: const Color(0xFFFFD700),
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: const Color(0xFFFFD700).withOpacity(0.2),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  static Widget _buildGridPowerFlow(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final importKw = (bindings[def['bindImportTo']] as num?)?.toDouble() ?? 0.0;
    final exportKw = (bindings[def['bindExportTo']] as num?)?.toDouble() ?? 0.0;
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildPowerFlowItem('IMPORT', importKw, ARCColors.criticalRed, Icons.arrow_downward),
        Container(width: 1, height: 60, color: ARCColors.lightGray),
        _buildPowerFlowItem('EXPORT', exportKw, ARCColors.voltGreen, Icons.arrow_upward),
      ],
    );
  }
  
  static Widget _buildPowerFlowItem(String label, double value, Color color, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: value > 0 ? color : ARCColors.textGray, size: 20),
        const SizedBox(height: 4),
        Text(
          '${value.toStringAsFixed(1)} kW',
          style: TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: value > 0 ? color : ARCColors.textGray,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 9,
            color: ARCColors.textGray,
          ),
        ),
      ],
    );
  }
  
  static Widget _buildGridQuality(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final voltage = (bindings[def['bindVoltageTo']] as num?)?.toDouble() ?? 240.0;
    final frequency = (bindings[def['bindFrequencyTo']] as num?)?.toDouble() ?? 60.0;
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildQualityIndicator('VOLTAGE', voltage, 'V', 228, 252),
        _buildQualityIndicator('FREQUENCY', frequency, 'Hz', 59.95, 60.05),
      ],
    );
  }
  
  static Widget _buildQualityIndicator(
    String label, double value, String unit, double min, double max) {
    final isGood = value >= min && value <= max;
    final color = isGood ? ARCColors.voltGreen : ARCColors.warningOrange;
    
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 9,
            color: ARCColors.textGray,
          ),
        ),
        const SizedBox(height: 4),
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: value.toStringAsFixed(2),
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              TextSpan(
                text: ' $unit',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 10,
                  color: ARCColors.textGray,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  static Widget _buildTemperatureDial(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final current = (bindings[def['bindCurrentTo']] as num?)?.toDouble() ?? 22.0;
    final target = (bindings[def['bindTargetTo']] as num?)?.toDouble() ?? 22.0;
    
    return Column(
      children: [
        Text(
          '${current.toStringAsFixed(1)}°C',
          style: const TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 36,
            fontWeight: FontWeight.bold,
            color: ARCColors.gridBlue,
          ),
        ),
        Text(
          'TARGET: ${target.toStringAsFixed(1)}°C',
          style: TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 10,
            color: ARCColors.textGray,
          ),
        ),
      ],
    );
  }
  
  static Widget _buildStatusIndicator(
    Map<String, dynamic> def,
    Map<String, dynamic> bindings,
  ) {
    final status = bindings[def['bindTo']] as String? ?? 'unknown';
    final color = status == 'online' ? ARCColors.voltGreen 
        : status == 'offline' ? ARCColors.criticalRed 
        : ARCColors.textGray;
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.5),
                blurRadius: 8,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          status.toUpperCase(),
          style: TextStyle(
            fontFamily: 'BerkeleyMono',
            fontSize: 12,
            color: color,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
  
  static Widget _buildPlaceholder(Map<String, dynamic> def) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: ARCColors.lightGray, style: BorderStyle.solid),
      ),
      child: Text(
        'Unknown widget: ${def['type']}',
        style: TextStyle(
          fontFamily: 'BerkeleyMono',
          fontSize: 10,
          color: ARCColors.textGray,
        ),
      ),
    );
  }
  
  // === Helpers ===
  
  static Color _parseColor(String colorStr) {
    final hex = colorStr.replaceAll('#', '');
    return Color(int.parse('FF$hex', radix: 16));
  }
  
  static Color _getSOCColor(double percentage) {
    if (percentage > 0.7) return ARCColors.voltGreen;
    if (percentage > 0.3) return ARCColors.warningOrange;
    return ARCColors.criticalRed;
  }
  
  static IconData _getIconData(String name) {
    return switch (name) {
      'play_arrow' => Icons.play_arrow,
      'stop' => Icons.stop,
      'bolt' => Icons.bolt,
      'schedule' => Icons.schedule,
      'battery_charging_full' => Icons.battery_charging_full,
      'flash_on' => Icons.flash_on,
      'auto_mode' => Icons.auto_mode,
      'wb_sunny' => Icons.wb_sunny,
      'history' => Icons.history,
      'home' => Icons.home,
      'shield' => Icons.shield,
      'trending_up' => Icons.trending_up,
      'offline_bolt' => Icons.offline_bolt,
      'arrow_upward' => Icons.arrow_upward,
      'arrow_downward' => Icons.arrow_downward,
      _ => Icons.circle,
    };
  }
}
