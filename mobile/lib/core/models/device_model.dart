/// A.R.C. Device Model
/// Core data model for energy devices

import 'package:flutter/foundation.dart';

/// Device types supported by A.R.C.
enum DeviceType {
  evCharger,
  battery,
  solarInverter,
  smartMeter,
  hvac,
  waterHeater,
  vehicle,
  smartPlug,
  unknown;
  
  static DeviceType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'ev_charger':
      case 'evcharger':
        return DeviceType.evCharger;
      case 'battery':
        return DeviceType.battery;
      case 'solar_inverter':
      case 'solarinverter':
      case 'solar':
        return DeviceType.solarInverter;
      case 'smart_meter':
      case 'smartmeter':
      case 'meter':
        return DeviceType.smartMeter;
      case 'hvac':
        return DeviceType.hvac;
      case 'water_heater':
      case 'waterheater':
        return DeviceType.waterHeater;
      case 'vehicle':
        return DeviceType.vehicle;
      case 'smart_plug':
      case 'smartplug':
        return DeviceType.smartPlug;
      default:
        return DeviceType.unknown;
    }
  }
}

/// Communication protocols
enum Protocol {
  modbus,
  sunspec,
  ocpp,
  iso15118,
  matter,
  zigbee,
  zwave,
  http,
}

/// Device connection state
enum ConnectionState {
  disconnected,
  connecting,
  connected,
  error,
}

/// Energy flow direction
enum EnergyFlowDirection {
  none,
  importing,
  exporting,
  bidirectional,
}

/// Device capability flags
@immutable
class DeviceCapabilities {
  final bool canCharge;
  final bool canDischarge;
  final bool hasMeter;
  final bool isControllable;
  final bool supportsV2G;
  final bool supportsScheduling;
  final double maxPowerKw;
  final double minPowerKw;

  const DeviceCapabilities({
    this.canCharge = false,
    this.canDischarge = false,
    this.hasMeter = false,
    this.isControllable = false,
    this.supportsV2G = false,
    this.supportsScheduling = false,
    this.maxPowerKw = 0,
    this.minPowerKw = 0,
  });

