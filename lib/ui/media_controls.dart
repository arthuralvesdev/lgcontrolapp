import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Media playback control suite:
/// Play, Pause, Stop, Rewind, FastForward.
class MediaControlsWidget extends StatelessWidget {
  const MediaControlsWidget({
    super.key,
    required this.controller,
    this.buttonSize = 50.0,
  });

  final TvRemoteController controller;
  final double buttonSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.buttonBorderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(left: 6, bottom: 8),
            child: Row(
              children: [
                Icon(Icons.play_circle_outline_rounded,
                    size: 16, color: AppColors.textSecondary),
                SizedBox(width: 8),
                Text(
                  'MEDIA PLAYBACK',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // REWIND
              RemoteButton(
                icon: Icons.fast_rewind_rounded,
                tooltip: 'Rewind',
                size: buttonSize,
                onPressed: controller.rewind,
              ),

              // PLAY (prominent accent)
              RemoteButton(
                icon: Icons.play_arrow_rounded,
                tooltip: 'Play',
                size: buttonSize + 6,
                activeColor: AppColors.accentCyan,
                isActive: true,
                onPressed: controller.play,
              ),

              // PAUSE
              RemoteButton(
                icon: Icons.pause_rounded,
                tooltip: 'Pause',
                size: buttonSize,
                onPressed: controller.pause,
              ),

              // STOP
              RemoteButton(
                icon: Icons.stop_rounded,
                tooltip: 'Stop',
                size: buttonSize,
                onPressed: controller.stop,
              ),

              // FAST FORWARD
              RemoteButton(
                icon: Icons.fast_forward_rounded,
                tooltip: 'Fast Forward',
                size: buttonSize,
                onPressed: controller.fastForward,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
