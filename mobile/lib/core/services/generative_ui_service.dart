import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'device_discovery_service.dart';

/// Generative UI State
class GenerativeUIState {
  final bool isGenerating;
  final String currentCode;
  final bool showCodeOverlay;
  final Map<String, String> generatedWidgets;
  final String? error;

  const GenerativeUIState({
    this.isGenerating = false,
    this.currentCode = '',
    this.showCodeOverlay = false,
    this.generatedWidgets = const {},
    this.error,
  });

  GenerativeUIState copyWith({
    bool? isGenerating,
    String? currentCode,
    bool? showCodeOverlay,
    Map<String, String>? generatedWidgets,
    String? error,
  }) {
    return GenerativeUIState(
      isGenerating: isGenerating ?? this.isGenerating,
      currentCode: currentCode ?? this.currentCode,
      showCodeOverlay: showCodeOverlay ?? this.showCodeOverlay,
      generatedWidgets: generatedWidgets ?? this.generatedWidgets,
      error: error ?? this.error,
    );
  }
}

/// Provider for generative UI state
final generativeUIStateProvider = StateNotifierProvider<GenerativeUIStateNotifier, GenerativeUIState>((ref) {
  return GenerativeUIStateNotifier();
});

/// Provider for generative UI service
final generativeUIServiceProvider = Provider<GenerativeUIService>((ref) {
  final stateNotifier = ref.read(generativeUIStateProvider.notifier);
  return GenerativeUIService(stateNotifier);
});

/// Generative UI State Notifier
class GenerativeUIStateNotifier extends StateNotifier<GenerativeUIState> {
  GenerativeUIStateNotifier() : super(const GenerativeUIState());
  
  void startGeneration() {
    state = state.copyWith(
      isGenerating: true,
      showCodeOverlay: true,
      currentCode: '',
    );
  }
  
  void updateCode(String code) {
    state = state.copyWith(currentCode: code);
  }
  
  void finishGeneration(String deviceId, String widgetJson) {
    final updatedWidgets = Map<String, String>.from(state.generatedWidgets);
    updatedWidgets[deviceId] = widgetJson;
    
    state = state.copyWith(
      isGenerating: false,
      generatedWidgets: updatedWidgets,
    );
    
    Future.delayed(const Duration(seconds: 2), () {
      if (!state.isGenerating) {
        state = state.copyWith(showCodeOverlay: false);
      }
    });
  }
  
  void setError(String error) {
    state = state.copyWith(
      isGenerating: false,
      error: error,
      showCodeOverlay: false,
    );
  }
  
  void toggleCodeOverlay() {
    state = state.copyWith(showCodeOverlay: !state.showCodeOverlay);
  }
  
  String? getWidgetJson(String deviceId) {
    return state.generatedWidgets[deviceId];
  }
}

/// Generative UI Service - generates widget definitions for devices
class GenerativeUIService {
  final GenerativeUIStateNotifier _stateNotifier;
  
  GenerativeUIService(this._stateNotifier);
  
  /// Generate a widget JSON definition for a device
  Future<String?> generateWidgetForDevice(DiscoveredDevice device) async {
    try {
      _stateNotifier.startGeneration();
      
      final widgetJson = await _generateWidgetJson(device);
      _stateNotifier.finishGeneration(device.id, widgetJson);
      return widgetJson;
    } catch (e) {
      _stateNotifier.setError(e.toString());
      return null;
    }
  }
  
  /// Stream the code generation for visual effect
  Stream<String> generateWidgetWithCodeStream(DiscoveredDevice device) async* {
    _stateNotifier.startGeneration();
    
    String code = '';
    
    // Generate header
    code += '// A.R.C. Generated Widget\n';
    code += '// Device: ${device.name}\n';
    code += '// Type: ${device.type.name}\n\n';
    yield code;
    await Future.delayed(const Duration(milliseconds: 100));
    
    code += 'Widget build(BuildContext context) {\n';
    yield code;
    await Future.delayed(const Duration(milliseconds: 100));
    
    code += '  return Card(\n';
    code += '    color: Color(0xFF1A1A1A),\n';
    yield code;
    await Future.delayed(const Duration(milliseconds: 100));
    
    code += '    child: Padding(\n';
    code += '      padding: EdgeInsets.all(16),\n';
    code += '      child: Column(\n';
    yield code;
    await Future.delayed(const Duration(milliseconds: 100));
    
    code += '        children: [\n';
    code += '          Text("${device.name}"),\n';
    code += '          // Power metrics...\n';
    code += '        ],\n';
    yield code;
    await Future.delayed(const Duration(milliseconds: 100));
    
    code += '      ),\n';
    code += '    ),\n';
    code += '  );\n';
    code += '}\n';
    yield code;
    
    final widgetJson = await _generateWidgetJson(device);
    _stateNotifier.finishGeneration(device.id, widgetJson);
  }
  
