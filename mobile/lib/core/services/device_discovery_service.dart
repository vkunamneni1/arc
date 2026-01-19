import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

/// Device Types supported by A.R.C.
enum DeviceType {
  solarInverter,
  batteryStorage,
  evCharger,
  smartMeter,
  hvac,
  waterHeater,
  appliance,
  generator,
  windTurbine,
  gridTie,
  loadController,
  unknown,
}

/// Device Discovery State
class DeviceDiscoveryState {
  final bool isScanning;
  final double scanProgress;
  final List<DiscoveredDevice> devices;
  final String? error;

  const DeviceDiscoveryState({
    this.isScanning = false,
    this.scanProgress = 0.0,
    this.devices = const [],
    this.error,
  });

  DeviceDiscoveryState copyWith({
    bool? isScanning,
    double? scanProgress,
    List<DiscoveredDevice>? devices,
    String? error,
  }) {
    return DeviceDiscoveryState(
      isScanning: isScanning ?? this.isScanning,
      scanProgress: scanProgress ?? this.scanProgress,
      devices: devices ?? this.devices,
      error: error ?? this.error,
    );
  }
}

/// Discovered Device model
class DiscoveredDevice {
  final String id;
  final String name;
  final DeviceType type;
  final String manufacturer;
  final String model;
  final String protocol;
  final String ipAddress;
  final bool isOnline;
  final Map<String, dynamic> capabilities;
  final DateTime discoveredAt;

  DiscoveredDevice({
    required this.id,
    required this.name,
    required this.type,
    required this.manufacturer,
    required this.model,
    this.protocol = 'HTTP',
    this.ipAddress = '192.168.1.100',
    this.isOnline = true,
    this.capabilities = const {},
    DateTime? discoveredAt,
  }) : discoveredAt = discoveredAt ?? DateTime.now();

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'manufacturer': manufacturer,
    'model': model,
    'protocol': protocol,
    'ipAddress': ipAddress,
    'isOnline': isOnline,
    'capabilities': capabilities,
    'discoveredAt': discoveredAt.toIso8601String(),
  };

  factory DiscoveredDevice.fromJson(Map<String, dynamic> json) {
    return DiscoveredDevice(
      id: json['id'],
      name: json['name'],
      type: DeviceType.values.firstWhere(
        (e) => e.name == json['type'],
        orElse: () => DeviceType.unknown,
      ),
      manufacturer: json['manufacturer'] ?? 'Unknown',
      model: json['model'] ?? 'Unknown',
      protocol: json['protocol'] ?? 'HTTP',
      ipAddress: json['ipAddress'] ?? '192.168.1.100',
      isOnline: json['isOnline'] ?? true,
      capabilities: Map<String, dynamic>.from(json['capabilities'] ?? {}),
      discoveredAt: DateTime.tryParse(json['discoveredAt'] ?? '') ?? DateTime.now(),
    );
  }
  
  DiscoveredDevice copyWith({
    String? id,
    String? name,
    DeviceType? type,
    String? manufacturer,
    String? model,
    String? protocol,
    String? ipAddress,
    bool? isOnline,
    Map<String, dynamic>? capabilities,
    DateTime? discoveredAt,
  }) {
    return DiscoveredDevice(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      manufacturer: manufacturer ?? this.manufacturer,
      model: model ?? this.model,
      protocol: protocol ?? this.protocol,
      ipAddress: ipAddress ?? this.ipAddress,
      isOnline: isOnline ?? this.isOnline,
      capabilities: capabilities ?? this.capabilities,
      discoveredAt: discoveredAt ?? this.discoveredAt,
    );
  }
}

/// Device Discovery Provider
final deviceDiscoveryProvider = StateNotifierProvider<DeviceDiscoveryNotifier, DeviceDiscoveryState>((ref) {
  return DeviceDiscoveryNotifier();
});

/// Device Discovery Notifier
class DeviceDiscoveryNotifier extends StateNotifier<DeviceDiscoveryState> {
  Timer? _scanTimer;
  
