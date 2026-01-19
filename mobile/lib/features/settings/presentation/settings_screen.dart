import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/arc_design_system.dart';
import '../../../core/services/gemini_service.dart';

/// Settings State
class SettingsState {
  final bool darkMode;
  final bool hapticFeedback;
  final bool codeOverlay;
  final String apiEndpoint;
  final String zkNetwork;
  final double targetSOC;
  final double minSOC;
  final double maxSOC;
  final bool v2gEnabled;
  final bool arbitrageEnabled;
  final String gridOperator;
  final bool privacyMode;
  final String anonymityLevel;
  final bool geminiConnected;

  const SettingsState({
    this.darkMode = true,
    this.hapticFeedback = true,
    this.codeOverlay = true,
    this.apiEndpoint = 'https://arc.local:8443',
    this.zkNetwork = 'starknet-mainnet',
    this.targetSOC = 50,
    this.minSOC = 20,
    this.maxSOC = 80,
    this.v2gEnabled = true,
    this.arbitrageEnabled = true,
    this.gridOperator = 'auto',
    this.privacyMode = true,
    this.anonymityLevel = 'maximum',
    this.geminiConnected = false,
  });

  SettingsState copyWith({
    bool? darkMode,
    bool? hapticFeedback,
    bool? codeOverlay,
    String? apiEndpoint,
    String? zkNetwork,
    double? targetSOC,
    double? minSOC,
    double? maxSOC,
    bool? v2gEnabled,
    bool? arbitrageEnabled,
    String? gridOperator,
    bool? privacyMode,
    String? anonymityLevel,
    bool? geminiConnected,
  }) {
    return SettingsState(
      darkMode: darkMode ?? this.darkMode,
      hapticFeedback: hapticFeedback ?? this.hapticFeedback,
      codeOverlay: codeOverlay ?? this.codeOverlay,
      apiEndpoint: apiEndpoint ?? this.apiEndpoint,
      zkNetwork: zkNetwork ?? this.zkNetwork,
      targetSOC: targetSOC ?? this.targetSOC,
      minSOC: minSOC ?? this.minSOC,
      maxSOC: maxSOC ?? this.maxSOC,
      v2gEnabled: v2gEnabled ?? this.v2gEnabled,
      arbitrageEnabled: arbitrageEnabled ?? this.arbitrageEnabled,
      gridOperator: gridOperator ?? this.gridOperator,
      privacyMode: privacyMode ?? this.privacyMode,
      anonymityLevel: anonymityLevel ?? this.anonymityLevel,
      geminiConnected: geminiConnected ?? this.geminiConnected,
    );
  }
}

/// Settings Provider
final settingsProvider = StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier();
});

class SettingsNotifier extends StateNotifier<SettingsState> {
  SettingsNotifier() : super(const SettingsState()) {
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final box = await Hive.openBox('settings');
    state = state.copyWith(
      darkMode: box.get('darkMode', defaultValue: true),
      hapticFeedback: box.get('hapticFeedback', defaultValue: true),
      codeOverlay: box.get('codeOverlay', defaultValue: true),
      targetSOC: box.get('targetSOC', defaultValue: 50.0),
      minSOC: box.get('minSOC', defaultValue: 20.0),
      maxSOC: box.get('maxSOC', defaultValue: 80.0),
      v2gEnabled: box.get('v2gEnabled', defaultValue: true),
      arbitrageEnabled: box.get('arbitrageEnabled', defaultValue: true),
      privacyMode: box.get('privacyMode', defaultValue: true),
    );
  }

  Future<void> _saveSettings() async {
    final box = await Hive.openBox('settings');
    await box.putAll({
      'darkMode': state.darkMode,
      'hapticFeedback': state.hapticFeedback,
      'codeOverlay': state.codeOverlay,
      'targetSOC': state.targetSOC,
      'minSOC': state.minSOC,
      'maxSOC': state.maxSOC,
      'v2gEnabled': state.v2gEnabled,
      'arbitrageEnabled': state.arbitrageEnabled,
      'privacyMode': state.privacyMode,
    });
  }

  void setDarkMode(bool value) {
    state = state.copyWith(darkMode: value);
    _saveSettings();
  }

  void setHapticFeedback(bool value) {
    state = state.copyWith(hapticFeedback: value);
    _saveSettings();
  }

  void setCodeOverlay(bool value) {
    state = state.copyWith(codeOverlay: value);
    _saveSettings();
  }

  void setTargetSOC(double value) {
    state = state.copyWith(targetSOC: value);
    _saveSettings();
  }

  void setMinSOC(double value) {
    state = state.copyWith(minSOC: value);
    _saveSettings();
  }

  void setMaxSOC(double value) {
    state = state.copyWith(maxSOC: value);
    _saveSettings();
  }

  void setV2GEnabled(bool value) {
    state = state.copyWith(v2gEnabled: value);
    _saveSettings();
  }

  void setArbitrageEnabled(bool value) {
    state = state.copyWith(arbitrageEnabled: value);
    _saveSettings();
  }

  void setPrivacyMode(bool value) {
    state = state.copyWith(privacyMode: value);
    _saveSettings();
  }

