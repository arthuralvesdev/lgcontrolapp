import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../theme/app_theme.dart';
import 'remote_button.dart';

/// Quick action buttons cluster for TV navigation:
/// Back, Home, Menu, Exit, Info.
/// Adapts button sizing on compact viewports to guarantee zero overflow
/// while preserving >= 44x44 touch targets.
class QuickActionsWidget extends StatelessWidget {
  const QuickActionsWidget({
    super.key,
    required this.controller,
    this.buttonSize = 52.0,
    this.showLabels = true,
  });

  final TvRemoteController controller;
  final double buttonSize;
  final bool showLabels;

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: c.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxButton = ((constraints.maxWidth - 24) / 5)
              .clamp(AppSpacing.minTouchTarget, buttonSize);

          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // BACK
              RemoteButton(
                icon: Icons.arrow_back_rounded,
                label: showLabels ? 'BACK' : null,
                tooltip: 'Back',
                size: maxButton,
                onPressed: controller.back,
              ),

              // HOME (tonal accent highlight)
              RemoteButton(
                icon: Icons.home_rounded,
                label: showLabels ? 'HOME' : null,
                tooltip: 'Home Dashboard',
                size: maxButton,
                backgroundColor: c.accentTint,
                iconColor: c.accent,
                textColor: c.accent,
                borderColor: c.accent.withValues(alpha: 0.28),
                onPressed: controller.home,
              ),

              // MENU
              RemoteButton(
                icon: Icons.menu_rounded,
                label: showLabels ? 'MENU' : null,
                tooltip: 'Quick Settings / Menu',
                size: maxButton,
                onPressed: controller.menu,
              ),

              // EXIT
              RemoteButton(
                icon: Icons.close_rounded,
                label: showLabels ? 'EXIT' : null,
                tooltip: 'Exit App',
                size: maxButton,
                onPressed: controller.exit,
              ),

              // INFO
              RemoteButton(
                icon: Icons.info_outline_rounded,
                label: showLabels ? 'INFO' : null,
                tooltip: 'Program Info',
                size: maxButton,
                onPressed: controller.info,
              ),
            ],
          );
        },
      ),
    );
  }
}
