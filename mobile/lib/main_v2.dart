import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/theme/arc_design_system.dart';
import 'core/services/gemini_service.dart';
import 'features/dashboard/presentation/dashboard_screen_v2.dart';
import 'features/devices/presentation/devices_screen.dart';
import 'features/analytics/presentation/analytics_screen.dart';
import 'features/automation/presentation/automation_screen.dart';
import 'features/ai/presentation/ai_screen_v2.dart';
import 'features/settings/presentation/settings_screen.dart';

// ═══════════════════════════════════════════════════════════════════════════════
// APP ENTRY POINT
// ═══════════════════════════════════════════════════════════════════════════════

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: ARCColors.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  
  // Initialize Gemini (replace with your API key)
  // await _initializeGemini();
  
  runApp(const ProviderScope(child: ARCApp()));
}

Future<void> _initializeGemini() async {
  try {
    // TODO: Replace with your Gemini API key
    const apiKey = String.fromEnvironment('GEMINI_API_KEY', defaultValue: '');
    if (apiKey.isNotEmpty) {
      await GeminiService.instance.initialize(apiKey);
    }
  } catch (e) {
    debugPrint('Gemini initialization failed: $e');
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// ROOT APP
// ═══════════════════════════════════════════════════════════════════════════════

class ARCApp extends StatelessWidget {
  const ARCApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'A.R.C. Neural Energy OS',
      debugShowCheckedModeBanner: false,
      theme: ARCTheme.darkTheme,
      home: const ARCHomeScreen(),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// HOME SCREEN WITH NAVIGATION
// ═══════════════════════════════════════════════════════════════════════════════

class ARCHomeScreen extends StatefulWidget {
  const ARCHomeScreen({super.key});

  @override
  State<ARCHomeScreen> createState() => _ARCHomeScreenState();
}

class _ARCHomeScreenState extends State<ARCHomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const DevicesScreen(),
    const AnalyticsScreen(),
    const AutomationScreen(),
    const AIScreen(),
    const SettingsScreen(),
  ];
  
  final List<NavItem> _navItems = [
    NavItem(icon: Icons.grid_view_rounded, label: 'COMMAND'),
    NavItem(icon: Icons.router_outlined, label: 'DEVICES'),
    NavItem(icon: Icons.show_chart, label: 'METRICS'),
    NavItem(icon: Icons.auto_fix_high, label: 'AUTO'),
    NavItem(icon: Icons.memory, label: 'NEURAL'),
    NavItem(icon: Icons.tune, label: 'SYSTEM'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ARCColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: _buildBrutalBottomNav(),
    );
  }

  /// Neobrutalist bottom navigation
  Widget _buildBrutalBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: Border(
          top: BorderSide(color: ARCColors.surfaceBorder, width: 1),
        ),
      ),
      child: SafeArea(
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.sm),
          child: Row(
            children: _navItems.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;
              final isSelected = _currentIndex == index;
              
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _currentIndex = index),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: ARCSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? ARCColors.primary.withOpacity(0.1) 
                          : Colors.transparent,
                      border: isSelected 
                          ? Border.all(color: ARCColors.primary, width: 2)
                          : Border.all(color: Colors.transparent, width: 2),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          item.icon,
                          size: 20,
                          color: isSelected 
                              ? ARCColors.primary 
                              : ARCColors.textMuted,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: ARCTypography.label.copyWith(
                            fontSize: 8,
                            letterSpacing: 0.5,
                            color: isSelected 
                                ? ARCColors.primary 
                                : ARCColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class NavItem {
  final IconData icon;
  final String label;
  
  const NavItem({required this.icon, required this.label});
}

// ═══════════════════════════════════════════════════════════════════════════════
// GEMINI API KEY DIALOG
// ═══════════════════════════════════════════════════════════════════════════════

class GeminiApiKeyDialog extends StatefulWidget {
  const GeminiApiKeyDialog({super.key});

  @override
  State<GeminiApiKeyDialog> createState() => _GeminiApiKeyDialogState();
}

class _GeminiApiKeyDialogState extends State<GeminiApiKeyDialog> {
  final _controller = TextEditingController();
  bool _isLoading = false;
  String? _error;
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  Future<void> _submitApiKey() async {
    if (_controller.text.trim().isEmpty) {
      setState(() => _error = 'Please enter an API key');
      return;
    }
    
    setState(() {
      _isLoading = true;
      _error = null;
    });
    
    try {
      await GeminiService.instance.initialize(_controller.text.trim());
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      setState(() {
        _error = 'Invalid API key or connection error';
        _isLoading = false;
      });
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: ARCColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: ARCColors.primary, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(ARCSpacing.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.key, color: ARCColors.primary, size: 20),
                const SizedBox(width: ARCSpacing.sm),
                Text(
                  'GEMINI API KEY',
                  style: ARCTypography.label.copyWith(
                    color: ARCColors.primary,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
            const SizedBox(height: ARCSpacing.md),
            Text(
              'Enter your Google Gemini API key to enable advanced AI features.',
              style: ARCTypography.body,
            ),
            const SizedBox(height: ARCSpacing.md),
            Container(
              decoration: BoxDecoration(
                color: ARCColors.background,
                border: Border.all(color: ARCColors.surfaceBorder),
              ),
              child: TextField(
                controller: _controller,
                style: ARCTypography.mono(size: 12),
                decoration: InputDecoration(
                  hintText: 'AIza...',
                  hintStyle: ARCTypography.mono(size: 12, color: ARCColors.textMuted),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.all(ARCSpacing.md),
                ),
                obscureText: true,
                enabled: !_isLoading,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: ARCSpacing.sm),
              Text(
                _error!,
                style: ARCTypography.caption.copyWith(color: ARCColors.error),
              ),
            ],
            const SizedBox(height: ARCSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(false),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ARCSpacing.md,
                      vertical: ARCSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(color: ARCColors.surfaceBorder),
                    ),
                    child: Text(
                      'SKIP',
                      style: ARCTypography.label.copyWith(
                        color: ARCColors.textMuted,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: ARCSpacing.sm),
                GestureDetector(
                  onTap: _isLoading ? null : _submitApiKey,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: ARCSpacing.md,
                      vertical: ARCSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: ARCColors.primary,
                      border: Border.all(color: ARCColors.primary, width: 2),
                    ),
                    child: _isLoading
                        ? SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(ARCColors.background),
                            ),
                          )
                        : Text(
                            'CONNECT',
                            style: ARCTypography.label.copyWith(
                              color: ARCColors.background,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
