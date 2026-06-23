import 'dart:ui';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class GeminiBackground extends StatefulWidget {
  final Widget child;
  const GeminiBackground({super.key, required this.child});

  @override
  State<GeminiBackground> createState() => _GeminiBackgroundState();
}

class _GeminiBackgroundState extends State<GeminiBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Background base
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    
    // Blob colors (Gemini style: Deep Purple, Blue, Cyan, Pinkish)
    final blob1 = isDark ? const Color(0x559D4EDD) : const Color(0x339D4EDD); // Purple
    final blob2 = isDark ? const Color(0x550077B6) : const Color(0x330077B6); // Blue
    final blob3 = isDark ? const Color(0x4400F5D4) : const Color(0x2200F5D4); // Cyan
    final blob4 = isDark ? const Color(0x44F15BB5) : const Color(0x22F15BB5); // Pink

    return Stack(
      children: [
        Container(color: bgColor),
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Stack(
              children: [
                Positioned(
                  top: -100 + math.sin(_controller.value * 2 * math.pi) * 80,
                  left: -50 + math.cos(_controller.value * 2 * math.pi) * 50,
                  child: _Blob(color: blob1, size: 300),
                ),
                Positioned(
                  bottom: -100 + math.cos(_controller.value * 2 * math.pi) * 80,
                  right: -50 + math.sin(_controller.value * 2 * math.pi) * 60,
                  child: _Blob(color: blob2, size: 350),
                ),
                Positioned(
                  top: MediaQuery.of(context).size.height * 0.3 + math.sin(_controller.value * 2 * math.pi) * 100,
                  left: MediaQuery.of(context).size.width * 0.2 + math.cos(_controller.value * 2 * math.pi) * 100,
                  child: _Blob(color: blob3, size: 250),
                ),
                Positioned(
                  top: MediaQuery.of(context).size.height * 0.6 - math.cos(_controller.value * 2 * math.pi) * 90,
                  right: MediaQuery.of(context).size.width * 0.1 - math.sin(_controller.value * 2 * math.pi) * 90,
                  child: _Blob(color: blob4, size: 200),
                ),
              ],
            );
          },
        ),
        Positioned.fill(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 80.0, sigmaY: 80.0),
            child: Container(color: Colors.transparent),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _Blob extends StatelessWidget {
  final Color color;
  final double size;

  const _Blob({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}
