import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_theme.dart';

/// Power button with distinct red styling, active power toggle feedback,
/// and accidental-press confirmation dialog.
class PowerButton extends StatefulWidget {
  const PowerButton({
    super.key,
    required this.controller,
    this.size = 56.0,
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
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppColors.cardSurface,
          title: const Row(
            children: [
              Icon(Icons.power_settings_new_rounded,
                  color: AppColors.powerRed, size: 28),
              SizedBox(width: 12),
              Text('Power Off TV?'),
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
              child: const Text('Cancel',
                  style: TextStyle(color: AppColors.textSecondary)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.powerRed,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Power Off'),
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
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final isPoweredOn =
            widget.controller.isPowerOn && widget.controller.isConnected;

        return Semantics(
          button: true,
          label: isPoweredOn ? 'Power Off TV' : 'Power On TV',
          child: Tooltip(
            message: isPoweredOn ? 'Power Off' : 'Turn On (Wake-on-LAN)',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: widget.size,
              height: widget.size,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _isPressed
                    ? AppColors.powerRed.withValues(alpha: 0.3)
                    : (isPoweredOn
                        ? AppColors.powerBg
                        : AppColors.buttonSurface),
                border: Border.all(
                  color:
                      isPoweredOn ? AppColors.powerRed : AppColors.buttonBorder,
                  width: 1.8,
                ),
                boxShadow: isPoweredOn
                    ? [
                        BoxShadow(
                          color: AppColors.powerRed.withValues(alpha: 0.4),
                          blurRadius: 12,
                          spreadRadius: 1,
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
              ),
              child: Material(
                color: Colors.transparent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  splashColor: AppColors.powerRed.withValues(alpha: 0.4),
                  highlightColor: Colors.white.withValues(alpha: 0.1),
                  onTapDown: (_) => setState(() => _isPressed = true),
                  onTapUp: (_) => setState(() => _isPressed = false),
                  onTapCancel: () => setState(() => _isPressed = false),
                  onTap: _handlePowerPress,
                  child: Center(
                    child: Icon(
                      Icons.power_settings_new_rounded,
                      size: widget.size * 0.48,
                      color: isPoweredOn
                          ? AppColors.powerRed
                          : AppColors.iconSecondary,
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
