import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/tv_key.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';
import 'connection_status_bar.dart';
import 'discovery_sheet.dart';
import 'dpad_widget.dart';
import 'media_controls.dart';
import 'power_button.dart';
import 'quick_actions.dart';
import 'text_input_dialog.dart';
import 'volume_controls.dart';

/// Master mobile-first iOS Craft TV remote control user interface.
/// Integrates Live Activity connection pill, D-Pad clickpad, quick actions,
/// power control, volume suite, media playback, keyboard input, and theme toggle.
class RemoteScreen extends StatefulWidget {
  const RemoteScreen({
    super.key,
    required this.controller,
    this.themeMode,
    this.onCycleTheme,
  });

  final TvRemoteController controller;
  final AppThemeMode? themeMode;
  final VoidCallback? onCycleTheme;

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  void _openDiscoverySheet() {
    DiscoverySheet.show(context, controller: widget.controller);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;

    return Scaffold(
      backgroundColor: c.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompact =
                constraints.maxHeight < 700 || constraints.maxWidth < 380;
            final sectionGap = isCompact ? AppSpacing.sm : AppSpacing.md;
            final dpadSize = isCompact ? 204.0 : 236.0;
            final quickBtnSize = isCompact ? 48.0 : 52.0;

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: isCompact ? AppSpacing.sm : AppSpacing.md,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      (constraints.maxHeight - (isCompact ? 16 : 24)).clamp(
                    0.0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top Bar: Live Activity Status Pill + Power Button
                    Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ConnectionStatusBar(
                                controller: widget.controller,
                                onTapOpenDiscovery: _openDiscoverySheet,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            PowerButton(
                              controller: widget.controller,
                              size: isCompact ? 48 : 52,
                            ),
                          ],
                        ),
                        SizedBox(height: sectionGap),

                        // Quick Actions: Back, Home, Menu, Exit, Info
                        QuickActionsWidget(
                          controller: widget.controller,
                          buttonSize: quickBtnSize,
                        ),
                      ],
                    ),

                    SizedBox(height: sectionGap),

                    // Center D-Pad Clickpad + Auxiliary Row
                    Column(
                      children: [
                        DpadWidget(
                          controller: widget.controller,
                          size: dpadSize,
                        ),
                        SizedBox(height: sectionGap),

                        // Auxiliary Row: Keyboard + Color Keys (+ optional Theme toggle)
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.md,
                          runSpacing: AppSpacing.sm,
                          children: [
                            TextInputButton(
                              controller: widget.controller,
                              size: isCompact ? 48 : 50,
                            ),
                            _buildColorQuickButtons(c),
                            if (widget.onCycleTheme != null)
                              _ThemeModeButton(
                                mode: widget.themeMode ?? c.mode,
                                onPressed: widget.onCycleTheme!,
                              ),
                          ],
                        ),
                      ],
                    ),

                    SizedBox(height: sectionGap),

                    // Lower Section: Volume Suite & Media Playback
                    Column(
                      children: [
                        VolumeControlsWidget(controller: widget.controller),
                        SizedBox(height: sectionGap),
                        MediaControlsWidget(
                          controller: widget.controller,
                          buttonSize: isCompact ? 44 : 48,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildColorQuickButtons(IosCraftColors c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(color: c.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ColorKeyButton(
            color: c.colorKeyRed,
            label: 'Red Key',
            onPressed: () {
              AppHaptics.selection();
              widget.controller.sendKey(TvKey.red);
            },
          ),
          _ColorKeyButton(
            color: c.colorKeyGreen,
            label: 'Green Key',
            onPressed: () {
              AppHaptics.selection();
              widget.controller.sendKey(TvKey.green);
            },
          ),
          _ColorKeyButton(
            color: c.colorKeyYellow,
            label: 'Yellow Key',
            onPressed: () {
              AppHaptics.selection();
              widget.controller.sendKey(TvKey.yellow);
            },
          ),
          _ColorKeyButton(
            color: c.colorKeyBlue,
            label: 'Blue Key',
            onPressed: () {
              AppHaptics.selection();
              widget.controller.sendKey(TvKey.blue);
            },
          ),
        ],
      ),
    );
  }
}

/// Accessible >= 44x44 touch target for LG color keys with crisp iOS dot indicator.
class _ColorKeyButton extends StatefulWidget {
  const _ColorKeyButton({
    required this.color,
    required this.label,
    required this.onPressed,
  });

  final Color color;
  final String label;
  final VoidCallback onPressed;

  @override
  State<_ColorKeyButton> createState() => _ColorKeyButtonState();
}

class _ColorKeyButtonState extends State<_ColorKeyButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: widget.label,
      child: Tooltip(
        message: widget.label,
        child: TactilePress(
          isPressed: _isPressed,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              splashColor: widget.color.withValues(alpha: 0.2),
              highlightColor: Colors.transparent,
              onTapDown: (_) => setState(() => _isPressed = true),
              onTapUp: (_) => setState(() => _isPressed = false),
              onTapCancel: () => setState(() => _isPressed = false),
              onTap: widget.onPressed,
              child: SizedBox(
                width: AppSpacing.minTouchTarget,
                height: AppSpacing.minTouchTarget,
                child: Center(
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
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

/// Compact >= 44x44 appearance switcher cycling Dark -> OLED -> Light.
class _ThemeModeButton extends StatefulWidget {
  const _ThemeModeButton({
    required this.mode,
    required this.onPressed,
  });

  final AppThemeMode mode;
  final VoidCallback onPressed;

  @override
  State<_ThemeModeButton> createState() => _ThemeModeButtonState();
}

class _ThemeModeButtonState extends State<_ThemeModeButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;
    final label = 'Appearance: ${widget.mode.label}';

    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: '$label (tap to switch)',
        child: TactilePress(
          isPressed: _isPressed,
          child: AnimatedContainer(
            duration: AppMotion.duration(context, AppMotion.fast),
            curve: AppMotion.curve,
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: _isPressed ? c.controlPressed : c.surface,
              shape: BoxShape.circle,
              border: Border.all(color: c.cardBorder),
            ),
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                splashColor: c.accentTint,
                highlightColor: Colors.transparent,
                onTapDown: (_) => setState(() => _isPressed = true),
                onTapUp: (_) => setState(() => _isPressed = false),
                onTapCancel: () => setState(() => _isPressed = false),
                onTap: () {
                  AppHaptics.selection();
                  widget.onPressed();
                },
                child: Icon(
                  widget.mode.icon,
                  size: 20,
                  color: c.iconPrimary,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