  factory DeviceCapabilities.fromJson(Map<String, dynamic> json) {
    return DeviceCapabilities(
      canCharge: json['can_charge'] ?? false,
      canDischarge: json['can_discharge'] ?? false,
      hasMeter: json['has_meter'] ?? false,
      isControllable: json['is_controllable'] ?? false,
      supportsV2G: json['supports_v2g'] ?? false,
      supportsScheduling: json['supports_scheduling'] ?? false,
      maxPowerKw: (json['max_power_kw'] ?? 0).toDouble(),
      minPowerKw: (json['min_power_kw'] ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'can_charge': canCharge,
    'can_discharge': canDischarge,
    'has_meter': hasMeter,
    'is_controllable': isControllable,
    'supports_v2g': supportsV2G,
    'supports_scheduling': supportsScheduling,
    'max_power_kw': maxPowerKw,
    'min_power_kw': minPowerKw,
  };
}

/// Real-time device telemetry
@immutable
class DeviceTelemetry {
  final double powerKw;
  final double energyTodayKwh;
  final double voltage;
  final double current;
  final double frequency;
  final double? soc;
  final double? temperature;
  final EnergyFlowDirection flowDirection;
  final DateTime timestamp;

  const DeviceTelemetry({
    this.powerKw = 0,
    this.energyTodayKwh = 0,
    this.voltage = 0,
    this.current = 0,
    this.frequency = 60,
    this.soc,
    this.temperature,
    this.flowDirection = EnergyFlowDirection.none,
    required this.timestamp,
  });

  factory DeviceTelemetry.fromJson(Map<String, dynamic> json) {
    return DeviceTelemetry(
      powerKw: (json['power_kw'] ?? 0).toDouble(),
      energyTodayKwh: (json['energy_today_kwh'] ?? 0).toDouble(),
      voltage: (json['voltage'] ?? 0).toDouble(),
      current: (json['current'] ?? 0).toDouble(),
      frequency: (json['frequency'] ?? 60).toDouble(),
      soc: json['soc']?.toDouble(),
      temperature: json['temperature']?.toDouble(),
      flowDirection: _parseFlowDirection(json['flow_direction']),
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
    );
  }

  static EnergyFlowDirection _parseFlowDirection(String? direction) {
    return switch (direction) {
      'importing' => EnergyFlowDirection.importing,
      'exporting' => EnergyFlowDirection.exporting,
      'bidirectional' => EnergyFlowDirection.bidirectional,
      _ => EnergyFlowDirection.none,
    };
  }

  Map<String, dynamic> toJson() => {
    'power_kw': powerKw,
    'energy_today_kwh': energyTodayKwh,
    'voltage': voltage,
    'current': current,
    'frequency': frequency,
    'soc': soc,
    'temperature': temperature,
    'flow_direction': flowDirection.name,
    'timestamp': timestamp.toIso8601String(),
  };
}

/// Main Device model
class Device {
  final String id;
  final String name;
  final DeviceType type;
  final Protocol protocol;
  final String address;
  final String manufacturer;
  final String model;
  final String firmwareVersion;
  final ConnectionState connectionState;
  final DateTime lastSeen;
  final DeviceCapabilities capabilities;
  final DeviceTelemetry? telemetry;
  final Map<String, dynamic> metadata;

  const Device({
    required this.id,
    required this.name,
    required this.type,
    required this.protocol,
    required this.address,
    this.manufacturer = 'Unknown',
    this.model = 'Unknown',
    this.firmwareVersion = '0.0.0',
    this.connectionState = ConnectionState.disconnected,
    required this.lastSeen,
    this.capabilities = const DeviceCapabilities(),
    this.telemetry,
    this.metadata = const {},
  });

  bool get isOnline => connectionState == ConnectionState.connected;
  bool get isCharging => telemetry?.flowDirection == EnergyFlowDirection.importing;
  bool get isDischarging => telemetry?.flowDirection == EnergyFlowDirection.exporting;

  factory Device.fromJson(Map<String, dynamic> json) {
    return Device(
      id: json['id'] ?? '',
      name: json['name'] ?? 'Unknown Device',
      type: _parseDeviceType(json['type']),
      protocol: _parseProtocol(json['protocol']),
      address: json['address'] ?? '',
      manufacturer: json['manufacturer'] ?? 'Unknown',
      model: json['model'] ?? 'Unknown',
      firmwareVersion: json['firmware_version'] ?? '0.0.0',
      connectionState: _parseConnectionState(json['connection_state']),
      lastSeen: DateTime.tryParse(json['last_seen'] ?? '') ?? DateTime.now(),
      capabilities: json['capabilities'] != null
          ? DeviceCapabilities.fromJson(json['capabilities'])
          : const DeviceCapabilities(),
      telemetry: json['telemetry'] != null
          ? DeviceTelemetry.fromJson(json['telemetry'])
          : null,
      metadata: json['metadata'] ?? {},
    );
  }

  static DeviceType _parseDeviceType(String? type) {
    return switch (type) {
      'ev_charger' => DeviceType.evCharger,
      'battery' => DeviceType.battery,
      'solar' || 'solar_inverter' => DeviceType.solarInverter,
      'meter' || 'smart_meter' => DeviceType.smartMeter,
      'hvac' => DeviceType.hvac,
      'water_heater' => DeviceType.waterHeater,
      'vehicle' => DeviceType.vehicle,
      'smart_plug' => DeviceType.smartPlug,
      _ => DeviceType.unknown,
    };
  }

  static Protocol _parseProtocol(String? protocol) {
    return switch (protocol) {
      'modbus' => Protocol.modbus,
      'sunspec' => Protocol.sunspec,
      'ocpp' => Protocol.ocpp,
      'iso15118' => Protocol.iso15118,
      'matter' => Protocol.matter,
      'zigbee' => Protocol.zigbee,
      'zwave' => Protocol.zwave,
      _ => Protocol.http,
    };
  }

  static ConnectionState _parseConnectionState(String? state) {
    return switch (state) {
      'connecting' => ConnectionState.connecting,
      'connected' => ConnectionState.connected,
      'error' => ConnectionState.error,
      _ => ConnectionState.disconnected,
    };
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'protocol': protocol.name,
    'address': address,
    'manufacturer': manufacturer,
    'model': model,
    'firmware_version': firmwareVersion,
    'connection_state': connectionState.name,
    'last_seen': lastSeen.toIso8601String(),
    'capabilities': capabilities.toJson(),
    'telemetry': telemetry?.toJson(),
    'metadata': metadata,
  };

  Device copyWith({
    String? id,
    String? name,
    DeviceType? type,
    Protocol? protocol,
    String? address,
    String? manufacturer,
    String? model,
    String? firmwareVersion,
    ConnectionState? connectionState,
    DateTime? lastSeen,
    DeviceCapabilities? capabilities,
    DeviceTelemetry? telemetry,
    Map<String, dynamic>? metadata,
  }) {
    return Device(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      protocol: protocol ?? this.protocol,
      address: address ?? this.address,
      manufacturer: manufacturer ?? this.manufacturer,
      model: model ?? this.model,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      connectionState: connectionState ?? this.connectionState,
      lastSeen: lastSeen ?? this.lastSeen,
      capabilities: capabilities ?? this.capabilities,
      telemetry: telemetry ?? this.telemetry,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Device &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() => 'Device($name, $type, $connectionState)';
}

/// V2G Session model
class V2GSession {
  final String sessionId;
  final String vehicleId;
  final String mode;
  final String status;
  final double currentPowerKw;
  final double targetSoc;
  final double currentSoc;
  final double energyDeliveredKwh;
  final double energyReceivedKwh;
  final DateTime startTime;
  final DateTime? estimatedCompletion;

  const V2GSession({
    required this.sessionId,
    required this.vehicleId,
    required this.mode,
    required this.status,
    this.currentPowerKw = 0,
    this.targetSoc = 80,
    this.currentSoc = 0,
    this.energyDeliveredKwh = 0,
    this.energyReceivedKwh = 0,
    required this.startTime,
    this.estimatedCompletion,
  });

  factory V2GSession.fromJson(Map<String, dynamic> json) {
    return V2GSession(
      sessionId: json['session_id'] ?? '',
      vehicleId: json['vehicle_id'] ?? '',
      mode: json['mode'] ?? 'charge',
      status: json['status'] ?? 'unknown',
      currentPowerKw: (json['current_power_kw'] ?? 0).toDouble(),
      targetSoc: (json['target_soc'] ?? 80).toDouble(),
      currentSoc: (json['current_soc'] ?? 0).toDouble(),
      energyDeliveredKwh: (json['energy_delivered_kwh'] ?? 0).toDouble(),
      energyReceivedKwh: (json['energy_received_kwh'] ?? 0).toDouble(),
      startTime: DateTime.tryParse(json['start_time'] ?? '') ?? DateTime.now(),
      estimatedCompletion: json['estimated_completion'] != null
          ? DateTime.tryParse(json['estimated_completion'])
          : null,
    );
  }

  bool get isActive => status == 'charging' || status == 'discharging';
  bool get isV2G => mode == 'bidirectional' || mode == 'discharge';
}

/// ZK Attestation model
class ZKAttestation {
  final String commitment;
  final List<String> proof;
  final int energyBucket;
  final DateTime timestamp;
  final bool verified;

  const ZKAttestation({
    required this.commitment,
    required this.proof,
    required this.energyBucket,
    required this.timestamp,
    this.verified = false,
  });

  factory ZKAttestation.fromJson(Map<String, dynamic> json) {
    return ZKAttestation(
      commitment: json['commitment'] ?? '',
      proof: List<String>.from(json['proof'] ?? []),
      energyBucket: json['energy_bucket'] ?? 0,
      timestamp: DateTime.tryParse(json['timestamp'] ?? '') ?? DateTime.now(),
      verified: json['verified'] ?? false,
    );
  }

  /// Human-readable energy range for the bucket
  String get energyRange {
    const ranges = [
      '0-1 kWh',
      '1-5 kWh',
      '5-10 kWh',
      '10-25 kWh',
      '25-50 kWh',
      '50-100 kWh',
      '100-250 kWh',
      '250-500 kWh',
      '500-1000 kWh',
      '1000+ kWh',
    ];
    return ranges[energyBucket.clamp(0, 9)];
  }
}
