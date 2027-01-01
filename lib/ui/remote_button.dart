import 'package:flutter/material.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Touch-friendly ergonomic button built for iOS Craft remote control surfaces.
/// Enforces Apple HIG >= 44x44 touch targets, theme-reactive tonal contrast,
/// tactile press scale (respecting reduced motion), and semantic haptics.
class RemoteButton extends StatefulWidget {
  const RemoteButton({
    super.key,
    required this.onPressed,
    this.icon,
    this.label,
    this.child,
    this.tooltip,
    this.size = 54.0,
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
    final c = context.craftColors;
    final effectiveWidth =
        (widget.width ?? widget.size).clamp(AppSpacing.minTouchTarget, 240.0);
    final effectiveHeight =
        (widget.height ?? widget.size).clamp(AppSpacing.minTouchTarget, 240.0);

    final effectiveRadius = widget.isCircle
        ? BorderRadius.circular(effectiveWidth / 2)
        : (widget.borderRadius ?? BorderRadius.circular(AppRadii.md));

    final activeAccent = widget.activeColor ?? c.accent;
    final baseBg = widget.isActive
        ? activeAccent
        : (widget.backgroundColor ?? c.control);

    final pressedBg = widget.isActive
        ? activeAccent.withValues(alpha: 0.86)
        : (widget.backgroundColor != null
            ? Color.lerp(widget.backgroundColor!, c.controlPressed, 0.35)!
            : c.controlPressed);

    final effectiveBorder = widget.borderColor ??
        (widget.isActive ? activeAccent : c.cardBorder);

    final effectiveIconColor = widget.isActive
        ? c.onAccent
        : (widget.iconColor ?? c.iconPrimary);

    final effectiveTextColor = widget.isActive
        ? c.onAccent
        : (widget.textColor ?? c.textPrimary);

    Widget content;
    if (widget.child != null) {
      content = widget.child!;
    } else if (widget.icon != null && widget.label != null) {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(widget.icon, color: effectiveIconColor, size: 19),
          const SizedBox(height: 2),
          Text(
            widget.label!,
            style: TextStyle(
              color: effectiveTextColor,
              fontSize: 9.5,
              height: 1.1,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      );
    } else if (widget.icon != null) {
      content = Icon(widget.icon, color: effectiveIconColor, size: 22);
    } else {
      content = Text(
        widget.label!,
        style: TextStyle(
          color: effectiveTextColor,
          fontSize: 13,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      );
    }

    Widget button = TactilePress(
      isPressed: _isPressed,
      child: AnimatedContainer(
        duration: AppMotion.duration(context, AppMotion.fast),
        curve: AppMotion.curve,
        width: effectiveWidth,
        height: effectiveHeight,
        constraints: const BoxConstraints(
          minWidth: AppSpacing.minTouchTarget,
          minHeight: AppSpacing.minTouchTarget,
        ),
        decoration: BoxDecoration(
          color: _isPressed ? pressedBg : baseBg,
          borderRadius: effectiveRadius,
          border: Border.all(
            color: _isPressed
                ? (widget.isActive ? activeAccent : c.divider)
                : effectiveBorder,
            width: 0.9,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: effectiveRadius,
            splashColor: activeAccent.withValues(alpha: 0.14),
            highlightColor: Colors.transparent,
            onTapDown: widget.onPressed != null
                ? (_) => setState(() => _isPressed = true)
                : null,
            onTapUp: widget.onPressed != null
                ? (_) => setState(() => _isPressed = false)
                : null,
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
