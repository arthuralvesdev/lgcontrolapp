import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Touch-friendly ergonomic button built specifically for remote control surfaces.
/// Enforces minimum 48x48 touch targets, accessible contrast, and tactile feedback.
class RemoteButton extends StatefulWidget {
  const RemoteButton({
    super.key,
    required this.onPressed,
    this.icon,
    this.label,
    this.child,
    this.tooltip,
    this.size = 56.0,
    this.width,
    this.height,
    this.isCircle = true,
    this.borderRadius,
    this.backgroundColor,
    this.borderColor,
    this.iconColor,
    this.textColor,
    this.activeColor,
    this.isActive = false,
    this.hapticOnPress = true,
    this.elevation = 0,
    this.padding,
  }) : assert(icon != null || label != null || child != null);

  final VoidCallback? onPressed;
  final IconData? icon;
  final String? label;
  final Widget? child;
  final String? tooltip;
  final double size;
  final double? width;
  final double? height;
  final bool isCircle;
  final BorderRadius? borderRadius;
  final Color? backgroundColor;
  final Color? borderColor;
  final Color? iconColor;
  final Color? textColor;
  final Color? activeColor;
  final bool isActive;
  final bool hapticOnPress;
  final double elevation;
  final EdgeInsetsGeometry? padding;

  @override
  State<RemoteButton> createState() => _RemoteButtonState();
}

class _RemoteButtonState extends State<RemoteButton> {
  bool _isPressed = false;

  void _handleTap() {
    if (widget.onPressed == null) return;
    if (widget.hapticOnPress) {
      AppHaptics.lightImpact();
    }
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveWidth = widget.width ?? widget.size;
    final effectiveHeight = widget.height ?? widget.size;

    final effectiveRadius = widget.isCircle
        ? BorderRadius.circular(effectiveWidth / 2)
        : (widget.borderRadius ?? BorderRadius.circular(16));

    final effectiveBg = widget.isActive
        ? (widget.activeColor ?? AppColors.primary)
        : (widget.backgroundColor ?? AppColors.buttonSurface);

    final effectiveBorder = widget.borderColor ??
        (widget.isActive
            ? (widget.activeColor ?? AppColors.primary)
            : AppColors.buttonBorder);

    final effectiveIconColor = widget.isActive
        ? Colors.white
        : (widget.iconColor ?? AppColors.iconPrimary);

    final effectiveTextColor = widget.isActive
        ? Colors.white
        : (widget.textColor ?? AppColors.textPrimary);

    Widget content;
    if (widget.child != null) {
      content = widget.child!;
    } else if (widget.icon != null && widget.label != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(widget.icon, color: effectiveIconColor, size: 20),
          const SizedBox(height: 2),
          Text(
            widget.label!,
            style: TextStyle(
              color: effectiveTextColor,
              fontSize: 9.5,
              height: 1.1,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.3,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    } else if (widget.icon != null) {
      content = Icon(widget.icon, color: effectiveIconColor, size: 24);
    } else {
      content = Text(
        widget.label!,
        style: TextStyle(
          color: effectiveTextColor,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
        ),
      );
    }

    Widget button = AnimatedContainer(
      duration: const Duration(milliseconds: 100),
      width: effectiveWidth,
      height: effectiveHeight,
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      decoration: BoxDecoration(
        color: _isPressed
            ? (widget.backgroundColor ?? AppColors.buttonSurfaceHover)
            : effectiveBg,
        borderRadius: effectiveRadius,
        border: Border.all(
          color: _isPressed ? AppColors.accentCyan : effectiveBorder,
          width: 1.2,
        ),
        boxShadow: widget.isActive
            ? [
                BoxShadow(
                  color: (widget.activeColor ?? AppColors.primary)
                      .withValues(alpha: 0.35),
                  blurRadius: 10,
                  spreadRadius: 1,
                )
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: effectiveRadius,
          splashColor:
              (widget.activeColor ?? AppColors.accentCyan).withValues(alpha: 0.2),
          highlightColor: Colors.white.withValues(alpha: 0.05),
          onTapDown: (_) => setState(() => _isPressed = true),
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          onTap: widget.onPressed != null ? _handleTap : null,
          child: Padding(
            padding: widget.padding ??
                const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: content,
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.tooltip != null) {
      button = Tooltip(
        message: widget.tooltip!,
        waitDuration: const Duration(milliseconds: 500),
        child: button,
      );
    }

    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      label: widget.tooltip ?? widget.label,
      child: button,
    );
  }
}
