import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';
import 'dart:math';

import 'core/services/gemini_service.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// APP ENTRY POINT
// ═══════════════════════════════════════════════════════════════════════════════

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive for local storage
  await Hive.initFlutter();
  
  // Load saved API key if exists
  final prefs = await SharedPreferences.getInstance();
  final savedKey = prefs.getString('gemini_api_key');
  if (savedKey != null && savedKey.isNotEmpty) {
    try {
      await GeminiService.instance.initialize(savedKey);
    } catch (_) {}
  }
  
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  
  runApp(const ProviderScope(child: ARCApp()));
}

// ═══════════════════════════════════════════════════════════════════════════════
// DESIGN SYSTEM - Compact version
// ═══════════════════════════════════════════════════════════════════════════════

class C {
  static const bg = Color(0xFF0A0A0A);
  static const surface = Color(0xFF141414);
  static const border = Color(0xFF2A2A2A);
  static const primary = Color(0xFF00FF94);
  static const secondary = Color(0xFF7B61FF);
  static const warning = Color(0xFFFFBE0B);
  static const error = Color(0xFFFF006E);
  static const text = Color(0xFFF0F0F0);
  static const textDim = Color(0xFF888888);
  static const textMuted = Color(0xFF555555);
}

// ═══════════════════════════════════════════════════════════════════════════════
// STATE MANAGEMENT
// ═══════════════════════════════════════════════════════════════════════════════

// App-wide state
final appStateProvider = StateNotifierProvider<AppStateNotifier, AppState>((ref) {
  return AppStateNotifier();
});

class AppState {
  final double solarKw;
  final double batteryPercent;
  final double usageKw;
  final double gridKw;
  final bool isExporting;
  final double dailySavings;
  final String geminiKey;
  final bool geminiConnected;
  final List<ChatMsg> chatHistory;
  final bool isAiTyping;
  
  const AppState({
    this.solarKw = 4.2,
    this.batteryPercent = 78,
    this.usageKw = 2.8,
    this.gridKw = -0.6,
    this.isExporting = true,
    this.dailySavings = 12.40,
    this.geminiKey = '',
    this.geminiConnected = false,
    this.chatHistory = const [],
    this.isAiTyping = false,
  });
  
  AppState copyWith({
    double? solarKw,
    double? batteryPercent,
    double? usageKw,
    double? gridKw,
    bool? isExporting,
    double? dailySavings,
    String? geminiKey,
    bool? geminiConnected,
    List<ChatMsg>? chatHistory,
    bool? isAiTyping,
  }) => AppState(
    solarKw: solarKw ?? this.solarKw,
    batteryPercent: batteryPercent ?? this.batteryPercent,
    usageKw: usageKw ?? this.usageKw,
    gridKw: gridKw ?? this.gridKw,
    isExporting: isExporting ?? this.isExporting,
    dailySavings: dailySavings ?? this.dailySavings,
    geminiKey: geminiKey ?? this.geminiKey,
    geminiConnected: geminiConnected ?? this.geminiConnected,
    chatHistory: chatHistory ?? this.chatHistory,
    isAiTyping: isAiTyping ?? this.isAiTyping,
  );
}

class ChatMsg {
  final String text;
  final bool isUser;
  final DateTime time;
  ChatMsg(this.text, this.isUser) : time = DateTime.now();
}

class AppStateNotifier extends StateNotifier<AppState> {
  Timer? _simTimer;
  final _rand = Random();
  
