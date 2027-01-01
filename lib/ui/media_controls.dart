import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Media playback control suite:
/// Play, Pause, Stop, Rewind, FastForward.
/// Adapts button sizing on compact screens while enforcing >= 44x44 targets.
class MediaControlsWidget extends StatelessWidget {
  const MediaControlsWidget({
    super.key,
    required this.controller,
    this.buttonSize = 48.0,
  });

  final TvRemoteController controller;
  final double buttonSize;

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: c.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: AppSpacing.sm),
            child: Row(
              children: [
                Icon(
                  Icons.play_circle_outline_rounded,
                  size: 15,
                  color: c.textSecondary,
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'MEDIA PLAYBACK',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.7,
                    color: c.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final maxStandard = ((constraints.maxWidth - 28) / 5)
                  .clamp(AppSpacing.minTouchTarget, buttonSize);
              final playSize =
                  (maxStandard + 4).clamp(AppSpacing.minTouchTarget, 54.0);

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  RemoteButton(
                    icon: Icons.fast_rewind_rounded,
                    tooltip: 'Rewind',
                    size: maxStandard,
                    onPressed: controller.rewind,
                  ),
                  RemoteButton(
                    icon: Icons.play_arrow_rounded,
                    tooltip: 'Play',
                    size: playSize,
                    activeColor: c.accent,
                    isActive: true,
                    onPressed: controller.play,
                  ),
                  RemoteButton(
                    icon: Icons.pause_rounded,
                    tooltip: 'Pause',
                    size: maxStandard,
                    onPressed: controller.pause,
                  ),
                  RemoteButton(
                    icon: Icons.stop_rounded,
                    tooltip: 'Stop',
                    size: maxStandard,
                    onPressed: controller.stop,
                  ),
                  RemoteButton(
                    icon: Icons.fast_forward_rounded,
                    tooltip: 'Fast Forward',
                    size: maxStandard,
                    onPressed: controller.fastForward,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
