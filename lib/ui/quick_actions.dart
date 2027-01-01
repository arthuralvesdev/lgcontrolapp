import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Quick action buttons cluster for TV navigation:
/// Back, Home, Menu, Exit, Info.
class QuickActionsWidget extends StatelessWidget {
  const QuickActionsWidget({
    super.key,
    required this.controller,
    this.buttonSize = 54.0,
    this.showLabels = true,
  });

  final TvRemoteController controller;
  final double buttonSize;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.remoteSurface.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.buttonBorderSubtle),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // BACK
          RemoteButton(
            icon: Icons.arrow_back_rounded,
            label: showLabels ? 'BACK' : null,
            tooltip: 'Back',
            size: buttonSize,
            onPressed: controller.back,
          ),

          // HOME (highlighted accent)
          RemoteButton(
            icon: Icons.home_rounded,
            label: showLabels ? 'HOME' : null,
            tooltip: 'Home Dashboard',
            size: buttonSize,
            iconColor: AppColors.accentCyan,
            borderColor: AppColors.buttonBorder,
            onPressed: controller.home,
          ),

          // MENU
          RemoteButton(
            icon: Icons.menu_rounded,
            label: showLabels ? 'MENU' : null,
            tooltip: 'Quick Settings / Menu',
            size: buttonSize,
            onPressed: controller.menu,
          ),

          // EXIT
          RemoteButton(
            icon: Icons.close_rounded,
            label: showLabels ? 'EXIT' : null,
            tooltip: 'Exit App',
            size: buttonSize,
            onPressed: controller.exit,
          ),

          // INFO
          RemoteButton(
            icon: Icons.info_outline_rounded,
            label: showLabels ? 'INFO' : null,
            tooltip: 'Program Info',
            size: buttonSize,
            onPressed: controller.info,
          ),
        ],
      ),
    );
  }
}