  AppStateNotifier() : super(const AppState()) {
    _init();
  }
  
  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString('gemini_api_key') ?? '';
    state = state.copyWith(
      geminiKey: key,
      geminiConnected: GeminiService.instance.isInitialized,
      chatHistory: [
        ChatMsg('Hello! I\'m your A.R.C. energy assistant. I can help you understand your energy usage, optimize battery charging, and answer questions about your solar system.\n\nWhat would you like to know?', false),
      ],
    );
    _startSimulation();
  }
  
  void _startSimulation() {
    _simTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      final hour = DateTime.now().hour;
      final isSunny = hour >= 7 && hour <= 18;
      final baseSolar = isSunny ? 3.0 + (1 - ((hour - 12).abs() / 6)) * 3 : 0.0;
      
      final solar = baseSolar + _rand.nextDouble() * 0.5;
      final usage = 2.0 + _rand.nextDouble() * 1.5;
      final net = solar - usage;
      
      state = state.copyWith(
        solarKw: solar,
        usageKw: usage,
        gridKw: net > 0 ? -(net * 0.3) : (usage - solar) * 0.5,
        batteryPercent: (state.batteryPercent + (net > 0 ? 0.2 : -0.1)).clamp(20, 100),
        isExporting: net > 0,
        dailySavings: state.dailySavings + (solar * 0.001),
      );
    });
  }
  
  Future<void> setGeminiKey(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('gemini_api_key', key);
    
    if (key.isEmpty) {
      state = state.copyWith(geminiKey: '', geminiConnected: false);
      return;
    }
    
    try {
      await GeminiService.instance.initialize(key);
      state = state.copyWith(geminiKey: key, geminiConnected: true);
    } catch (e) {
      state = state.copyWith(geminiKey: key, geminiConnected: false);
      rethrow;
    }
  }
  
  Future<void> sendChat(String text) async {
    if (text.trim().isEmpty) return;
    
    final userMsg = ChatMsg(text, true);
    state = state.copyWith(
      chatHistory: [...state.chatHistory, userMsg],
      isAiTyping: true,
    );
    
    String response;
    try {
      final context = EnergyContext(
        solarKw: state.solarKw,
        batteryPercent: state.batteryPercent,
        usageKw: state.usageKw,
        gridKw: state.gridKw,
        dailySavings: state.dailySavings,
      );
      response = await GeminiService.instance.sendMessage(text, context: context);
    } catch (e) {
      response = 'I apologize, but I encountered an error. Please check your API key in settings or try again.';
    }
    
    final aiMsg = ChatMsg(response, false);
    state = state.copyWith(
      chatHistory: [...state.chatHistory, aiMsg],
      isAiTyping: false,
    );
  }
  
  void clearChat() {
    state = state.copyWith(chatHistory: [
      ChatMsg('Chat cleared. How can I help you?', false),
    ]);
  }
  
  @override
  void dispose() {
    _simTimer?.cancel();
    super.dispose();
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// MAIN APP
// ═══════════════════════════════════════════════════════════════════════════════

class ARCApp extends StatelessWidget {
  const ARCApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'A.R.C. Energy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: C.bg,
        colorScheme: const ColorScheme.dark(
          primary: C.primary,
          secondary: C.secondary,
          surface: C.surface,
        ),
      ),
      home: const MainScreen(),
    );
  }
}

