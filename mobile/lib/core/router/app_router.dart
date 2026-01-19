import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/dashboard/presentation/dashboard_screen.dart';
import '../../features/devices/presentation/devices_screen.dart';
import '../../features/arbitrage/presentation/arbitrage_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/onboarding/presentation/onboarding_screen.dart';
import '../services/device_discovery_service.dart';

/// App Router Provider
final appRouterProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: true,
    routes: [
      // Onboarding
      GoRoute(
        path: '/onboarding',
        name: 'onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      
      // Main Shell with bottom navigation
      ShellRoute(
        builder: (context, state, child) => MainShell(child: child),
        routes: [
          // Dashboard
          GoRoute(
            path: '/',
            name: 'dashboard',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const DashboardScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            ),
          ),
          
          // Devices (Generative UI)
          GoRoute(
            path: '/devices',
            name: 'devices',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const DevicesScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            ),
            routes: [
              GoRoute(
                path: ':deviceId',
                name: 'device_detail',
                builder: (context, state) {
                  final deviceId = state.pathParameters['deviceId']!;
                  return DeviceDetailScreen(deviceId: deviceId);
                },
              ),
            ],
          ),
          
          // Grid Arbitrage
          GoRoute(
            path: '/arbitrage',
            name: 'arbitrage',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const ArbitrageScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            ),
          ),
          
          // Settings
          GoRoute(
            path: '/settings',
            name: 'settings',
            pageBuilder: (context, state) => CustomTransitionPage(
              key: state.pageKey,
              child: const SettingsScreen(),
              transitionsBuilder: (context, animation, secondaryAnimation, child) {
                return FadeTransition(opacity: animation, child: child);
              },
            ),
          ),
        ],
      ),
    ],
    
    // Redirect logic
    redirect: (context, state) async {
      // Check if first launch
      // final prefs = await SharedPreferences.getInstance();
      // final isFirstLaunch = prefs.getBool('first_launch') ?? true;
      // if (isFirstLaunch && state.matchedLocation != '/onboarding') {
      //   return '/onboarding';
      // }
      return null;
    },
    
    // Error page
    errorBuilder: (context, state) => ErrorScreen(error: state.error),
  );
});

/// Main Shell with Bottom Navigation
class MainShell extends ConsumerStatefulWidget {
  final Widget child;
  
  const MainShell({super.key, required this.child});
  
  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _currentIndex = 0;
  
  @override
  Widget build(BuildContext context) {
    // Watch for device discovery notifications
    final deviceDiscovery = ref.watch(deviceDiscoveryProvider);
    
    return Scaffold(
      body: Stack(
        children: [
          widget.child,
          
          // Device discovery notification banner
          if (deviceDiscovery.isScanning)
            Positioned(
              top: MediaQuery.of(context).padding.top,
              left: 0,
              right: 0,
              child: _DeviceDiscoveryBanner(
                deviceName: deviceDiscovery.devices.isNotEmpty ? deviceDiscovery.devices.last.name : 'Scanning...',
                progress: deviceDiscovery.scanProgress,
              ),
            ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(context),
    );
  }
  
  Widget _buildBottomNav(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: Theme.of(context).colorScheme.primary.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
          switch (index) {
            case 0:
              context.go('/');
              break;
            case 1:
              context.go('/devices');
              break;
            case 2:
              context.go('/arbitrage');
              break;
            case 3:
              context.go('/settings');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'GRID',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.devices_other_outlined),
            activeIcon: Icon(Icons.devices_other),
            label: 'DEVICES',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.trending_up_outlined),
            activeIcon: Icon(Icons.trending_up),
            label: 'ARBITRAGE',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_outlined),
            activeIcon: Icon(Icons.settings),
            label: 'CONFIG',
          ),
        ],
      ),
    );
  }
}

/// Device Discovery Banner
class _DeviceDiscoveryBanner extends StatelessWidget {
  final String? deviceName;
  final double progress;
  
  const _DeviceDiscoveryBanner({
    this.deviceName,
    required this.progress,
  });
  
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border.all(
          color: Theme.of(context).colorScheme.secondary,
          width: 2,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(
                    Theme.of(context).colorScheme.secondary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                deviceName != null
                    ? 'GENERATING: $deviceName'
                    : 'SCANNING FOR DEVICES...',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.secondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: progress,
            backgroundColor: Theme.of(context).colorScheme.surface,
            valueColor: AlwaysStoppedAnimation(
              Theme.of(context).colorScheme.secondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Error Screen
class ErrorScreen extends StatelessWidget {
  final Exception? error;
  
  const ErrorScreen({super.key, this.error});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Theme.of(context).colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'NAVIGATION ERROR',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              error?.toString() ?? 'Unknown error',
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => context.go('/'),
              child: const Text('RETURN TO GRID'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Placeholder for device detail screen
class DeviceDetailScreen extends StatelessWidget {
  final String deviceId;
  
  const DeviceDetailScreen({super.key, required this.deviceId});
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('DEVICE: $deviceId'),
      ),
      body: const Center(
        child: Text('Device details - Generated UI will appear here'),
      ),
    );
  }
}
