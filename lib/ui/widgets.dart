import 'dart:ui';

import 'package:flutter/material.dart';

const kCyan = Color(0xFF2EF2E0);
const kViolet = Color(0xFF8B5CF6);
const kBlue = Color(0xFF3B82F6);
const kBg = Color(0xFF070B1A);

class GlassPanel extends StatelessWidget {
  const GlassPanel({super.key, required this.child, this.padding = const EdgeInsets.all(10), this.radius = 14, this.glow = kCyan});
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color glow;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: const Color(0x66101830),
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: glow.withAlpha(140), width: 1.2),
            boxShadow: [BoxShadow(color: glow.withAlpha(50), blurRadius: 12)],
          ),
          child: child,
        ),
      ),
    );
  }
}

class NeonButton extends StatelessWidget {
  const NeonButton({super.key, required this.label, required this.onPressed, this.color = kCyan, this.icon});
  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return GestureDetector(
      onTap: onPressed,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Container(
          constraints: const BoxConstraints(minWidth: 150, minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: color.withAlpha(36),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: color, width: 1.5),
            boxShadow: [BoxShadow(color: color.withAlpha(90), blurRadius: 14)],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, color: color, size: 20), const SizedBox(width: 8)],
              Flexible(
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 16, letterSpacing: 0.5)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class NightBackground extends StatelessWidget {
  const NightBackground({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0B1030), Color(0xFF1B1A4A), Color(0xFF2A1F55)],
        ),
      ),
      child: child,
    );
  }
}

class StarRow extends StatelessWidget {
  const StarRow({super.key, required this.stars, this.size = 16});
  final int stars;
  final double size;
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size, color: i < stars ? const Color(0xFFFFC857) : const Color(0x66FFFFFF)),
      ],
    );
  }
}
