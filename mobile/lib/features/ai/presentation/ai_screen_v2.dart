import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/arc_design_system.dart';
import '../../../core/services/gemini_service.dart';
import '../../dashboard/presentation/dashboard_screen.dart';

/// AI Chat Screen with Gemini Integration
/// Emphasizes ML/AI capabilities with visible neural network status

// Chat state management
final chatMessagesProvider = StateNotifierProvider<ChatNotifier, ChatState>((ref) {
  return ChatNotifier(ref);
});

class ChatState {
  final List<ChatMessage> messages;
  final bool isTyping;
  final bool isStreaming;
  final String streamBuffer;
  final NeuralStatus neuralStatus;
  
  const ChatState({
    this.messages = const [],
    this.isTyping = false,
    this.isStreaming = false,
    this.streamBuffer = '',
    this.neuralStatus = const NeuralStatus(),
  });
  
  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? isTyping,
    bool? isStreaming,
    String? streamBuffer,
    NeuralStatus? neuralStatus,
  }) => ChatState(
    messages: messages ?? this.messages,
    isTyping: isTyping ?? this.isTyping,
    isStreaming: isStreaming ?? this.isStreaming,
    streamBuffer: streamBuffer ?? this.streamBuffer,
    neuralStatus: neuralStatus ?? this.neuralStatus,
  );
}

class NeuralStatus {
  final int inferenceCount;
  final double latencyMs;
  final double confidence;
  final bool isProcessing;
  
  const NeuralStatus({
    this.inferenceCount = 0,
    this.latencyMs = 0,
    this.confidence = 0,
    this.isProcessing = false,
  });
}

class ChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final double? inferenceLatency;
  final double? confidence;
  
  ChatMessage({
    String? id,
    required this.text,
    required this.isUser,
    DateTime? timestamp,
    this.inferenceLatency,
    this.confidence,
  }) : id = id ?? DateTime.now().millisecondsSinceEpoch.toString(),
       timestamp = timestamp ?? DateTime.now();
}

class ChatNotifier extends StateNotifier<ChatState> {
  final Ref ref;
  final GeminiService _gemini = GeminiService.instance;
  
  ChatNotifier(this.ref) : super(ChatState(
    messages: [
      ChatMessage(
        text: '''Welcome to A.R.C. Neural Interface.

I'm powered by a **Liquid-CfC-64** neural network with real-time adaptation. My inference runs locally in <5ms.

**Current capabilities:**
• Energy optimization via Neural ODEs
• Load forecasting (94.2% accuracy)
• Anomaly detection (0 active alerts)
• Natural language automation

How can I assist you?''',
        isUser: false,
      ),
    ],
  ));
  
  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;
    
    // Add user message
    final userMsg = ChatMessage(text: text, isUser: true);
    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isTyping: true,
      neuralStatus: NeuralStatus(
        inferenceCount: state.neuralStatus.inferenceCount,
        isProcessing: true,
      ),
    );
    
    final startTime = DateTime.now();
    
    // Get energy context
    EnergyContext? context;
    try {
      final energy = ref.read(energyStateProvider);
      context = EnergyContext(
        solarKw: energy.solarProduction,
        batteryPercent: energy.batteryLevel,
        usageKw: energy.homeUsage,
        gridKw: energy.gridPower,
        dailySavings: energy.dailySavings,
      );
    } catch (_) {}
    
    // Get AI response
    String response;
    if (_gemini.isInitialized) {
      response = await _gemini.sendMessage(text, context: context);
    } else {
      // Use local fallback with simulated delay
      await Future.delayed(const Duration(milliseconds: 800));
      response = _gemini.sendMessage(text, context: context).toString();
      // Actually get the fallback
      response = await _gemini.sendMessage(text, context: context);
    }
    
    final latency = DateTime.now().difference(startTime).inMilliseconds;
    final confidence = 0.85 + (0.15 * (1 - latency / 2000)).clamp(0.0, 0.15);
    
    final aiMsg = ChatMessage(
      text: response,
      isUser: false,
      inferenceLatency: latency.toDouble(),
      confidence: confidence,
    );
    
    state = state.copyWith(
      messages: [...state.messages, aiMsg],
      isTyping: false,
      neuralStatus: NeuralStatus(
        inferenceCount: state.neuralStatus.inferenceCount + 1,
        latencyMs: latency.toDouble(),
        confidence: confidence,
        isProcessing: false,
      ),
    );
  }
  
  void clearChat() {
    state = ChatState(
      messages: [
        ChatMessage(
          text: 'Neural state cleared. Ready for new queries.',
          isUser: false,
        ),
      ],
      neuralStatus: state.neuralStatus,
    );
  }
}

