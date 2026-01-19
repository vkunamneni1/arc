import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/theme/arc_design_system.dart';
import 'core/services/gemini_service.dart';
import 'features/dashboard/presentation/dashboard_screen_v2.dart';
import 'features/devices/presentation/devices_screen.dart';
import 'features/analytics/presentation/analytics_screen.dart';
import 'features/automation/presentation/automation_screen.dart';
import 'features/ai/presentation/ai_screen_v2.dart';
import 'features/settings/presentation/settings_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Hive for local storage
  await Hive.initFlutter();
  
  // Load saved Gemini API key if exists
  try {
    final prefs = await SharedPreferences.getInstance();
    final savedKey = prefs.getString('gemini_api_key');
    if (savedKey != null && savedKey.isNotEmpty) {
      await GeminiService.instance.initialize(savedKey);
    }
  } catch (_) {}
  
  // Set system UI style for immersive dark theme
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: ARCColors.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  
  runApp(const ProviderScope(child: ARCApp()));
}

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
  
  final List<_NavItem> _navItems = [
    _NavItem(icon: Icons.grid_view_rounded, label: 'COMMAND'),
    _NavItem(icon: Icons.router_outlined, label: 'DEVICES'),
    _NavItem(icon: Icons.show_chart, label: 'METRICS'),
    _NavItem(icon: Icons.auto_fix_high, label: 'AUTO'),
    _NavItem(icon: Icons.psychology, label: 'NEURAL'),
    _NavItem(icon: Icons.tune, label: 'SYSTEM'),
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

  Widget _buildBrutalBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: ARCColors.surface,
        border: const Border(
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
                          style: TextStyle(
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

class _NavItem {
  final IconData icon;
  final String label;
  _NavItem({required this.icon, required this.label});
}
