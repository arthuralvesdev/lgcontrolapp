import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Power button with clear semantic destructive red styling when powered on,
/// calm tonal standby state, tactile press scale, and accidental-press confirmation.
class PowerButton extends StatefulWidget {
  const PowerButton({
    super.key,
    required this.controller,
    this.size = 52.0,
    this.requireConfirmation = true,
  });

  final TvRemoteController controller;
  final double size;
  final bool requireConfirmation;

  @override
  State<PowerButton> createState() => _PowerButtonState();
}

class _PowerButtonState extends State<PowerButton> {
  bool _isPressed = false;

  Future<void> _handlePowerPress() async {
    AppHaptics.mediumImpact();

    if (widget.requireConfirmation && widget.controller.isConnected) {
      final c = context.craftColors;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(color: c.divider, width: 0.9),
          ),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: c.dangerTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.power_settings_new_rounded,
                  color: c.danger,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              const Expanded(child: Text('Power Off TV?')),
            ],
          ),
          content: Text(
            widget.controller.activeDevice != null
                ? 'Turn off "${widget.controller.activeDevice!.name}"? This will place the TV in standby.'
                : 'Turn off the connected TV?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: c.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadii.sm),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text(
                'Power Off',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

      if (confirmed == true) {
        AppHaptics.heavyImpact();
        await widget.controller.powerOff();
      }
    } else {
      AppHaptics.heavyImpact();
      await widget.controller.power();
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;
    final effectiveSize =
        widget.size.clamp(AppSpacing.minTouchTarget, 80.0);

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isPoweredOn =
            widget.controller.isPowerOn && widget.controller.isConnected;

        final bgColor = _isPressed
            ? (isPoweredOn
                ? c.danger.withValues(alpha: 0.28)
                : c.controlPressed)
            : (isPoweredOn ? c.dangerTint : c.surface);

        final borderColor = isPoweredOn
            ? c.danger.withValues(alpha: 0.45)
            : c.cardBorder;

        return Semantics(
          button: true,
          label: isPoweredOn ? 'Power Off TV' : 'Power On TV',
          child: Tooltip(
            message: isPoweredOn ? 'Power Off' : 'Turn On (Wake-on-LAN)',
            child: TactilePress(
              isPressed: _isPressed,
              pressedScale: AppMotion.emphasisPressedScale,
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.fast),
                curve: AppMotion.curve,
                width: effectiveSize,
                height: effectiveSize,
                constraints: const BoxConstraints(
                  minWidth: AppSpacing.minTouchTarget,
                  minHeight: AppSpacing.minTouchTarget,
                ),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bgColor,
                  border: Border.all(
                    color: borderColor,
                    width: 1.0,
                  ),
                ),
                child: Material(
                  color: Colors.transparent,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    splashColor: c.danger.withValues(alpha: 0.18),
                    highlightColor: Colors.transparent,
                    onTapDown: (_) => setState(() => _isPressed = true),
                    onTapUp: (_) => setState(() => _isPressed = false),
                    onTapCancel: () => setState(() => _isPressed = false),
                    onTap: _handlePowerPress,
                    child: Center(
                      child: Icon(
                        Icons.power_settings_new_rounded,
                        size: effectiveSize * 0.46,
                        color: isPoweredOn ? c.danger : c.iconSecondary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
