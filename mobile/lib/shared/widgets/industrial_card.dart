import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class IndustrialCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool crimsonAccentBar;
  final Color? accentBarColor;
  final Gradient? backgroundGradient;
  final Color? borderColor;
  final VoidCallback? onTap;

  const IndustrialCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.crimsonAccentBar = false,
    this.accentBarColor,
    this.backgroundGradient,
    this.borderColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBorder = borderColor ?? AppColors.border;
    final barColor = accentBarColor ?? AppColors.red;

    Widget content = Container(
      decoration: BoxDecoration(
        color: backgroundGradient == null ? AppColors.surface : null,
        gradient: backgroundGradient,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: effectiveBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (crimsonAccentBar)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              width: 3.5,
              child: Container(
                decoration: BoxDecoration(
                  color: barColor,
                  boxShadow: [
                    BoxShadow(
                      color: barColor.withValues(alpha: 0.6),
                      blurRadius: 10,
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: padding,
            child: child,
          ),
        ],
      ),
    );

    if (onTap != null) {
      return Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(6),
          splashColor: AppColors.red.withValues(alpha: 0.1),
          highlightColor: AppColors.elevated.withValues(alpha: 0.5),
          child: content,
        ),
      );
    }

    return content;
  }
}

class StatusBadge extends StatelessWidget {
  final String text;
  final Color color;
  final Color? backgroundColor;
  final Color? borderColor;

  const StatusBadge({
    super.key,
    required this.text,
    this.color = AppColors.success,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: backgroundColor ?? color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(2),
        border: Border.all(
          color: borderColor ?? color.withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        text.toUpperCase(),
        style: AppText.body(
          size: 10,
          weight: FontWeight.w700,
          color: color,
          letterSpacing: 1.0,
        ),
      ),
    );
  }
}

class ErrorBanner extends StatelessWidget {
  final String message;

  const ErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.redBg,
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.borderRed),
      ),
      child: Text(
        message,
        style: AppText.body(size: 13, color: AppColors.red),
      ),
    );
  }
}
