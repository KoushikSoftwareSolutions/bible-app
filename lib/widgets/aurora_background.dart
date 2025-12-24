import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class AuroraBackground extends StatelessWidget {
  final Widget? child;
  final bool isDark;

  const AuroraBackground({super.key, this.child, this.isDark = false});

  @override
  Widget build(BuildContext context) {
    // Colors for the aurora effect
    final c1 = isDark ? const Color(0xFF1A1A2E) : const Color(0xFFF0F4F8); // Deep Space / Cloud White
    final c2 = isDark ? const Color(0xFF16213E) : const Color(0xFFE2E8F0); // Midnight / Mist
    final c3 = isDark ? const Color(0xFF4A148C) : const Color(0xFFECE9F7); // Purple haze
    final c4 = isDark ? const Color(0xFF311B92) : const Color(0xFFD1C4E9); // Deep Indigo / Lavender

    return Stack(
      children: [
        // Base background
        AnimatedContainer(
          duration: 700.ms, 
          curve: Curves.easeInOut,
          decoration: BoxDecoration(color: c1),
        ),
        
        // Blobs
        Positioned(
          top: -100,
          right: -100,
          child: _buildBlob(c2, 300),
        ).animate(onPlay: (c) => c.repeat(reverse: true))
         .scale(begin: const Offset(1, 1), end: const Offset(1.2, 1.2), duration: 4.seconds)
         .moveY(begin: 0, end: 50, duration: 5.seconds),

        Positioned(
          bottom: -50,
          left: -100,
          child: _buildBlob(c3.withOpacity(0.4), 400),
        ).animate(onPlay: (c) => c.repeat(reverse: true))
         .scale(begin: const Offset(1.2, 1.2), end: const Offset(1, 1), duration: 6.seconds)
         .rotate(begin: 0, end: 0.1, duration: 7.seconds),

        Positioned(
          top: 200,
          left: -50,
          child: _buildBlob(c4.withOpacity(0.3), 200),
        ).animate(onPlay: (c) => c.repeat(reverse: true))
         .moveX(begin: 0, end: 60, duration: 8.seconds)
         .scale(begin: const Offset(0.8, 0.8), end: const Offset(1.1, 1.1), duration: 5.seconds),
         
        // Rising Bubbles (Silky Smooth)
        Positioned(
          bottom: -100,
          left: 50,
          child: _buildRisingBubble(context, c3, 100),
        ).animate(onPlay: (c) => c.repeat())
         .moveY(begin: 0, end: -MediaQuery.of(context).size.height - 100, duration: 4.seconds, curve: Curves.linear)
         .fadeIn(duration: 1.seconds)
         .fadeOut(delay: 3.seconds, duration: 1.seconds),

        Positioned(
          bottom: -150,
          right: 80,
          child: _buildRisingBubble(context, c4, 180),
        ).animate(onPlay: (c) => c.repeat(), delay: 2.seconds)
         .moveY(begin: 0, end: -MediaQuery.of(context).size.height - 150, duration: 5.seconds, curve: Curves.linear)
         .fadeIn(duration: 1.seconds)
         .fadeOut(delay: 4.seconds, duration: 1.seconds),
         
        Positioned(
          bottom: -80,
          left: MediaQuery.of(context).size.width * 0.4,
          child: _buildRisingBubble(context, c2, 120),
        ).animate(onPlay: (c) => c.repeat(), delay: 1.seconds)
         .moveY(begin: 0, end: -MediaQuery.of(context).size.height - 100, duration: 3.seconds, curve: Curves.linear)
         .fadeIn(duration: 500.ms)
         .fadeOut(delay: 2.5.seconds, duration: 500.ms),

        // Content
        if (child != null) SafeArea(child: child!),
      ],
    );
  }

  Widget _buildBlob(Color color, double size) {
    return AnimatedContainer(
      duration: 700.ms,
      curve: Curves.easeInOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withOpacity(0)],
          radius: 0.7,
        ),
      ),
    );
  }

  Widget _buildRisingBubble(BuildContext context, Color color, double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withOpacity(0.2), color.withOpacity(0)],
          stops: const [0.2, 1.0],
        ),
      ),
    );
  }
}