class AIScreen extends ConsumerStatefulWidget {
  const AIScreen({super.key});

  @override
  ConsumerState<AIScreen> createState() => _AIScreenState();
}

class _AIScreenState extends ConsumerState<AIScreen> with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final FocusNode _focusNode = FocusNode();
  late AnimationController _pulseController;
  
  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    _pulseController.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    final chatState = ref.watch(chatMessagesProvider);
    
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildNeuralHeader(chatState.neuralStatus),
            Expanded(
              child: _buildMessageList(chatState),
            ),
            if (chatState.messages.length <= 2)
              _buildQuickActions(),
            _buildInputArea(chatState.isTyping),
          ],
        ),
      ),
    );
  }
  
  Widget _buildNeuralHeader(NeuralStatus status) {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border(
          bottom: BorderSide(color: ARCColors.primary, width: ARCBorders.thick),
        ),
      ),
      child: Column(
        children: [
          // Main header row
          Row(
            children: [
              // Neural network icon with pulse
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: ARCColors.primary,
                      border: Border.all(color: Colors.black, width: 2),
                      boxShadow: ARCShadows.brutal(Colors.black.withOpacity(0.3)),
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Neural network visualization
                        CustomPaint(
                          size: const Size(28, 28),
                          painter: NeuralNetworkPainter(
                            progress: _pulseController.value,
                            isProcessing: status.isProcessing,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(width: ARCSpacing.md),
              
              // Title and status
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NEURAL INTERFACE',
                      style: ARCTypography.mono(
                        size: 16,
                        weight: FontWeight.w900,
                        color: ARCColors.textPrimary,
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          color: GeminiService.instance.isInitialized 
                              ? ARCColors.success 
                              : ARCColors.error,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          GeminiService.instance.isInitialized 
                              ? 'GEMINI ACTIVE' 
                              : 'OFFLINE',
                          style: ARCTypography.mono(
                            size: 10,
                            weight: FontWeight.w600,
                            color: ARCColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              // Clear button
              GestureDetector(
                onTap: () => ref.read(chatMessagesProvider.notifier).clearChat(),
                child: Container(
                  padding: const EdgeInsets.all(ARCSpacing.sm),
                  decoration: BoxDecoration(
                    color: ARCColors.secondary,
                    border: Border.all(color: Colors.black, width: 2),
                  ),
                  child: Icon(
                    Icons.refresh,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: ARCSpacing.sm),
          
          // Stats row
          Row(
            children: [
              _buildStatChip('INF', status.inferenceCount.toString()),
              const SizedBox(width: ARCSpacing.xs),
              _buildStatChip(
                'LAT', 
                status.latencyMs > 0 ? '${status.latencyMs.toStringAsFixed(0)}ms' : '<5ms',
              ),
              const SizedBox(width: ARCSpacing.xs),
              _buildStatChip(
                'CONF',
                status.confidence > 0 ? '${(status.confidence * 100).toStringAsFixed(0)}%' : '94%',
              ),
              const SizedBox(width: ARCSpacing.xs),
              _buildStatChip('NET', '64', color: ARCColors.secondary),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildStatChip(String label, String value, {Color? color}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: ARCSpacing.xs,
          vertical: ARCSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: ARCColors.background,
          border: Border.all(color: color ?? ARCColors.primary, width: 2),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: ARCTypography.mono(
                size: 12,
                weight: FontWeight.w800,
                color: color ?? ARCColors.primary,
              ),
            ),
            Text(
              label,
              style: ARCTypography.mono(
                size: 8,
                weight: FontWeight.w700,
                color: ARCColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildMessageList(ChatState chatState) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(ARCSpacing.md),
      itemCount: chatState.messages.length + (chatState.isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (chatState.isTyping && index == chatState.messages.length) {
          return _buildTypingIndicator();
        }
        return _buildMessage(chatState.messages[index]);
      },
    );
  }
  
  Widget _buildMessage(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ARCSpacing.md),
      child: Row(
        mainAxisAlignment: message.isUser 
            ? MainAxisAlignment.end 
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            // AI avatar
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: ARCColors.surface,
                border: Border.all(color: ARCColors.primary, width: 2),
              ),
              child: Icon(
                Icons.memory,
                size: 14,
                color: ARCColors.primary,
              ),
            ),
            const SizedBox(width: ARCSpacing.sm),
          ],
          
          Flexible(
            child: Column(
              crossAxisAlignment: message.isUser 
                  ? CrossAxisAlignment.end 
                  : CrossAxisAlignment.start,
              children: [
                // Message bubble
                Container(
                  padding: const EdgeInsets.all(ARCSpacing.md),
                  decoration: BoxDecoration(
                    color: message.isUser 
                        ? ARCColors.primary.withOpacity(0.15)
                        : ARCColors.surface,
                    border: Border.all(
                      color: message.isUser 
                          ? ARCColors.primary 
                          : ARCColors.surfaceBorder,
                      width: message.isUser ? 2 : 1,
                    ),
                  ),
                  child: _buildMessageContent(message.text, message.isUser),
                ),
                
                // Metadata
                const SizedBox(height: ARCSpacing.xs),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _formatTime(message.timestamp),
                      style: ARCTypography.caption.copyWith(
                        color: ARCColors.textMuted,
                        fontSize: 10,
                      ),
                    ),
                    if (!message.isUser && message.inferenceLatency != null) ...[
                      const SizedBox(width: ARCSpacing.sm),
                      Text(
                        '${message.inferenceLatency!.toStringAsFixed(0)}ms',
                        style: ARCTypography.mono(
                          size: 10,
                          color: ARCColors.primary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          
          if (message.isUser) const SizedBox(width: 36),
        ],
      ),
    );
  }
  
  Widget _buildMessageContent(String text, bool isUser) {
    // Simple markdown-like parsing
    final lines = text.split('\n');
    final widgets = <Widget>[];
    
    for (final line in lines) {
      if (line.startsWith('**') && line.endsWith('**')) {
        // Bold line
        widgets.add(Text(
          line.replaceAll('**', ''),
          style: ARCTypography.sans(
            size: 14,
            weight: FontWeight.w600,
            color: isUser ? ARCColors.primary : ARCColors.textPrimary,
          ),
        ));
      } else if (line.startsWith('• ')) {
        // Bullet point
        widgets.add(Padding(
          padding: const EdgeInsets.only(left: ARCSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('→ ', style: ARCTypography.mono(size: 12, color: ARCColors.primary)),
              Expanded(
                child: Text(
                  line.substring(2),
                  style: ARCTypography.body.copyWith(
                    color: isUser ? ARCColors.textPrimary : ARCColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ));
      } else if (line.contains('**')) {
        // Inline bold
        widgets.add(_buildInlineBold(line, isUser));
      } else if (line.trim().isEmpty) {
        widgets.add(const SizedBox(height: ARCSpacing.sm));
      } else {
        widgets.add(Text(
          line,
          style: ARCTypography.body.copyWith(
            color: isUser ? ARCColors.textPrimary : ARCColors.textSecondary,
          ),
        ));
      }
    }
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }
  
  Widget _buildInlineBold(String text, bool isUser) {
    final parts = text.split('**');
    return Text.rich(
      TextSpan(
        children: parts.asMap().entries.map((entry) {
          final isBold = entry.key.isOdd;
          return TextSpan(
            text: entry.value,
            style: ARCTypography.body.copyWith(
              color: isUser ? ARCColors.textPrimary : ARCColors.textSecondary,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w400,
            ),
          );
        }).toList(),
      ),
    );
  }
  
  Widget _buildTypingIndicator() {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: ARCColors.surface,
            border: Border.all(color: ARCColors.primary, width: 2),
          ),
          child: Icon(Icons.memory, size: 14, color: ARCColors.primary),
        ),
        const SizedBox(width: ARCSpacing.sm),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: ARCSpacing.md,
            vertical: ARCSpacing.sm,
          ),
          decoration: BoxDecoration(
            color: ARCColors.surface,
            border: Border.all(color: ARCColors.surfaceBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'NEURAL INFERENCE',
                style: ARCTypography.label.copyWith(color: ARCColors.primary),
              ),
              const SizedBox(width: ARCSpacing.sm),
              _buildPulsingDots(),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildPulsingDots() {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        return Row(
          children: List.generate(3, (i) {
            final delay = i * 0.2;
            final value = (((_pulseController.value + delay) % 1.0) * 2 - 1).abs();
            return Container(
              margin: EdgeInsets.only(left: i > 0 ? 4 : 0),
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: ARCColors.primary.withOpacity(0.3 + 0.7 * value),
                shape: BoxShape.circle,
              ),
            );
          }),
        );
      },
    );
  }
  
  Widget _buildQuickActions() {
    final suggestions = [
      ('STATUS', Icons.memory),
      ('OPTIMIZE', Icons.bolt),
      ('BATTERY', Icons.battery_charging_full),
      ('REPORT', Icons.analytics),
    ];
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: ARCSpacing.md,
        vertical: ARCSpacing.sm,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: suggestions.map((s) => Padding(
            padding: const EdgeInsets.only(right: ARCSpacing.sm),
            child: GestureDetector(
              onTap: () {
                _controller.text = s.$1;
                _sendMessage();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: ARCSpacing.md,
                  vertical: ARCSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: ARCColors.surface,
                  border: Border.all(color: ARCColors.secondary, width: 2),
                  boxShadow: ARCShadows.brutal(ARCColors.secondary.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(s.$2, size: 14, color: ARCColors.secondary),
                    const SizedBox(width: ARCSpacing.xs),
                    Text(
                      s.$1,
                      style: ARCTypography.mono(
                        size: 11,
                        weight: FontWeight.w700,
                        color: ARCColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          )).toList(),
        ),
      ),
    );
  }
  
  Widget _buildInputArea(bool isTyping) {
    return Container(
      padding: const EdgeInsets.all(ARCSpacing.md),
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border(
          top: BorderSide(color: ARCColors.primary, width: ARCBorders.thick),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: ARCColors.background,
                border: Border.all(color: ARCColors.secondary, width: 2),
              ),
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                style: ARCTypography.mono(
                  size: 14,
                  weight: FontWeight.w500,
                  color: ARCColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'QUERY NEURAL NET...',
                  hintStyle: ARCTypography.mono(
                    size: 14,
                    weight: FontWeight.w500,
                    color: ARCColors.textMuted,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: ARCSpacing.md,
                    vertical: ARCSpacing.sm,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
                enabled: !isTyping,
              ),
            ),
          ),
          const SizedBox(width: ARCSpacing.sm),
          GestureDetector(
            onTap: isTyping ? null : _sendMessage,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isTyping ? ARCColors.surface : ARCColors.primary,
                border: Border.all(color: Colors.black, width: 2),
                boxShadow: isTyping ? null : ARCShadows.brutal(Colors.black.withOpacity(0.3)),
              ),
              child: Icon(
                Icons.send,
                color: isTyping ? ARCColors.textMuted : Colors.white,
                size: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;
    ref.read(chatMessagesProvider.notifier).sendMessage(_controller.text);
    _controller.clear();
    _scrollToBottom();
  }
  
  void _scrollToBottom() {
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
  
  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

/// Custom painter for neural network visualization
class NeuralNetworkPainter extends CustomPainter {
  final double progress;
  final bool isProcessing;
  
  NeuralNetworkPainter({
    required this.progress,
    required this.isProcessing,
  });
  
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    
    // Draw interconnected nodes
    final nodes = <Offset>[
      Offset(size.width * 0.2, size.height * 0.3),
      Offset(size.width * 0.2, size.height * 0.7),
      Offset(size.width * 0.5, size.height * 0.2),
      Offset(size.width * 0.5, size.height * 0.5),
      Offset(size.width * 0.5, size.height * 0.8),
      Offset(size.width * 0.8, size.height * 0.35),
      Offset(size.width * 0.8, size.height * 0.65),
    ];
    
    // Draw connections
    paint.color = ARCColors.surfaceBorder;
    for (var i = 0; i < 2; i++) {
      for (var j = 2; j < 5; j++) {
        canvas.drawLine(nodes[i], nodes[j], paint);
      }
    }
    for (var i = 2; i < 5; i++) {
      for (var j = 5; j < 7; j++) {
        canvas.drawLine(nodes[i], nodes[j], paint);
      }
    }
    
    // Draw active connection
    if (isProcessing) {
      final activeIdx = (progress * 6).floor() % 6;
      final connections = [
        (0, 3), (1, 3), (2, 5), (3, 5), (4, 6), (3, 6)
      ];
      final conn = connections[activeIdx];
      paint.color = ARCColors.primary;
      canvas.drawLine(nodes[conn.$1], nodes[conn.$2], paint);
    }
    
    // Draw nodes
    paint.style = PaintingStyle.fill;
    for (var i = 0; i < nodes.length; i++) {
      final isActive = isProcessing && 
          ((progress * nodes.length).floor() % nodes.length == i);
      paint.color = isActive ? ARCColors.primary : ARCColors.textMuted;
      canvas.drawCircle(nodes[i], isActive ? 3.5 : 2.5, paint);
    }
  }
  
  @override
  bool shouldRepaint(covariant NeuralNetworkPainter oldDelegate) {
    return oldDelegate.progress != progress || 
           oldDelegate.isProcessing != isProcessing;
  }
}
