import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/tv_key.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Apple TV Remote–inspired directional clickpad (D-Pad) with Up, Down, Left,
/// Right and tactile center OK/Select button.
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
    this.size = 236.0,
    this.enabled = true,
  });

  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;
  final VoidCallback? onSelect;
  final ValueChanged<TvDirection>? onDirection;
  final TvRemoteController? controller;
  final double size;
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
    final c = context.craftColors;
    final centerSize = size * 0.37;

    return Center(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Outer Clickpad Disc
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.dpadOuter,
                border: Border.all(
                  color: c.divider,
                  width: 1.0,
                ),
                boxShadow: c.isLight
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ]
                    : null,
              ),
            ),

            // UP Direction Button
            Positioned(
              top: 4,
              left: size * 0.24,
              right: size * 0.24,
              height: (size - centerSize) / 2 + 4,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_up_rounded,
                semanticLabel: 'Navigate Up',
                tooltip: 'Up',
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(size / 2),
                  bottom: const Radius.circular(14),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.up, onUp),
              ),
            ),

            // DOWN Direction Button
            Positioned(
              bottom: 4,
              left: size * 0.24,
              right: size * 0.24,
              height: (size - centerSize) / 2 + 4,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_down_rounded,
                semanticLabel: 'Navigate Down',
                tooltip: 'Down',
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(size / 2),
                  top: const Radius.circular(14),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.down, onDown),
              ),
            ),

            // LEFT Direction Button
            Positioned(
              left: 4,
              top: size * 0.24,
              bottom: size * 0.24,
              width: (size - centerSize) / 2 + 4,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_left_rounded,
                semanticLabel: 'Navigate Left',
                tooltip: 'Left',
                borderRadius: BorderRadius.horizontal(
                  left: Radius.circular(size / 2),
                  right: const Radius.circular(14),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.left, onLeft),
              ),
            ),

            // RIGHT Direction Button
            Positioned(
              right: 4,
              top: size * 0.24,
              bottom: size * 0.24,
              width: (size - centerSize) / 2 + 4,
              child: _DpadDirectionButton(
                icon: Icons.keyboard_arrow_right_rounded,
                semanticLabel: 'Navigate Right',
                tooltip: 'Right',
                borderRadius: BorderRadius.horizontal(
                  right: Radius.circular(size / 2),
                  left: const Radius.circular(14),
                ),
                enabled: enabled,
                onPressed: () => _handleDirection(TvDirection.right, onRight),
              ),
            ),

            // Subtle Recess Ring around OK
            Container(
              width: centerSize + 10,
              height: centerSize + 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.dpadOuter,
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
    final c = context.craftColors;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.semanticLabel,
      child: Tooltip(
        message: widget.tooltip,
        child: TactilePress(
          isPressed: _isPressed,
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.fast),
            curve: AppMotion.curve,
            decoration: BoxDecoration(
              color: _isPressed ? c.dpadKeyPressed : c.dpadKey,
              borderRadius: widget.borderRadius,
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: widget.borderRadius,
                splashColor: c.accentTint,
                highlightColor: Colors.transparent,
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
                    size: 32,
                    color: widget.enabled
                        ? (_isPressed ? c.accent : c.iconPrimary)
                        : c.textMuted,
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
    final c = context.craftColors;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: 'OK / Select',
      child: Tooltip(
        message: 'Select (OK)',
        child: TactilePress(
          isPressed: _isPressed,
          pressedScale: AppMotion.emphasisPressedScale,
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.fast),
            curve: AppMotion.curve,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _isPressed ? c.dpadCenterPressed : c.dpadCenter,
              border: Border.all(
                color: _isPressed ? c.accent : c.divider,
                width: 1.0,
              ),
              boxShadow: c.isLight
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                splashColor: c.accentTint,
                highlightColor: Colors.transparent,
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
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8,
                      color: widget.enabled
                          ? (_isPressed ? c.accent : c.textPrimary)
                          : c.textMuted,
                    ),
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