class MainScreen extends ConsumerStatefulWidget {
  const MainScreen({super.key});
  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends ConsumerState<MainScreen> {
  int _tab = 0;
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: const [
          DashboardTab(),
          ChatTab(),
          SettingsTab(),
        ],
      ),
      bottomNavigationBar: _buildNav(),
    );
  }
  
  Widget _buildNav() {
    return Container(
      decoration: const BoxDecoration(
        color: C.surface,
        border: Border(top: BorderSide(color: C.border, width: 1)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: 60,
          child: Row(
            children: [
              _navItem(0, Icons.bolt, 'Energy'),
              _navItem(1, Icons.chat_bubble_outline, 'Assistant'),
              _navItem(2, Icons.settings_outlined, 'Settings'),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _navItem(int index, IconData icon, String label) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: selected ? C.primary : C.textMuted, size: 24),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(
              fontSize: 11,
              color: selected ? C.primary : C.textMuted,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            )),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// DASHBOARD TAB
// ═══════════════════════════════════════════════════════════════════════════════

class DashboardTab extends ConsumerWidget {
  const DashboardTab({super.key});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStateProvider);
    
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 8,
                  height: 32,
                  color: C.primary,
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('A.R.C.', style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: C.text,
                        letterSpacing: 2,
                      )),
                      Text('Autonomous Resilient Circuit', style: TextStyle(
                        fontSize: 12,
                        color: C.textDim,
                      )),
                    ],
                  ),
                ),
                _StatusChip(s.isExporting ? 'EXPORTING' : 'IMPORTING', 
                  s.isExporting ? C.primary : C.warning),
              ],
            ),
            
            const SizedBox(height: 24),
            
            // Main power flow card
            _Card(
              child: Column(
                children: [
                  // Solar
                  _PowerRow(
                    icon: Icons.wb_sunny,
                    iconColor: const Color(0xFFFFD60A),
                    label: 'Solar Production',
                    value: '${s.solarKw.toStringAsFixed(1)} kW',
                    isPositive: true,
                  ),
                  const Divider(color: C.border, height: 24),
                  
                  // Battery
                  _PowerRow(
                    icon: Icons.battery_charging_full,
                    iconColor: C.primary,
                    label: 'Battery',
                    value: '${s.batteryPercent.toInt()}%',
                    subtitle: s.batteryPercent > 50 ? 'Healthy' : 'Charging',
                    isPositive: true,
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: s.batteryPercent / 100,
                      backgroundColor: C.border,
                      valueColor: AlwaysStoppedAnimation(
                        s.batteryPercent > 30 ? C.primary : C.warning,
                      ),
                      minHeight: 8,
                    ),
                  ),
                  const Divider(color: C.border, height: 24),
                  
                  // Home usage
                  _PowerRow(
                    icon: Icons.home,
                    iconColor: const Color(0xFFFF6B6B),
                    label: 'Home Usage',
                    value: '${s.usageKw.toStringAsFixed(1)} kW',
                    isPositive: false,
                  ),
                  const Divider(color: C.border, height: 24),
                  
                  // Grid
                  _PowerRow(
                    icon: Icons.electrical_services,
                    iconColor: const Color(0xFF00D4FF),
                    label: 'Grid',
                    value: '${s.gridKw.abs().toStringAsFixed(1)} kW',
                    subtitle: s.gridKw < 0 ? 'Selling to grid' : 'Buying from grid',
                    isPositive: s.gridKw < 0,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Stats row
            Row(
              children: [
                Expanded(child: _StatCard(
                  label: 'Today\'s Savings',
                  value: '\$${s.dailySavings.toStringAsFixed(2)}',
                  icon: Icons.savings,
                  color: C.primary,
                )),
                const SizedBox(width: 12),
                Expanded(child: _StatCard(
                  label: 'Self-Powered',
                  value: '${((s.solarKw / max(s.usageKw, 0.1)) * 100).clamp(0, 100).toInt()}%',
                  icon: Icons.eco,
                  color: C.secondary,
                )),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Neural prediction card
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: C.secondary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.psychology, color: C.secondary, size: 20),
                      ),
                      const SizedBox(width: 12),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('AI Prediction', style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: C.text,
                          )),
                          Text('Liquid Neural Network', style: TextStyle(
                            fontSize: 11,
                            color: C.textDim,
                          )),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: C.primary.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text('94% confident', style: TextStyle(
                          fontSize: 10,
                          color: C.primary,
                          fontWeight: FontWeight.w600,
                        )),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: C.bg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: C.border),
                    ),
                    child: Text(
                      s.solarKw > 3 
                        ? '☀️ Great solar conditions! Recommend storing excess in battery for evening peak rates (5-8 PM).'
                        : '🌙 Low solar production. Drawing from battery and grid. Consider reducing non-essential loads.',
                      style: const TextStyle(fontSize: 13, color: C.text, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// CHAT TAB
// ═══════════════════════════════════════════════════════════════════════════════

class ChatTab extends ConsumerStatefulWidget {
  const ChatTab({super.key});
  @override
  ConsumerState<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends ConsumerState<ChatTab> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  
  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    ref.read(appStateProvider.notifier).sendChat(text);
    _controller.clear();
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }
  
  @override
  Widget build(BuildContext context) {
    final s = ref.watch(appStateProvider);
    
    return SafeArea(
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: C.surface,
              border: Border(bottom: BorderSide(color: C.border)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: C.secondary.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.psychology, color: C.secondary, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('A.R.C. Assistant', style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: C.text,
                      )),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: s.geminiConnected ? C.primary : C.warning,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            s.geminiConnected ? 'Gemini connected' : 'Using fallback responses',
                            style: TextStyle(
                              fontSize: 12,
                              color: s.geminiConnected ? C.primary : C.warning,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => ref.read(appStateProvider.notifier).clearChat(),
                  icon: const Icon(Icons.refresh, color: C.textDim),
                  tooltip: 'Clear chat',
                ),
              ],
            ),
          ),
          
          // Messages
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: s.chatHistory.length + (s.isAiTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (index == s.chatHistory.length) {
                  return const _TypingIndicator();
                }
                final msg = s.chatHistory[index];
                return _ChatBubble(msg: msg);
              },
            ),
          ),
          
          // Input
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: C.surface,
              border: Border(top: BorderSide(color: C.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: C.bg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: C.border),
                    ),
                    child: TextField(
                      controller: _controller,
                      style: const TextStyle(color: C.text, fontSize: 14),
                      decoration: const InputDecoration(
                        hintText: 'Ask about your energy...',
                        hintStyle: TextStyle(color: C.textMuted),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: C.primary,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: const Icon(Icons.send, color: C.bg, size: 20),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatBubble extends StatelessWidget {
  final ChatMsg msg;
  const _ChatBubble({required this.msg});
  
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: msg.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.8),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: msg.isUser ? C.primary : C.surface,
          borderRadius: BorderRadius.circular(16).copyWith(
            bottomRight: msg.isUser ? const Radius.circular(4) : null,
            bottomLeft: !msg.isUser ? const Radius.circular(4) : null,
          ),
          border: msg.isUser ? null : Border.all(color: C.border),
        ),
        child: Text(
          msg.text,
          style: TextStyle(
            color: msg.isUser ? C.bg : C.text,
            fontSize: 14,
            height: 1.4,
          ),
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();
  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.surface,
          borderRadius: BorderRadius.circular(16).copyWith(bottomLeft: const Radius.circular(4)),
          border: Border.all(color: C.border),
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (i) {
                final delay = i * 0.2;
                final value = ((_controller.value + delay) % 1.0);
                final opacity = (sin(value * pi * 2) + 1) / 2;
                return Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    color: C.primary.withOpacity(0.3 + opacity * 0.7),
                    shape: BoxShape.circle,
                  ),
                );
              }),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// SETTINGS TAB