  DeviceDiscoveryNotifier() : super(const DeviceDiscoveryState()) {
    _loadDemoDevices();
  }
  
  void _loadDemoDevices() {
    final demoDevices = [
      DiscoveredDevice(
        id: const Uuid().v4(),
        name: 'Tesla Powerwall',
        type: DeviceType.batteryStorage,
        manufacturer: 'Tesla',
        model: 'Powerwall 2',
        protocol: 'HTTPS/REST',
        ipAddress: '192.168.1.50',
        isOnline: true,
        capabilities: {
          'capacity_kwh': 13.5,
          'max_power_kw': 5.0,
          'bidirectional': true,
        },
      ),
      DiscoveredDevice(
        id: const Uuid().v4(),
        name: 'Enphase Solar System',
        type: DeviceType.solarInverter,
        manufacturer: 'Enphase',
        model: 'IQ8+',
        protocol: 'Envoy API',
        ipAddress: '192.168.1.51',
        isOnline: true,
        capabilities: {
          'max_power_kw': 7.6,
          'microinverters': 22,
        },
      ),
      DiscoveredDevice(
        id: const Uuid().v4(),
        name: 'ChargePoint Home Flex',
        type: DeviceType.evCharger,
        manufacturer: 'ChargePoint',
        model: 'Home Flex',
        protocol: 'OCPP 1.6',
        ipAddress: '192.168.1.52',
        isOnline: true,
        capabilities: {
          'max_power_kw': 11.5,
          'connector_type': 'J1772',
          'smart_scheduling': true,
        },
      ),
      DiscoveredDevice(
        id: const Uuid().v4(),
        name: 'Sense Energy Monitor',
        type: DeviceType.smartMeter,
        manufacturer: 'Sense',
        model: 'Home Energy Monitor',
        protocol: 'Cloud API',
        ipAddress: '192.168.1.53',
        isOnline: true,
        capabilities: {
          'ct_sensors': 2,
          'solar_monitoring': true,
          'device_detection': true,
        },
      ),
      DiscoveredDevice(
        id: const Uuid().v4(),
        name: 'Ecobee SmartThermostat',
        type: DeviceType.hvac,
        manufacturer: 'Ecobee',
        model: 'SmartThermostat Premium',
        protocol: 'HomeKit/API',
        ipAddress: '192.168.1.54',
        isOnline: true,
        capabilities: {
          'zones': 1,
          'occupancy_sensing': true,
          'air_quality': true,
        },
      ),
    ];
    
    state = state.copyWith(devices: demoDevices);
  }
  
  Future<void> startDiscovery() async {
    if (state.isScanning) return;
    
    state = state.copyWith(
      isScanning: true,
      scanProgress: 0.0,
      error: null,
    );
    
    // Simulate network scan progress
    for (int i = 0; i <= 100; i += 10) {
      await Future.delayed(const Duration(milliseconds: 200));
      if (!mounted) return;
      state = state.copyWith(scanProgress: i / 100.0);
    }
    
    // Optionally add new discovered devices
    final newDevice = DiscoveredDevice(
      id: const Uuid().v4(),
      name: 'New Device ${DateTime.now().second}',
      type: DeviceType.appliance,
      manufacturer: 'Generic',
      model: 'Smart Plug',
      protocol: 'WiFi',
      ipAddress: '192.168.1.${100 + state.devices.length}',
      isOnline: true,
      capabilities: {'power_monitoring': true},
    );
    
    state = state.copyWith(
      isScanning: false,
      scanProgress: 1.0,
      devices: [...state.devices, newDevice],
    );
  }
  
  void removeDevice(String deviceId) {
    state = state.copyWith(
      devices: state.devices.where((d) => d.id != deviceId).toList(),
    );
  }
  
  void updateDeviceStatus(String deviceId, bool isOnline) {
    final devices = state.devices.map((d) {
      if (d.id == deviceId) {
        return d.copyWith(isOnline: isOnline);
      }
      return d;
    }).toList();
    state = state.copyWith(devices: devices);
  }
  
  @override
  void dispose() {
    _scanTimer?.cancel();
    super.dispose();
  }
}
