import 'package:flutter/material.dart';

/// Staggered fade+slide animation for list items and cards
class QuickFadeSlide extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration delay;
  final Duration duration;
  final Offset offset;

  const QuickFadeSlide({
    super.key,
    required this.child,
    this.index = 0,
    this.delay = const Duration(milliseconds: 60),
    this.duration = const Duration(milliseconds: 450),
    this.offset = const Offset(0, 24),
  });

  @override
  State<QuickFadeSlide> createState() => _QuickFadeSlideState();
}

class _QuickFadeSlideState extends State<QuickFadeSlide>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _opacity;
  late Animation<Offset> _position;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    _opacity = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _position = Tween<Offset>(begin: widget.offset, end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    Future.delayed(widget.delay * widget.index, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) => Opacity(
        opacity: _opacity.value,
        child: Transform.translate(offset: _position.value, child: child),
      ),
      child: widget.child,
    );
  }
}

/// Scale + fade entrance animation (e.g. for hero cards)
class QuickScaleFade extends StatefulWidget {
  final Widget child;
  final Duration duration;
  final Duration delay;
  final double startScale;

  const QuickScaleFade({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 500),
    this.delay = Duration.zero,
    this.startScale = 0.92,
  });

  @override
  State<QuickScaleFade> createState() => _QuickScaleFadeState();
}

class _QuickScaleFadeState extends State<QuickScaleFade>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: widget.duration);
    Future.delayed(widget.delay, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final t = CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic).value;
        return Opacity(
          opacity: t,
          child: Transform.scale(
            scale: widget.startScale + (1 - widget.startScale) * t,
            child: child,
          ),
        );
      },
      child: widget.child,
    );
  }
}

/// Animated counter for stats
class QuickAnimatedCounter extends StatelessWidget {
  final double value;
  final String suffix;
  final TextStyle? style;
  final int decimals;
  final Duration duration;

  const QuickAnimatedCounter({
    super.key,
    required this.value,
    this.suffix = '',
    this.style,
    this.decimals = 1,
    this.duration = const Duration(milliseconds: 800),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, val, __) => Text(
        '${val.toStringAsFixed(decimals)}$suffix',
        style: style,
      ),
    );
  }
}

/// Shimmer loading effect
class QuickShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;

  const QuickShimmer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 10,
  });

  @override
  State<QuickShimmer> createState() => _QuickShimmerState();
}

class _QuickShimmerState extends State<QuickShimmer>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          gradient: LinearGradient(
            begin: Alignment(-1 + 2 * _ctrl.value, 0),
            end: Alignment(1 + 2 * _ctrl.value, 0),
            colors: const [
              Color(0xFFE8ECF1),
              Color(0xFFF4F6F9),
              Color(0xFFE8ECF1),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton card loader
class QuickSkeletonCard extends StatelessWidget {
  const QuickSkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE8ECF1).withValues(alpha: 0.6)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              QuickShimmer(width: 44, height: 44, borderRadius: 12),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    QuickShimmer(width: double.infinity, height: 14),
                    SizedBox(height: 8),
                    QuickShimmer(width: 100, height: 10),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          QuickShimmer(width: double.infinity, height: 12),
          SizedBox(height: 8),
          QuickShimmer(width: 200, height: 12),
        ],
      ),
    );
  }
}

/// Pulse dot animation (e.g. for active status)
class QuickPulseDot extends StatefulWidget {
  final Color color;
  final double size;
  const QuickPulseDot({super.key, required this.color, this.size = 8});

  @override
  State<QuickPulseDot> createState() => _QuickPulseDotState();
}

class _QuickPulseDotState extends State<QuickPulseDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withValues(alpha: 0.6 + 0.4 * _ctrl.value),
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.3 * _ctrl.value),
              blurRadius: 6 * _ctrl.value,
            ),
          ],
        ),
      ),
    );
  }
}
