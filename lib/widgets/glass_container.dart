import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../constants/app_constants.dart';

class GlassContainer extends StatefulWidget {
  final Widget child;
  final double? width;
  final double? height;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool isStrong;
  final bool hasShadow;
  final BorderRadius? borderRadius;
  final AlignmentGeometry? alignment;
  final VoidCallback? onTap;
  final bool isAnimated;
  final Duration animationDuration;

  const GlassContainer({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.isStrong = false,
    this.hasShadow = true,
    this.borderRadius,
    this.alignment,
    this.onTap,
    this.isAnimated = false,
    this.animationDuration = const Duration(milliseconds: 200),
  });

  @override
  State<GlassContainer> createState() => _GlassContainerState();
}

class _GlassContainerState extends State<GlassContainer>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    if (widget.isAnimated) {
      _controller = AnimationController(
        duration: widget.animationDuration,
        vsync: this,
      );
      _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
        CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
      );
    }
  }

  @override
  void dispose() {
    if (widget.isAnimated) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onTapDown() {
    if (widget.isAnimated) {
      _controller.forward();
    }
  }

  void _onTapUp() {
    if (widget.isAnimated) {
      _controller.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Use theme-appropriate colors instead of glass effect
    final backgroundColor = isDark 
        ? (widget.isStrong ? AppTheme.cardColor : AppTheme.surfaceColor)
        : (widget.isStrong ? AppTheme.lightCardColor : AppTheme.lightSurfaceColor);
    
    final borderColor = isDark 
        ? AppTheme.borderColor 
        : AppTheme.lightBorderColor;
    
    final container = Container(
      width: widget.width,
      height: widget.height,
      margin: widget.margin,
      padding: widget.padding ?? const EdgeInsets.all(AppConstants.paddingL),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: widget.borderRadius ?? BorderRadius.circular(16),
        border: Border.all(
          color: borderColor.withOpacity(0.5),
          width: 1.0,
        ),
        boxShadow: widget.hasShadow
            ? [
                BoxShadow(
                  color: isDark 
                      ? Colors.black.withOpacity(0.1)
                      : Colors.grey.withOpacity(0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ]
            : [],
      ),
      alignment: widget.alignment,
      child: widget.child,
    );

    if (widget.onTap != null) {
      if (widget.isAnimated) {
        return GestureDetector(
          onTap: widget.onTap,
          onTapDown: (_) => _onTapDown(),
          onTapUp: (_) => _onTapUp(),
          onTapCancel: () => _onTapUp(),
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: container,
          ),
        );
      } else {
        return GestureDetector(
          onTap: widget.onTap,
          child: container,
        );
      }
    }

    return container;
  }
}