import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/auth_provider.dart';
import '../../../../core/constants/app_theme.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _contentController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _titleOpacity;
  late Animation<Offset> _titleSlide;
  late Animation<double> _taglineOpacity;
  late Animation<double> _loaderOpacity;

  @override
  void initState() {
    super.initState();

    // Logo entrance
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _logoScale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.elasticOut),
    );
    _logoOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0, 0.4, curve: Curves.easeOut),
      ),
    );

    // Content entrance
    _contentController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _titleOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0, 0.5, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<Offset>(begin: const Offset(0, 16), end: Offset.zero)
        .animate(
      CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0, 0.5, curve: Curves.easeOutCubic),
      ),
    );
    _taglineOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );
    _loaderOpacity = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _contentController,
        curve: const Interval(0.6, 1.0, curve: Curves.easeOut),
      ),
    );

    _logoController.forward();
    Future.delayed(const Duration(milliseconds: 400), () {
      if (mounted) _contentController.forward();
    });

    _navigate();
  }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(milliseconds: 2500));
    if (!mounted) return;

    // Wait until auth state is no longer loading
    while (ref.read(authStateProvider).isLoading) {
      await Future.delayed(const Duration(milliseconds: 100));
      if (!mounted) return;
    }

    final user = ref.read(authStateProvider).valueOrNull;
    if (user != null) {
      context.go('/home');
    } else {
      context.go('/auth/login');
    }
  }

  @override
  void dispose() {
    _logoController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-screen background image
          Image.asset(
            'assets/images/vecteezy_splash_v2.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0, 0),
            errorBuilder: (context, error, stackTrace) => Container(
              decoration: const BoxDecoration(gradient: AppTheme.heroGradient),
            ),
          ),
          
          // Dark gradient overlay for text readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.3),
                  Colors.black.withValues(alpha: 0.7),
                ],
              ),
            ),
          ),

          // Decorative solar rings
          Positioned(
            top: -120,
            right: -100,
            child: _SolarRing(size: 340, opacity: 0.08),
          ),
          Positioned(
            bottom: -80,
            left: -60,
            child: _SolarRing(size: 240, opacity: 0.06),
          ),

          // Main content
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated small sun icon
                AnimatedBuilder(
                  animation: _logoController,
                  builder: (_, child) => Opacity(
                    opacity: _logoOpacity.value,
                    child: Transform.scale(
                      scale: _logoScale.value,
                      child: child,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppTheme.energyOrange.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.energyOrange.withValues(alpha: 0.5),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.wb_sunny_rounded,
                      color: Colors.white,
                      size: 48,
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Title
                AnimatedBuilder(
                  animation: _contentController,
                  builder: (_, child) => Opacity(
                    opacity: _titleOpacity.value,
                    child: Transform.translate(
                      offset: _titleSlide.value,
                      child: child,
                    ),
                  ),
                  child: Text(
                    'Quick Solar',
                    style: GoogleFonts.pacifico(
                      fontSize: 42,
                      color: Colors.white,
                      letterSpacing: 1.2,
                      shadows: [
                        Shadow(
                          color: const Color(0xFF4A2574).withValues(alpha: 0.8),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                        Shadow(
                          color: const Color(0xFF1D144A).withValues(alpha: 0.8),
                          blurRadius: 24,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Tagline
                AnimatedBuilder(
                  animation: _contentController,
                  builder: (_, child) {
                    final fullText = 'Plan Your Solar System in 5 Minutes';
                    final charCount = (fullText.length * _taglineOpacity.value).round();
                    final currentText = fullText.substring(0, charCount);

                    return Opacity(
                      opacity: _taglineOpacity.value > 0 ? 1.0 : 0.0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.4),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Hidden text to maintain consistent width
                            Text(
                              fullText,
                              style: GoogleFonts.pacifico(
                                fontSize: 18,
                                color: Colors.transparent,
                                letterSpacing: 1.0,
                              ),
                            ),
                            // Typewriter text
                            Text(
                              currentText,
                              style: GoogleFonts.pacifico(
                                fontSize: 18,
                                color: Colors.white,
                                letterSpacing: 1.0,
                                shadows: [
                                  Shadow(
                                    color: const Color(0xFF4A2574).withValues(alpha: 0.8),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                  Shadow(
                                    color: const Color(0xFF1D144A).withValues(alpha: 0.8),
                                    blurRadius: 16,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 64),

                // Loader
                AnimatedBuilder(
                  animation: _contentController,
                  builder: (_, child) => Opacity(
                    opacity: _loaderOpacity.value,
                    child: child,
                  ),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        AppTheme.goldenYellow,
                      ),
                    ),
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

class _SolarRing extends StatelessWidget {
  final double size;
  final double opacity;
  const _SolarRing({required this.size, required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: opacity), width: 1.5),
      ),
    );
  }
}
