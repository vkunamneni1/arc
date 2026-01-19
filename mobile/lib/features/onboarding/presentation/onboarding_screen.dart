import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/arc_design_system.dart';

/// Onboarding Screen with Neo-Brutalist animations
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  bool _isLoading = false;

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      title: 'A.R.C.',
      subtitle: 'AUTONOMOUS RESILIENT CIRCUIT',
      description: 'A self-coding energy operating system that learns your home\'s unique energy signature.',
      icon: Icons.power,
      color: ARCColors.voltGreen,
      codeSnippet: '''
class LiquidNeuralNetwork:
    def forward(self, x, t):
        # Continuous-time dynamics
        dx_dt = self.ode_func(x, t)
        return odeint(dx_dt, x, t)
''',
    ),
    OnboardingPage(
      title: 'GENERATIVE UI',
      subtitle: 'SELF-SYNTHESIZING INTERFACES',
      description: 'Every device gets a custom interface, generated in real-time by neural networks.',
      icon: Icons.auto_awesome,
      color: ARCColors.cyberMagenta,
      codeSnippet: '''
Widget buildWidget(Device device) {
  return GenerativeUIEngine()
    .analyzeCapabilities(device)
    .synthesizeInterface()
    .render();
}
''',
    ),
    OnboardingPage(
      title: 'V2G PROTOCOL',
      subtitle: 'ISO 15118-20 BIDIRECTIONAL',
      description: 'Your EV becomes a powerhouse. Charge when cheap, sell when profitable.',
      icon: Icons.ev_station,
      color: ARCColors.gridBlue,
      codeSnippet: '''
impl V2GController {
    async fn start_session(&self) -> Session {
        self.tls_handshake().await?;
        self.plug_and_charge().await?;
        self.begin_power_delivery().await
    }
}
''',
    ),
    OnboardingPage(
      title: 'ZK-PRIVACY',
      subtitle: 'ZERO-KNOWLEDGE ATTESTATIONS',
      description: 'Prove your energy contributions without revealing your usage patterns.',
      icon: Icons.security,
      color: ARCColors.voltGreen,
      codeSnippet: '''
fn create_attestation(energy: u64) -> Proof {
    let commitment = pedersen_hash(energy);
    let proof = stark_prove(commitment);
    Attestation { commitment, proof }
}
''',
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  Future<void> _completeOnboarding() async {
    setState(() => _isLoading = true);
    
    // Simulate initialization
    await Future.delayed(const Duration(seconds: 2));
    
    if (mounted) {
      context.go('/dashboard');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ARCColors.pureBlack,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: () => context.go('/dashboard'),
                child: Text(
                  'SKIP',
                  style: TextStyle(
                    fontFamily: 'BerkeleyMono',
                    fontSize: 12,
                    color: ARCColors.textGray,
                    letterSpacing: 2,
                  ),
                ),
              ),
            ),
            
            // Page content
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemCount: _pages.length,
                itemBuilder: (context, index) {
                  return _buildPage(_pages[index], index == _currentPage);
                },
              ),
            ),
            
            // Progress indicators
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_pages.length, (index) {
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: _currentPage == index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: _currentPage == index
                              ? _pages[index].color
                              : ARCColors.lightGray,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ).animate(target: _currentPage == index ? 1 : 0)
                          .scale(duration: 200.ms);
                    }),
                  ),
                  const SizedBox(height: 32),
                  
                  // Continue button
                  _buildContinueButton(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(OnboardingPage page, bool isActive) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Icon
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: page.color.withOpacity(0.1),
              border: Border.all(color: page.color, width: 2),
            ),
            child: Icon(page.icon, color: page.color, size: 48),
          ).animate(target: isActive ? 1 : 0)
              .scale(duration: 400.ms, curve: Curves.easeOut)
              .fadeIn(),
          
          const SizedBox(height: 32),
          
          // Title
          Text(
            page.title,
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: page.color,
              letterSpacing: 4,
            ),
          ).animate(target: isActive ? 1 : 0)
              .fadeIn(delay: 100.ms, duration: 300.ms)
              .slideY(begin: 0.2, end: 0),
          
          const SizedBox(height: 8),
          
          // Subtitle
          Text(
            page.subtitle,
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 10,
              color: ARCColors.textGray,
              letterSpacing: 2,
            ),
          ).animate(target: isActive ? 1 : 0)
              .fadeIn(delay: 200.ms, duration: 300.ms),
          
          const SizedBox(height: 24),
          
          // Description
          Text(
            page.description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'BerkeleyMono',
              fontSize: 14,
              color: Colors.white70,
              height: 1.6,
            ),
          ).animate(target: isActive ? 1 : 0)
              .fadeIn(delay: 300.ms, duration: 300.ms),
          
          const SizedBox(height: 32),
          
          // Code snippet
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF0D0D0D),
              border: Border.all(color: page.color.withOpacity(0.3)),
            ),
            child: _buildCodeSnippet(page.codeSnippet, page.color, isActive),
          ).animate(target: isActive ? 1 : 0)
              .fadeIn(delay: 400.ms, duration: 400.ms)
              .slideY(begin: 0.1, end: 0),
        ],
      ),
    );
  }

  Widget _buildCodeSnippet(String code, Color color, bool isActive) {
    if (!isActive) {
      return Text(
        code,
        style: TextStyle(
          fontFamily: 'BerkeleyMono',
          fontSize: 10,
          color: color.withOpacity(0.5),
          height: 1.5,
        ),
      );
    }
    
    return _AnimatedCode(code: code, color: color);
  }

  Widget _buildContinueButton() {
    final isLastPage = _currentPage == _pages.length - 1;
    final color = _pages[_currentPage].color;
    
    if (_isLoading) {
      return Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation(color),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'INITIALIZING NEURAL NETWORKS...',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 11,
                  color: color,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ).animate(onPlay: (c) => c.repeat()).shimmer(
        duration: 1500.ms,
        color: color.withOpacity(0.3),
      );
    }
    
    return GestureDetector(
      onTap: _nextPage,
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          border: Border.all(color: color, width: 2),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                isLastPage ? 'INITIALIZE A.R.C.' : 'CONTINUE',
                style: TextStyle(
                  fontFamily: 'BerkeleyMono',
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(width: 12),
              Icon(
                isLastPage ? Icons.rocket_launch : Icons.arrow_forward,
                color: color,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class OnboardingPage {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final Color color;
  final String codeSnippet;

  OnboardingPage({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.color,
    required this.codeSnippet,
  });
}

/// Animated code typing effect
class _AnimatedCode extends StatefulWidget {
  final String code;
  final Color color;

  const _AnimatedCode({required this.code, required this.color});

  @override
  State<_AnimatedCode> createState() => _AnimatedCodeState();
}

class _AnimatedCodeState extends State<_AnimatedCode> {
  String _displayedCode = '';
  int _currentIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTyping();
  }

  @override
  void didUpdateWidget(covariant _AnimatedCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.code != oldWidget.code) {
      _timer?.cancel();
      _displayedCode = '';
      _currentIndex = 0;
      _startTyping();
    }
  }

  void _startTyping() {
    _timer = Timer.periodic(const Duration(milliseconds: 20), (timer) {
      if (_currentIndex < widget.code.length) {
        setState(() {
          _displayedCode = widget.code.substring(0, _currentIndex + 1);
          _currentIndex++;
        });
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontFamily: 'BerkeleyMono',
          fontSize: 10,
          height: 1.5,
        ),
        children: [
          TextSpan(text: _displayedCode, style: TextStyle(color: widget.color)),
          if (_currentIndex < widget.code.length)
            TextSpan(
              text: '▌',
              style: TextStyle(color: widget.color),
            ),
        ],
      ),
    );
  }
}
