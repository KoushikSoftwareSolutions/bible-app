import 'package:flutter/material.dart';
import 'dart:ui';

class PremiumCard extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool isSelected;
  final Gradient? gradient;
  final bool withGlass;

  const PremiumCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding,
    this.margin,
    this.isSelected = false,
    this.gradient,
    this.withGlass = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Widget cardContent = Ink(
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: (gradient == null && !withGlass)
            ? (isSelected
                ? theme.colorScheme.primaryContainer
                : theme.cardTheme.color)
            : (withGlass
                ? theme.cardTheme.color?.withOpacity(0.1) // Base for glass
                : null),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected
              ? theme.colorScheme.primary
              : (isDark ? Colors.white10 : Colors.black12),
          width: 1,
        ),
        gradient: isSelected ? null : gradient,
      ),
      child: child,
    );

    if (withGlass) {
      cardContent = ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: cardContent,
        ),
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: withGlass
            ? [] // No shadow for glass items usually, or very subtle
            : [
                BoxShadow(
                  color: isDark ? Colors.black45 : Colors.grey.withAlpha(50),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: cardContent,
        ),
      ),
    );
  }
}