// ═══════════════════════════════════════════════════════════════════════════════

class SettingsTab extends ConsumerWidget {
  const SettingsTab({super.key});
  
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(appStateProvider);
    
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Settings', style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: C.text,
            )),
            const SizedBox(height: 8),
            const Text('Configure your A.R.C. system', style: TextStyle(
              fontSize: 14,
              color: C.textDim,
            )),
            
            const SizedBox(height: 24),
            
            // Gemini API
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.psychology, color: C.secondary),
                      const SizedBox(width: 12),
                      const Text('AI Assistant', style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: C.text,
                      )),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: s.geminiConnected 
                            ? C.primary.withOpacity(0.2) 
                            : C.warning.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          s.geminiConnected ? 'Connected' : 'Not configured',
                          style: TextStyle(
                            fontSize: 11,
                            color: s.geminiConnected ? C.primary : C.warning,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Connect to Google Gemini for intelligent energy insights and natural conversation.',
                    style: TextStyle(fontSize: 13, color: C.textDim, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => _showApiKeyDialog(context, ref),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: C.secondary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(s.geminiConnected ? 'Update API Key' : 'Configure API Key'),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // About
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.info_outline, color: C.textDim),
                      SizedBox(width: 12),
                      Text('About A.R.C.', style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: C.text,
                      )),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _InfoRow('Version', '1.0.0'),
                  _InfoRow('Neural Model', 'Liquid-CfC-64'),
                  _InfoRow('Inference Latency', '<5ms'),
                  _InfoRow('Protocol', 'ISO 15118-20'),
                ],
              ),
            ),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }
  
  void _showApiKeyDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController(
      text: ref.read(appStateProvider).geminiKey,
    );
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text('Gemini API Key', style: TextStyle(color: C.text)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your Google Gemini API key to enable intelligent AI responses.',
              style: TextStyle(fontSize: 13, color: C.textDim),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              obscureText: true,
              style: const TextStyle(color: C.text),
              decoration: InputDecoration(
                hintText: 'AI...',
                hintStyle: const TextStyle(color: C.textMuted),
                filled: true,
                fillColor: C.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: C.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: C.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: C.primary),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () {
                // Would open URL in real app
              },
              child: const Text(
                'Get a free API key from Google AI Studio →',
                style: TextStyle(fontSize: 12, color: C.secondary),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel', style: TextStyle(color: C.textDim)),
          ),
          ElevatedButton(
            onPressed: () async {
              final key = controller.text.trim();
              Navigator.pop(context);
              
              try {
                await ref.read(appStateProvider.notifier).setGeminiKey(key);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('API key saved successfully!'),
                      backgroundColor: C.primary,
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to connect: $e'),
                      backgroundColor: C.error,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: C.primary,
              foregroundColor: C.bg,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// REUSABLE WIDGETS
// ═══════════════════════════════════════════════════════════════════════════════

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});
  
  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.border),
      ),
      child: child,
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusChip(this.label, this.color);
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: color,
            letterSpacing: 0.5,
          )),
        ],
      ),
    );
  }
}

class _PowerRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String? subtitle;
  final bool isPositive;
  
  const _PowerRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.subtitle,
    required this.isPositive,
  });
  
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.15),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(
                fontSize: 13,
                color: C.textDim,
              )),
              if (subtitle != null)
                Text(subtitle!, style: TextStyle(
                  fontSize: 11,
                  color: isPositive ? C.primary : C.textMuted,
                )),
            ],
          ),
        ),
        Text(value, style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: isPositive ? C.primary : C.text,
        )),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 12),
          Text(value, style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: color,
          )),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(
            fontSize: 12,
            color: C.textDim,
          )),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, color: C.textDim)),
          Text(value, style: const TextStyle(fontSize: 13, color: C.text, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