  void setAnonymityLevel(String value) {
    state = state.copyWith(anonymityLevel: value);
    _saveSettings();
  }

  void setZkNetwork(String value) {
    state = state.copyWith(zkNetwork: value);
    _saveSettings();
  }
  
  Future<bool> setGeminiApiKey(String apiKey) async {
    try {
      await GeminiService.instance.initialize(apiKey);
      state = state.copyWith(geminiConnected: true);
      // Save the key to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('gemini_api_key', apiKey);
      return true;
    } catch (e) {
      state = state.copyWith(geminiConnected: false);
      return false;
    }
  }
  
  void checkGeminiStatus() {
    state = state.copyWith(geminiConnected: GeminiService.instance.isInitialized);
  }
}

/// Settings Screen
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: _buildHeader()),
            SliverToBoxAdapter(child: _buildSection('DISPLAY', [
              _buildToggle('Dark Mode', 'Pure black AMOLED theme', state.darkMode, 
                  (v) => ref.read(settingsProvider.notifier).setDarkMode(v)),
              _buildToggle('Code Overlay', 'Show generative code stream', state.codeOverlay,
                  (v) => ref.read(settingsProvider.notifier).setCodeOverlay(v)),
              _buildToggle('Haptic Feedback', 'Tactile response on actions', state.hapticFeedback,
                  (v) => ref.read(settingsProvider.notifier).setHapticFeedback(v)),
            ])),
            SliverToBoxAdapter(child: _buildSection('V2G PROTOCOL', [
              _buildToggle('V2G Enabled', 'ISO 15118-20 bidirectional charging', state.v2gEnabled,
                  (v) => ref.read(settingsProvider.notifier).setV2GEnabled(v)),
              _buildSlider('Target SOC', '${state.targetSOC.toInt()}%', state.targetSOC, 20, 80,
                  (v) => ref.read(settingsProvider.notifier).setTargetSOC(v)),
              _buildSlider('Min SOC', '${state.minSOC.toInt()}%', state.minSOC, 10, 40,
                  (v) => ref.read(settingsProvider.notifier).setMinSOC(v)),
              _buildSlider('Max SOC', '${state.maxSOC.toInt()}%', state.maxSOC, 60, 100,
                  (v) => ref.read(settingsProvider.notifier).setMaxSOC(v)),
            ])),
            SliverToBoxAdapter(child: _buildSection('ARBITRAGE', [
              _buildToggle('Frequency Arbitrage', 'Grid frequency regulation for profit', state.arbitrageEnabled,
                  (v) => ref.read(settingsProvider.notifier).setArbitrageEnabled(v)),
              _buildSelector('Grid Operator', state.gridOperator, ['auto', 'CAISO', 'PJM', 'ERCOT', 'NYISO']),
            ])),
            SliverToBoxAdapter(child: _buildSection('ZK-PRIVACY', [
              _buildToggle('Privacy Mode', 'Zero-knowledge energy attestations', state.privacyMode,
                  (v) => ref.read(settingsProvider.notifier).setPrivacyMode(v)),
              _buildSelector('ZK Network', state.zkNetwork, ['starknet-mainnet', 'starknet-sepolia', 'zksync-mainnet', 'polygon-zkevm']),
              _buildSelector('Anonymity Level', state.anonymityLevel, ['maximum', 'balanced', 'minimal']),
            ])),
            SliverToBoxAdapter(child: _buildSection('NEURAL NETWORK', [
              _buildInfoRow('Model', 'Liquid-CfC-64'),
              _buildInfoRow('ODE Solver', 'Dopri5'),
              _buildInfoRow('Latency', '<5ms'),
              _buildInfoRow('Last Trained', '2 hours ago'),
            ])),
            SliverToBoxAdapter(child: _buildGeminiSection(context, ref, state)),
            SliverToBoxAdapter(child: _buildSection('SYSTEM', [
              _buildInfoRow('Version', '1.0.0-alpha'),
              _buildInfoRow('Build', '2024.01.15'),
              _buildInfoRow('Protocol', 'ISO 15118-20'),
              _buildInfoRow('Rust Core', 'v0.1.0'),
            ])),
            SliverToBoxAdapter(child: _buildDangerZone(ref)),
            const SliverPadding(padding: EdgeInsets.only(bottom: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.secondary, width: ARCBorders.thick),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'SYSTEM',
            style: ARCTypography.mono(
              size: 24,
              weight: FontWeight.w900,
              color: ARCColors.textPrimary,
            ),
          ),
          Text(
            'CONFIGURATION',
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

  Widget _buildSection(String title, List<Widget> children) {
    return Container(
      margin: const EdgeInsets.fromLTRB(ARCSpacing.md, 0, ARCSpacing.md, ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: ARCColors.surfaceBorder, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(ARCSpacing.sm),
            decoration: BoxDecoration(
              color: ARCColors.secondary,
            ),
            child: Text(
              title,
              style: ARCTypography.mono(
                size: 11,
                weight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: Colors.black, width: 2),
              ),
            ),
            child: Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: ARCColors.primary,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  Widget _buildToggle(String title, String subtitle, bool value, Function(bool) onChanged) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.surfaceBorder.withOpacity(0.3)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9,
                    color: ARCColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: ARCColors.accent,
            activeTrackColor: ARCColors.accent.withOpacity(0.3),
            inactiveThumbColor: ARCColors.textSecondary,
            inactiveTrackColor: ARCColors.surfaceBorder,
          ),
        ],
      ),
    );
  }

  Widget _buildSlider(String title, String value, double current, double min, double max, Function(double) onChanged) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.surfaceBorder.withOpacity(0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: ARCColors.accent.withOpacity(0.1),
                  border: Border.all(color: ARCColors.accent),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: ARCColors.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderThemeData(
              activeTrackColor: ARCColors.accent,
              inactiveTrackColor: ARCColors.surfaceBorder,
              thumbColor: ARCColors.accent,
              overlayColor: ARCColors.accent.withOpacity(0.2),
              trackHeight: 4,
            ),
            child: Slider(
              value: current,
              min: min,
              max: max,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelector(String title, String current, List<String> options) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.surfaceBorder.withOpacity(0.3)),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 12,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((opt) {
              final isSelected = opt == current;
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: isSelected ? ARCColors.accent.withOpacity(0.1) : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? ARCColors.accent : ARCColors.surfaceBorder,
                  ),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  opt.toUpperCase(),
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    color: isSelected ? ARCColors.accent : ARCColors.textSecondary,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String title, String value) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.surfaceBorder.withOpacity(0.3)),
        ),
      ),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: ARCColors.textSecondary,
            ),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeminiSection(BuildContext context, WidgetRef ref, SettingsState state) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border.all(color: state.geminiConnected ? ARCColors.primary : ARCColors.surfaceBorder),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: ARCColors.surfaceBorder),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.auto_awesome,
                  size: 14,
                  color: state.geminiConnected ? ARCColors.primary : ARCColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  'GEMINI AI',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: state.geminiConnected ? ARCColors.primary : ARCColors.textSecondary,
                    letterSpacing: 1,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: state.geminiConnected 
                        ? ARCColors.primary.withOpacity(0.1) 
                        : ARCColors.surfaceBorder.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    state.geminiConnected ? 'CONNECTED' : 'OFFLINE',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: state.geminiConnected ? ARCColors.primary : ARCColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: () => _showGeminiApiDialog(context, ref),
            child: Container(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.geminiConnected ? 'API Key Connected' : 'Configure API Key',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          state.geminiConnected 
                              ? 'Gemini 1.5 Flash enabled for AI assistant'
                              : 'Tap to enter your Google Gemini API key',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 9,
                            color: ARCColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    state.geminiConnected ? Icons.check_circle : Icons.arrow_forward_ios,
                    color: state.geminiConnected ? ARCColors.primary : ARCColors.textSecondary,
                    size: 16,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  void _showGeminiApiDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: ARCColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: ARCColors.primary),
        ),
        title: Row(
          children: [
            Icon(Icons.key, color: ARCColors.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'GEMINI API KEY',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: ARCColors.primary,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Enter your Google Gemini API key to enable advanced AI features in the assistant.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: ARCColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12,
                color: Colors.white,
              ),
              decoration: InputDecoration(
                hintText: 'AIza...',
                hintStyle: TextStyle(color: ARCColors.textSecondary),
                filled: true,
                fillColor: ARCColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: ARCColors.surfaceBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: ARCColors.surfaceBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: ARCColors.primary),
                ),
              ),
              obscureText: true,
            ),
            const SizedBox(height: 8),
            Text(
              'Get your free API key from ai.google.dev',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: ARCColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CANCEL', style: TextStyle(color: ARCColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () async {
              if (controller.text.trim().isNotEmpty) {
                final success = await ref.read(settingsProvider.notifier).setGeminiApiKey(controller.text.trim());
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(success ? 'Gemini connected successfully!' : 'Failed to connect. Check your API key.'),
                      backgroundColor: success ? ARCColors.primary : ARCColors.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: ARCColors.primary,
              foregroundColor: ARCColors.background,
            ),
            child: const Text('CONNECT'),
          ),
        ],
      ),
    );
  }

  Widget _buildDangerZone(WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.error.withOpacity(0.05),
        border: Border.all(color: ARCColors.error.withOpacity(0.3)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(color: ARCColors.error.withOpacity(0.3)),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber, color: ARCColors.error, size: 16),
                const SizedBox(width: 8),
                Text(
                  'DANGER ZONE',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: ARCColors.error,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
          ),
          _buildDangerButton('Reset Neural Network', 'Clear all learned patterns'),
          _buildDangerButton('Delete ZK Proofs', 'Remove local attestation cache'),
          _buildDangerButton('Factory Reset', 'Restore default settings'),
        ],
      ),
    );
  }

  Widget _buildDangerButton(String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: ARCColors.error.withOpacity(0.2)),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: ARCColors.error,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 9,
                    color: ARCColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right, color: ARCColors.error, size: 20),
        ],
      ),
    );
  }
}