  /// Generate widget JSON based on device type
  Future<String> _generateWidgetJson(DiscoveredDevice device) async {
    await Future.delayed(const Duration(milliseconds: 500));
    
    final Map<String, dynamic> widgetDef = switch (device.type) {
      DeviceType.evCharger => _generateEVChargerWidget(device),
      DeviceType.batteryStorage => _generateBatteryWidget(device),
      DeviceType.solarInverter => _generateSolarWidget(device),
      DeviceType.smartMeter => _generateMeterWidget(device),
      DeviceType.hvac => _generateHVACWidget(device),
      _ => _generateGenericWidget(device),
    };
    
    return jsonEncode(widgetDef);
  }
  
  Map<String, dynamic> _generateEVChargerWidget(DiscoveredDevice device) {
    return {
      'type': 'device_card',
      'deviceId': device.id,
      'title': device.name,
      'icon': 'ev_station',
      'color': 'voltGreen',
      'children': [
        {
          'type': 'power_indicator',
          'label': 'Power',
          'unit': 'kW',
          'maxValue': device.capabilities['max_power_kw'] ?? 11.0,
        },
        if (device.capabilities['supports_v2g'] == true)
          {
            'type': 'toggle_switch',
            'label': 'V2G Mode',
            'action': 'toggle_v2g',
          },
        {
          'type': 'action_button',
          'label': 'Start Session',
          'action': 'start_charging',
          'color': 'voltGreen',
        },
      ],
    };
  }
  
  Map<String, dynamic> _generateBatteryWidget(DiscoveredDevice device) {
    return {
      'type': 'device_card',
      'deviceId': device.id,
      'title': device.name,
      'icon': 'battery_charging_full',
      'color': 'cyberMagenta',
      'children': [
        {
          'type': 'soc_gauge',
          'label': 'State of Charge',
          'capacity': device.capabilities['capacity_kwh'] ?? 13.5,
        },
        {
          'type': 'power_flow',
          'maxPower': device.capabilities['max_power_kw'] ?? 5.0,
        },
        {
          'type': 'mode_selector',
          'options': ['Self-Powered', 'Backup Only', 'Time-Based'],
        },
      ],
    };
  }
  
  Map<String, dynamic> _generateSolarWidget(DiscoveredDevice device) {
    return {
      'type': 'device_card',
      'deviceId': device.id,
      'title': device.name,
      'icon': 'solar_power',
      'color': 'warningOrange',
      'children': [
        {
          'type': 'power_indicator',
          'label': 'Generation',
          'unit': 'kW',
          'maxValue': device.capabilities['max_power_kw'] ?? 7.6,
        },
        {
          'type': 'energy_stat',
          'label': 'Today',
          'unit': 'kWh',
        },
        {
          'type': 'sparkline_chart',
          'label': 'Production',
          'duration': '24h',
        },
      ],
    };
  }
  
  Map<String, dynamic> _generateMeterWidget(DiscoveredDevice device) {
    return {
      'type': 'device_card',
      'deviceId': device.id,
      'title': device.name,
      'icon': 'speed',
      'color': 'gridBlue',
      'children': [
        {
          'type': 'power_flow',
          'showGrid': true,
          'showSolar': device.capabilities['solar_tracking'] ?? false,
        },
        {
          'type': 'energy_breakdown',
          'label': 'Usage',
        },
        {
          'type': 'cost_display',
          'label': 'Estimated Cost',
        },
      ],
    };
  }
  
  Map<String, dynamic> _generateHVACWidget(DiscoveredDevice device) {
    return {
      'type': 'device_card',
      'deviceId': device.id,
      'title': device.name,
      'icon': 'thermostat',
      'color': 'gridBlue',
      'children': [
        {
          'type': 'temperature_control',
          'min': 60,
          'max': 85,
          'unit': 'F',
        },
        {
          'type': 'mode_selector',
          'options': ['Auto', 'Cool', 'Heat', 'Off'],
        },
        {
          'type': 'schedule_preview',
          'label': 'Schedule',
        },
      ],
    };
  }
  
  Map<String, dynamic> _generateGenericWidget(DiscoveredDevice device) {
    return {
      'type': 'device_card',
      'deviceId': device.id,
      'title': device.name,
      'icon': 'devices',
      'color': 'textGray',
      'children': [
        {
          'type': 'status_indicator',
          'label': 'Status',
        },
        {
          'type': 'info_text',
          'text': '${device.manufacturer} ${device.model}',
        },
      ],
    };
  }
}
