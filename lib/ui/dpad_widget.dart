import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/tv_key.dart';
import '../theme/app_theme.dart';

/// Directional navigation pad (D-Pad) with Up, Down, Left, Right and center OK/Select button.
/// Features high-contrast dark remote styling, touch-friendly oversized targets,
/// tactile haptic feedback, and accessible semantics.
class DpadWidget extends StatelessWidget {
  const DpadWidget({
    super.key,
    this.onUp,
    this.onDown,
    this.onLeft,
    this.onRight,
    this.onSelect,
    this.onDirection,
    this.controller,
    this.size = 250.0,
    this.enabled = true,
  });

  /// Optional callbacks for directional buttons.
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;
  final VoidCallback? onSelect;
  final ValueChanged<TvDirection>? onDirection;

  /// Optional controller to trigger directly.
  final TvRemoteController? controller;

  /// Outer diameter of the D-Pad.
  final double size;

  /// Whether the D-Pad is interactive.
  final bool enabled;

  void _handleDirection(TvDirection direction, VoidCallback? specificCallback) {
    if (!enabled) return;
    AppHaptics.selection();
    specificCallback?.call();
    onDirection?.call(direction);
    controller?.sendDirection(direction);
  }

  void _handleSelect() {
    if (!enabled) return;
    AppHaptics.mediumImpact();
    onSelect?.call();
    controller?.select();
  }

  @override
  Widget build(BuildContext context) {
    final centerSize = size * 0.38;

    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer Ring Background with depth & border
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.dpadRing,
                border: Border.all(
                  color: AppColors.buttonBorder,
                  width: 2.0,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                  const BoxShadow(
                    color: Color(0x1AFFFFFF),
                    blurRadius: 2,
                    offset: Offset(0, -1),
                  ),
                ],
              ),
            ),

            // UP Direction Button
            Positioned(
              top: 0,
              left: size * 0.22,
              right: size * 0.22,
              height: (size - centerSize) / 2 + 10,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_up_rounded,
                semanticLabel: 'Navigate Up',
                tooltip: 'Up',
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(size / 2),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.up, onUp),
              ),
            ),

            // DOWN Direction Button
            Positioned(
              bottom: 0,
              left: size * 0.22,
              right: size * 0.22,
              height: (size - centerSize) / 2 + 10,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_down_rounded,
                semanticLabel: 'Navigate Down',
                tooltip: 'Down',
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(size / 2),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.down, onDown),
              ),
            ),

            // LEFT Direction Button
            Positioned(
              left: 0,
              top: size * 0.22,
              bottom: size * 0.22,
              width: (size - centerSize) / 2 + 10,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_left_rounded,
                semanticLabel: 'Navigate Left',
                tooltip: 'Left',
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(size / 2),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.left, onLeft),
              ),
            ),

            // RIGHT Direction Button
            Positioned(
              right: 0,
              top: size * 0.22,
              bottom: size * 0.22,
              width: (size - centerSize) / 2 + 10,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_right_rounded,
                semanticLabel: 'Navigate Right',
                tooltip: 'Right',
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(size / 2),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.right, onRight),
              ),
            ),

            // Center Ring Glow / Accent Ring
            Container(
              width: centerSize + 12,
              height: centerSize + 12,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.dpadRing,
              ),
            ),

            // Center OK / SELECT Button
            SizedBox(
              width: centerSize,
              height: centerSize,
              child: _CenterOkButton(
                enabled: enabled,
                onPressed: _handleSelect,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DpadDirectionButton extends StatefulWidget {
  const _DpadDirectionButton({
    required this.icon,
    required this.semanticLabel,
    required this.tooltip,
    required this.borderRadius,
    required this.onPressed,
    required this.enabled,
  });

  final IconData icon;
  final String semanticLabel;
  final String tooltip;
  final BorderRadius borderRadius;
  final VoidCallback onPressed;
  final bool enabled;

  @override
  State<_DpadDirectionButton> createState() => _DpadDirectionButtonState();
}

class _DpadDirectionButtonState extends State<_DpadDirectionButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      child: Tooltip(
        message: widget.tooltip,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          decoration: BoxDecoration(
            color: _isPressed
                ? AppColors.dpadButtonActive
                : AppColors.dpadButton.withValues(alpha: 0.9),
            borderRadius: widget.borderRadius,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: widget.borderRadius,
              splashColor: AppColors.accentCyan.withValues(alpha: 0.25),
              highlightColor: Colors.white.withValues(alpha: 0.08),
              onTapDown: widget.enabled
                  ? (_) => setState(() => _isPressed = true)
                  : null,
              onTapUp: widget.enabled
                  ? (_) => setState(() => _isPressed = false)
                  : null,
              onTapCancel: () => setState(() => _isPressed = false),
              onTap: widget.enabled ? widget.onPressed : null,
              child: Center(
                child: Icon(
                  widget.icon,
                  size: 38,
                  color: widget.enabled
                      ? (_isPressed
                          ? AppColors.accentCyan
                          : AppColors.iconPrimary)
                      : AppColors.textMuted,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CenterOkButton extends StatefulWidget {
  const _CenterOkButton({
    required this.enabled,
    required this.onPressed,
  });

  final bool enabled;
  final VoidCallback onPressed;

  @override
  State<_CenterOkButton> createState() => _CenterOkButtonState();
}

class _CenterOkButtonState extends State<_CenterOkButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: 'OK / Select',
      child: Tooltip(
        message: 'Select (OK)',
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _isPressed
                ? AppColors.buttonSurfaceHover
                : AppColors.dpadCenter,
            border: Border.all(
              color: _isPressed ? AppColors.accentCyan : AppColors.buttonBorder,
              width: 2.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
              if (_isPressed)
                const BoxShadow(
                  color: AppColors.accentCyanGlow,
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              splashColor: AppColors.accentCyan.withValues(alpha: 0.3),
              highlightColor: Colors.white.withValues(alpha: 0.1),
              onTapDown: widget.enabled
                  ? (_) => setState(() => _isPressed = true)
                  : null,
              onTapUp: widget.enabled
                  ? (_) => setState(() => _isPressed = false)
                  : null,
              onTapCancel: () => setState(() => _isPressed = false),
              onTap: widget.enabled ? widget.onPressed : null,
              child: Center(
                child: Text(
                  'OK',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.2,
                    color: widget.enabled
                        ? (_isPressed
                            ? AppColors.accentCyan
                            : AppColors.textPrimary)
                        : AppColors.textMuted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
