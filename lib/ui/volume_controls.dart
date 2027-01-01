import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Volume control suite featuring Volume Up, Volume Down, Mute toggle,
/// and an interactive direct volume slider.
class VolumeControlsWidget extends StatelessWidget {
  const VolumeControlsWidget({
    super.key,
    required this.controller,
  });

  final TvRemoteController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final volume = controller.volume;
        final isMuted = controller.isMuted;

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.cardSurface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.buttonBorderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header row: Label + Mute status badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.volume_up_rounded,
                          size: 18, color: AppColors.textSecondary),
                      SizedBox(width: 8),
                      Text(
                        'VOLUME',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isMuted
                          ? AppColors.powerRed.withValues(alpha: 0.18)
                          : AppColors.buttonSurface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isMuted
                            ? AppColors.powerRed.withValues(alpha: 0.5)
                            : AppColors.buttonBorder,
                      ),
                    ),
                    child: Text(
                      isMuted ? 'MUTED' : '$volume%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color:
                            isMuted ? AppColors.powerRed : AppColors.accentCyan,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Buttons row: Volume Down (-), Mute Toggle, Volume Up (+)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Volume Down
                  RemoteButton(
                    icon: Icons.remove_rounded,
                    label: 'VOL -',
                    tooltip: 'Volume Down',
                    size: 54,
                    onPressed: controller.volumeDown,
                  ),

                  // Mute toggle button
                  RemoteButton(
                    icon: isMuted
                        ? Icons.volume_off_rounded
                        : Icons.volume_mute_rounded,
                    label: isMuted ? 'MUTED' : 'MUTE',
                    tooltip: isMuted ? 'Unmute' : 'Mute Audio',
                    size: 54,
                    isActive: isMuted,
                    activeColor: AppColors.powerRed,
                    onPressed: controller.toggleMute,
                  ),

                  // Volume Up
                  RemoteButton(
                    icon: Icons.add_rounded,
                    label: 'VOL +',
                    tooltip: 'Volume Up',
                    size: 54,
                    onPressed: controller.volumeUp,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Interactive volume slider
              Row(
                children: [
                  const Icon(
                    Icons.volume_mute_rounded,
                    size: 20,
                    color: AppColors.iconSecondary,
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
                  const Icon(
                    Icons.volume_up_rounded,
                    size: 20,
                    color: AppColors.iconSecondary,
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
