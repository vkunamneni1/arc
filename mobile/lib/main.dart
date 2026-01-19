import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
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
  
  // Load environment variables
  try {
    await dotenv.load(fileName: ".env");
  } catch (_) {}
  
  // Initialize Gemini with API key from .env or saved preferences
  try {
    String? apiKey = dotenv.env['GEMINI_API_KEY'];
    
    // If .env key is placeholder, try saved preferences
    if (apiKey == null || apiKey.isEmpty || apiKey == 'your_api_key_here') {
      final prefs = await SharedPreferences.getInstance();
      apiKey = prefs.getString('gemini_api_key');
    }
    
    if (apiKey != null && apiKey.isNotEmpty && apiKey != 'your_api_key_here') {
      await GeminiService.instance.initialize(apiKey);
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
    _NavItem(icon: Icons.dashboard, activeIcon: Icons.dashboard, label: 'DASH'),
    _NavItem(icon: Icons.devices, activeIcon: Icons.devices, label: 'DEV'),
    _NavItem(icon: Icons.analytics, activeIcon: Icons.analytics, label: 'STATS'),
    _NavItem(icon: Icons.auto_awesome, activeIcon: Icons.auto_awesome, label: 'AUTO'),
    _NavItem(icon: Icons.psychology, activeIcon: Icons.psychology, label: 'AI'),
    _NavItem(icon: Icons.settings, activeIcon: Icons.settings, label: 'SYS'),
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
        border: Border(
          top: BorderSide(
            color: ARCColors.primary,
            width: ARCBorders.thick,
          ),
        ),
      ),
      child: SafeArea(
        child: Container(
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: ARCSpacing.xs),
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
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected 
                          ? ARCColors.primary 
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected ? ARCColors.primary : ARCColors.surfaceBorder,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isSelected ? item.activeIcon : item.icon,
                          size: 18,
                          color: isSelected 
                              ? Colors.white 
                              : ARCColors.textMuted,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          item.label,
                          style: ARCTypography.mono(
                            size: 8,
                            weight: FontWeight.w800,
                            color: isSelected 
                                ? Colors.white 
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
  final IconData activeIcon;
  final String label;
  _NavItem({required this.icon, required this.activeIcon, required this.label});
}
