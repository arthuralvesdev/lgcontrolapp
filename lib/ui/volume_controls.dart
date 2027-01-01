import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Volume control suite featuring Volume Up, Volume Down, Mute toggle,
/// and an interactive direct volume slider styled with iOS Control Center clarity.
class VolumeControlsWidget extends StatelessWidget {
  const VolumeControlsWidget({
    super.key,
    required this.controller,
  });

  final TvRemoteController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final volume = controller.volume;
        final isMuted = controller.isMuted;

        return Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(AppRadii.xl),
            border: Border.all(color: c.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header row: Label + tabular numeric / muted pill
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        isMuted
                            ? Icons.volume_off_rounded
                            : Icons.volume_up_rounded,
                        size: 16,
                        color: isMuted ? c.danger : c.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'VOLUME',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.7,
                          color: c.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  AnimatedContainer(
                    duration: AppMotion.duration(context, AppMotion.fast),
                    curve: AppMotion.curve,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isMuted ? c.dangerTint : c.accentTint,
                      borderRadius: BorderRadius.circular(AppRadii.pill),
                    ),
                    child: Text(
                      isMuted ? 'MUTED' : '$volume%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isMuted ? c.danger : c.accent,
                        letterSpacing: 0.3,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Buttons row: Volume Down (-), Mute Toggle, Volume Up (+)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  RemoteButton(
                    icon: Icons.remove_rounded,
                    label: 'VOL -',
                    tooltip: 'Volume Down',
                    size: 52,
                    onPressed: controller.volumeDown,
                  ),
                  RemoteButton(
                    icon: isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_mute_rounded,
                    label: isMuted ? 'MUTED' : 'MUTE',
                    tooltip: isMuted ? 'Unmute' : 'Mute Audio',
                    size: 52,
                    isActive: isMuted,
                    activeColor: c.danger,
                    onPressed: controller.toggleMute,
                  ),
                  RemoteButton(
                    icon: Icons.add_rounded,
                    label: 'VOL +',
                    tooltip: 'Volume Up',
                    size: 52,
                    onPressed: controller.volumeUp,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              // Interactive volume slider
              Row(
                children: [
                  Icon(
                    Icons.volume_mute_rounded,
                    size: 18,
                    color: c.iconSecondary,
                  ),
                  Expanded(
                    child: Slider(
                      value: isMuted ? 0.0 : volume.toDouble(),
                      min: 0.0,
                      max: 100.0,
                      divisions: 100,
                      label: '$volume%',
                      onChanged: (val) {
                        AppHaptics.selection();
                        controller.setVolume(val.round());
                      },
                    ),
                  ),
                  Icon(
                    Icons.volume_up_rounded,
                    size: 18,
                    color: c.iconSecondary,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
