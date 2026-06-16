import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class GlassContainer extends StatelessWidget {
  final Widget child;
  final double blur; 
  final double opacity;
  final Color color;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BoxBorder? border;
  final VoidCallback? onTap;

  const GlassContainer({
    super.key,
    required this.child,
    this.blur = 10.0,
    this.opacity = 0.12,
    this.color = Colors.white,
    this.borderRadius,
    this.padding,
    this.margin,
    this.border,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final extension = theme.extension<AppThemeExtension>();
    final isGlassEnabled = extension?.isGlassEnabled ?? true; // Default to glass if no extension (legacy)
    final isLight = theme.brightness == Brightness.light;
    
    // Fallbacks if no color is provided
    final effectiveColor = color != Colors.white 
        ? color 
        : (isLight ? Colors.black : Colors.white);
        
    final effectiveBorderColor = isLight 
        ? Colors.black.withValues(alpha: 0.1) 
        : Colors.white.withValues(alpha: 0.2);

    // PLAIN THEME: No Blur, Solid/Opaque, Shadow
    if (!isGlassEnabled) {
      return Container(
        margin: margin,
        decoration: BoxDecoration(
          color: theme.cardColor, // Use theme card color (solid white)
          borderRadius: borderRadius ?? BorderRadius.circular(16.0),
          border: border ?? Border.all(color: const Color(0xFFE5E5EA), width: 1), // Subtle border
          boxShadow: extension?.containerShadow,
        ),
         child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: borderRadius ?? BorderRadius.circular(16.0),
            child: Padding(
              padding: padding ?? EdgeInsets.zero,
              child: child,
            ),
          ),
        ),
      );
    }

    // GLASS THEME (Default): Blur + Transparent
    // Use blur from extension if available (e.g., higher blur for iOS style), otherwise fallback to widget param
    // GLASS THEME (Default): Blur + Transparent
    // Use blur from extension if available (e.g., higher blur for iOS style), otherwise fallback to widget param
    final effectiveBlur = extension?.blurAmount ?? blur;
    final glassGradient = extension?.glassGradient;
    final borderGradient = extension?.borderGradient;

    final containerBorderRadius = borderRadius ?? BorderRadius.circular(16.0);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        boxShadow: extension?.containerShadow, // Apply shadow to outer container
        borderRadius: containerBorderRadius,
      ),
      child: ClipRRect(
        borderRadius: containerBorderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: effectiveBlur, sigmaY: effectiveBlur),
          child: Builder(
            builder: (context) {
              final innerContent = Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: containerBorderRadius,
                  child: Padding(
                    padding: padding ?? EdgeInsets.zero,
                    child: child,
                  ),
                ),
              );

              // 1. If we have a Border Gradient, we wrap the inner content
              if (borderGradient != null) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: borderGradient,
                    borderRadius: containerBorderRadius,
                  ),
                  padding: const EdgeInsets.all(1.5), // The Border Width
                  child: Container(
                    decoration: BoxDecoration(
                      color: glassGradient == null ? effectiveColor.withValues(alpha: opacity) : null,
                      gradient: glassGradient,
                      borderRadius: containerBorderRadius, // Slightly less radius logic implicitly handled by paint, but keeping same is fine for thin borders
                    ),
                    child: innerContent,
                  ),
                );
              }

              // 2. Standard Glass (Color or Gradient Fill, Solid Border)
              return Container(
                decoration: BoxDecoration(
                  color: glassGradient == null ? effectiveColor.withValues(alpha: opacity) : null,
                  gradient: glassGradient,
                  borderRadius: containerBorderRadius,
                  border: border ??
                      Border.all(
                        color: effectiveBorderColor,
                        width: 1.5,
                      ),
                ),
                child: innerContent,
              );
            },
          ),
        ),
      ),
    );
  }
}
