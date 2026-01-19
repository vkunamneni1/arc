/// A.R.C. Mobile App Environment Configuration

class Environment {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );

  static const String wsBaseUrl = String.fromEnvironment(
    'WS_BASE_URL',
    defaultValue: 'ws://localhost:8000',
  );

  static const String starknetRpcUrl = String.fromEnvironment(
    'STARKNET_RPC_URL',
    defaultValue: 'http://localhost:5050',
  );

  static const String mqttBroker = String.fromEnvironment(
    'MQTT_BROKER',
    defaultValue: 'localhost',
  );

  static const int mqttPort = int.fromEnvironment(
    'MQTT_PORT',
    defaultValue: 1883,
  );

  static const bool enableGenerativeUI = bool.fromEnvironment(
    'ENABLE_GENERATIVE_UI',
    defaultValue: true,
  );

  static const bool enableTelemetry = bool.fromEnvironment(
    'ENABLE_TELEMETRY',
    defaultValue: true,
  );

  static const int inferenceTimeoutMs = int.fromEnvironment(
    'INFERENCE_TIMEOUT_MS',
    defaultValue: 5000,
  );

  static const String gridRegion = String.fromEnvironment(
    'GRID_REGION',
    defaultValue: 'CAISO',
  );

  /// Check if running in production
  static bool get isProduction {
    const env = String.fromEnvironment('ENV', defaultValue: 'development');
    return env == 'production';
  }

  /// Check if running in development
  static bool get isDevelopment => !isProduction;

  /// Get full API URL for a path
  static String apiUrl(String path) {
    return '$apiBaseUrl$path';
  }

  /// Get full WebSocket URL for a path
  static String wsUrl(String path) {
    return '$wsBaseUrl$path';
  }
}

/// Build configuration for different environments
class BuildConfig {
  /// Development configuration
  static const Map<String, String> development = {
    'API_BASE_URL': 'http://localhost:8000',
    'WS_BASE_URL': 'ws://localhost:8000',
    'STARKNET_RPC_URL': 'http://localhost:5050',
    'MQTT_BROKER': 'localhost',
    'ENV': 'development',
  };

  /// Staging configuration
  static const Map<String, String> staging = {
    'API_BASE_URL': 'https://api.staging.arc.energy',
    'WS_BASE_URL': 'wss://api.staging.arc.energy',
    'STARKNET_RPC_URL': 'https://starknet-sepolia.infura.io',
    'MQTT_BROKER': 'mqtt.staging.arc.energy',
    'ENV': 'staging',
  };

  /// Production configuration
  static const Map<String, String> production = {
    'API_BASE_URL': 'https://api.arc.energy',
    'WS_BASE_URL': 'wss://api.arc.energy',
    'STARKNET_RPC_URL': 'https://starknet-mainnet.infura.io',
    'MQTT_BROKER': 'mqtt.arc.energy',
    'ENV': 'production',
  };
}
