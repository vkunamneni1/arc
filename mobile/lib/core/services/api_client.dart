import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';

/// A.R.C. API Client
/// Handles communication with the A.R.C. backend
class ARCApiClient {
  final String baseUrl;
  final String wsUrl;
  final Duration timeout;
  
  WebSocketChannel? _telemetryChannel;
  WebSocketChannel? _eventsChannel;
  
  final StreamController<Map<String, dynamic>> _telemetryController = 
      StreamController.broadcast();
  final StreamController<Map<String, dynamic>> _eventsController = 
      StreamController.broadcast();

  ARCApiClient({
    this.baseUrl = 'http://localhost:8000',
    this.wsUrl = 'ws://localhost:8000',
    this.timeout = const Duration(seconds: 10),
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // HTTP HELPERS
  // ═══════════════════════════════════════════════════════════════════════════

  Future<dynamic> _get(String endpoint) async {
    final response = await http.get(
      Uri.parse('$baseUrl$endpoint'),
      headers: {'Content-Type': 'application/json'},
    ).timeout(timeout);
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw ARCApiException(response.statusCode, response.body);
    }
  }

  Future<Map<String, dynamic>> _post(
    String endpoint, 
    Map<String, dynamic> body,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl$endpoint'),
      headers: {'Content-Type': 'application/json'},
      body: json.encode(body),
    ).timeout(timeout);
    
    if (response.statusCode == 200 || response.statusCode == 201) {
      return json.decode(response.body);
    } else {
      throw ARCApiException(response.statusCode, response.body);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HEALTH & STATUS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Check API health
  Future<bool> checkHealth() async {
    try {
      final response = await _get('/health');
      return response['status'] == 'healthy';
    } catch (e) {
      return false;
    }
  }

  /// Get system status
  Future<Map<String, dynamic>> getStatus() async {
    return await _get('/status');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ML INFERENCE
  // ═══════════════════════════════════════════════════════════════════════════

  /// Run prediction through Liquid Neural Network
  Future<Map<String, dynamic>> predict(
    List<double> features, {
    bool includeUncertainty = false,
  }) async {
    return await _post('/ml/predict', {
      'features': features,
      'include_uncertainty': includeUncertainty,
    });
  }

  /// Trigger online adaptation
  Future<void> triggerAdaptation(List<double> features) async {
    await _post('/ml/adapt', {'features': features});
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ARBITRAGE
  // ═══════════════════════════════════════════════════════════════════════════

  /// Evaluate arbitrage opportunity
  Future<Map<String, dynamic>> evaluateArbitrage({
    required double gridFrequency,
    required double currentSoc,
    required double pricePerKwh,
  }) async {
    return await _post('/arbitrage/evaluate', {
      'grid_frequency': gridFrequency,
      'current_soc': currentSoc,
      'price_per_kwh': pricePerKwh,
    });
  }

  /// Start arbitrage agent
  Future<void> startArbitrage() async {
    await _post('/arbitrage/start', {});
  }

  /// Stop arbitrage agent
  Future<void> stopArbitrage() async {
    await _post('/arbitrage/stop', {});
  }

  /// Get arbitrage statistics
  Future<Map<String, dynamic>> getArbitrageStats() async {
    return await _get('/arbitrage/stats');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // V2G
  // ═══════════════════════════════════════════════════════════════════════════

  /// Start V2G session
  Future<Map<String, dynamic>> startV2GSession({
    required String vehicleId,
    required String mode,
    double targetSoc = 80.0,
    double maxPowerKw = 7.2,
  }) async {
    return await _post('/v2g/session/start', {
      'vehicle_id': vehicleId,
      'mode': mode,
      'target_soc': targetSoc,
      'max_power_kw': maxPowerKw,
    });
  }

  /// Stop V2G session
  Future<void> stopV2GSession(String sessionId) async {
    await _post('/v2g/session/$sessionId/stop', {});
  }

  /// Get V2G session status
  Future<Map<String, dynamic>> getV2GSession(String sessionId) async {
    return await _get('/v2g/session/$sessionId');
  }

  /// List all V2G sessions
  Future<List<Map<String, dynamic>>> listV2GSessions() async {
    final response = await _get('/v2g/sessions');
    return List<Map<String, dynamic>>.from(response);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // ZK PRIVACY
  // ═══════════════════════════════════════════════════════════════════════════

  /// Create ZK attestation
  Future<Map<String, dynamic>> createAttestation({
    required double energyKwh,
    required int timestamp,
    String anonymityLevel = 'maximum',
  }) async {
    return await _post('/zk/attest', {
      'energy_kwh': energyKwh,
      'timestamp': timestamp,
      'anonymity_level': anonymityLevel,
    });
  }

  /// Verify ZK attestation
  Future<bool> verifyAttestation(String commitment, List<String> proof) async {
    final response = await _post('/zk/verify', {
      'commitment': commitment,
      'proof': proof,
    });
    return response['valid'] == true;
  }

  /// Get ZK service stats
  Future<Map<String, dynamic>> getZKStats() async {
    return await _get('/zk/stats');
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DEVICES
  // ═══════════════════════════════════════════════════════════════════════════

  /// List all devices
  Future<List<Map<String, dynamic>>> listDevices() async {
    final response = await _get('/devices');
    return List<Map<String, dynamic>>.from(response);
  }

  /// Trigger device scan
  Future<void> scanDevices() async {
    await _post('/devices/scan', {});
  }

  /// Get device details
  Future<Map<String, dynamic>> getDevice(String deviceId) async {
    return await _get('/devices/$deviceId');
  }

  /// Send command to device
  Future<Map<String, dynamic>> sendDeviceCommand(
    String deviceId, 
    Map<String, dynamic> command,
  ) async {
    return await _post('/devices/$deviceId/command', command);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // WEBSOCKET STREAMS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Stream of telemetry data
  Stream<Map<String, dynamic>> get telemetryStream => _telemetryController.stream;

  /// Stream of system events
  Stream<Map<String, dynamic>> get eventsStream => _eventsController.stream;

  /// Connect to telemetry WebSocket
  void connectTelemetry() {
    _telemetryChannel = WebSocketChannel.connect(
      Uri.parse('$wsUrl/ws/telemetry'),
    );
    
    _telemetryChannel!.stream.listen(
      (data) {
        final decoded = json.decode(data);
        _telemetryController.add(decoded);
      },
      onError: (error) {
        _telemetryController.addError(error);
        // Reconnect after delay
        Future.delayed(const Duration(seconds: 5), connectTelemetry);
      },
      onDone: () {
        // Reconnect if connection closed
        Future.delayed(const Duration(seconds: 1), connectTelemetry);
      },
    );
  }

  /// Connect to events WebSocket
  void connectEvents() {
    _eventsChannel = WebSocketChannel.connect(
      Uri.parse('$wsUrl/ws/events'),
    );
    
    _eventsChannel!.stream.listen(
      (data) {
        final decoded = json.decode(data);
        _eventsController.add(decoded);
      },
      onError: (error) {
        _eventsController.addError(error);
        Future.delayed(const Duration(seconds: 5), connectEvents);
      },
    );
  }

  /// Disconnect all WebSockets
  void disconnect() {
    _telemetryChannel?.sink.close();
    _eventsChannel?.sink.close();
  }

  /// Dispose resources
  void dispose() {
    disconnect();
    _telemetryController.close();
    _eventsController.close();
  }
}

/// API Exception
class ARCApiException implements Exception {
  final int statusCode;
  final String message;

  ARCApiException(this.statusCode, this.message);

  @override
  String toString() => 'ARCApiException: [$statusCode] $message';
}
