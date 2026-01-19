import 'package:flutter/material.dart';
import '../../../core/theme/arc_theme.dart';

class AIScreen extends StatefulWidget {
  const AIScreen({super.key});

  @override
  State<AIScreen> createState() => _AIScreenState();
}

class _AIScreenState extends State<AIScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<ChatMessage> _messages = [
    ChatMessage(
      text: "Hello! I'm A.R.C., your AI-powered energy assistant. I can help you:\n\n• Optimize your energy usage\n• Create automation rules\n• Analyze your consumption patterns\n• Answer questions about your system\n\nHow can I help you today?",
      isUser: false,
      timestamp: DateTime.now().subtract(const Duration(minutes: 1)),
    ),
  ];
  bool _isTyping = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(child: _buildMessageList(context)),
            _buildSuggestions(context),
            _buildInputArea(context),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.background,
        border: Border(bottom: BorderSide(color: ARCColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [ARCColors.primary, ARCColors.accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('A.R.C. Assistant', style: Theme.of(context).textTheme.titleMedium),
                Row(
                  children: [
                    Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(color: ARCColors.accent, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text('Online', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: ARCColors.accent)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _clearChat,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Clear chat',
          ),
        ],
      ),
    );
  }

  Widget _buildMessageList(BuildContext context) {
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length + (_isTyping ? 1 : 0),
      itemBuilder: (context, index) {
        if (_isTyping && index == _messages.length) {
          return _buildTypingIndicator(context);
        }
        return _buildMessageBubble(context, _messages[index]);
      },
    );
  }

  Widget _buildMessageBubble(BuildContext context, ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: message.isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!message.isUser) ...[
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [ARCColors.primary, ARCColors.accent],
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: message.isUser ? ARCColors.primary : ARCColors.surface,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(message.isUser ? 16 : 4),
                  bottomRight: Radius.circular(message.isUser ? 4 : 16),
                ),
                border: message.isUser ? null : Border.all(color: ARCColors.surfaceBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message.text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: message.isUser ? ARCColors.background : ARCColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatTime(message.timestamp),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: message.isUser ? ARCColors.background.withOpacity(0.7) : ARCColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (message.isUser) const SizedBox(width: 40),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [ARCColors.primary, ARCColors.accent]),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.psychology_rounded, color: Colors.white, size: 18),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: ARCColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ARCColors.surfaceBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) => _buildDot(i)),
          ),
        ),
      ],
    );
  }

  Widget _buildDot(int index) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.3, end: 1.0),
      duration: Duration(milliseconds: 400 + index * 150),
      builder: (context, value, _) {
        return Container(
          margin: EdgeInsets.only(left: index > 0 ? 4 : 0),
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: ARCColors.primary.withOpacity(value),
            shape: BoxShape.circle,
          ),
        );
      },
    );
  }

  Widget _buildSuggestions(BuildContext context) {
    if (_messages.length > 3) return const SizedBox.shrink();
    
    final suggestions = [
      'Optimize my energy usage',
      'Battery health status',
      'Create automation rule',
      'Weekly report',
    ];
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: suggestions.map((s) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ActionChip(
              label: Text(s),
              onPressed: () {
                _controller.text = s;
                _sendMessage();
              },
              backgroundColor: ARCColors.surface,
              side: BorderSide(color: ARCColors.surfaceBorder),
            ),
          )).toList(),
        ),
      ),
    );
  }

  Widget _buildInputArea(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ARCColors.background,
        border: Border(top: BorderSide(color: ARCColors.surfaceBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Ask A.R.C. anything...',
                filled: true,
                fillColor: ARCColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: ARCColors.surfaceBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: ARCColors.surfaceBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(color: ARCColors.primary),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              ),
              onSubmitted: (_) => _sendMessage(),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [ARCColors.primary, ARCColors.accent]),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              onPressed: _sendMessage,
              icon: const Icon(Icons.send_rounded, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _sendMessage() {
    if (_controller.text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(
        text: _controller.text,
        isUser: true,
        timestamp: DateTime.now(),
      ));
      _isTyping = true;
    });

    final userMessage = _controller.text;
    _controller.clear();
    _scrollToBottom();

    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          _isTyping = false;
          _messages.add(ChatMessage(
            text: _generateResponse(userMessage),
            isUser: false,
            timestamp: DateTime.now(),
          ));
        });
        _scrollToBottom();
      }
    });
  }

  String _generateResponse(String input) {
    final lower = input.toLowerCase();
    
    if (lower.contains('optimize') || lower.contains('usage')) {
      return "Based on your energy patterns, here are my recommendations:\n\n"
          "1. **Shift high-load appliances** to 10am-2pm when solar peaks\n"
          "2. **Enable peak shaving** to reduce grid costs by ~23%\n"
          "3. **Pre-cool your home** before 2pm to minimize HVAC during peak\n\n"
          "Would you like me to create an automation rule for any of these?";
    } else if (lower.contains('battery') || lower.contains('health')) {
      return "📊 **Battery Status Report**\n\n"
          "• Capacity: 13.5 kWh (98% of original)\n"
          "• Health Score: 96/100 ✓\n"
          "• Cycle Count: 847\n"
          "• Est. Lifespan: 12+ years\n"
          "• Current Charge: 78%\n\n"
          "Your battery is in excellent condition. No maintenance required.";
    } else if (lower.contains('automation') || lower.contains('rule')) {
      return "I can help create custom automation rules! Here are popular options:\n\n"
          "• **Peak Shaving** - Save money during peak hours\n"
          "• **Storm Prep** - Auto-charge before weather events\n"
          "• **EV Smart Charge** - Charge with excess solar\n"
          "• **TOU Optimizer** - Shift loads to cheaper periods\n\n"
          "Just describe what you want, like: \"Charge my EV when solar is above 4kW\"";
    } else if (lower.contains('report') || lower.contains('weekly')) {
      return "📈 **Weekly Energy Report**\n\n"
          "• Solar Generated: 142 kWh\n"
          "• Grid Imported: 28 kWh\n"
          "• Grid Exported: 67 kWh\n"
          "• Self-Consumption: 53%\n"
          "• Cost Savings: \$47.20\n"
          "• CO₂ Avoided: 89 kg\n\n"
          "Great news! Your self-sufficiency increased 8% from last week.";
    } else {
      return "I understand you're asking about '${input.length > 40 ? '${input.substring(0, 40)}...' : input}'.\n\n"
          "I can help with:\n"
          "• Energy optimization strategies\n"
          "• Device status & health monitoring\n"
          "• Creating automation rules\n"
          "• Usage reports & analytics\n"
          "• Troubleshooting issues\n\n"
          "What would you like to know more about?";
    }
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

  void _clearChat() {
    setState(() {
      _messages.clear();
      _messages.add(ChatMessage(
        text: "Chat cleared! How can I help you?",
        isUser: false,
        timestamp: DateTime.now(),
      ));
    });
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
  });
}
