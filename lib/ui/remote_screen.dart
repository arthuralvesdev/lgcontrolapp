import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/tv_key.dart';
import '../theme/app_theme.dart';
import 'connection_status_bar.dart';
import 'discovery_sheet.dart';
import 'dpad_widget.dart';
import 'media_controls.dart';
import 'power_button.dart';
import 'quick_actions.dart';
import 'text_input_dialog.dart';
import 'volume_controls.dart';

/// Master mobile-first TV remote control user interface.
/// Integrates D-Pad navigation, quick actions, power control, volume adjustment,
/// media controls, text input, and reactive connection management.
class RemoteScreen extends StatefulWidget {
  const RemoteScreen({
    super.key,
    required this.controller,
  });

  final TvRemoteController controller;

  @override
  State<RemoteScreen> createState() => _RemoteScreenState();
}

class _RemoteScreenState extends State<RemoteScreen> {
  void _openDiscoverySheet() {
    DiscoverySheet.show(context, controller: widget.controller);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 24,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Top App Bar / Connection Row
                    Column(
                      children: [
                        Row(
                          children: [
                            // Connection Status Bar
                            Expanded(
                              child: ConnectionStatusBar(
                                controller: widget.controller,
                                onTapOpenDiscovery: _openDiscoverySheet,
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Power Button
                            PowerButton(
                              controller: widget.controller,
                              size: 52,
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Quick Actions Bar: Back, Home, Menu, Exit, Info
                        QuickActionsWidget(
                          controller: widget.controller,
                          buttonSize: 52,
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Center D-Pad Navigation Area
                    Column(
                      children: [
                        // D-Pad navigation wheel
                        DpadWidget(
                          controller: widget.controller,
                          size: 240,
                        ),
                        const SizedBox(height: 12),

                        // Auxiliary Action Row: Keyboard Text Input & Source/Input
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            TextInputButton(
                              controller: widget.controller,
                              size: 50,
                            ),
                            const SizedBox(width: 16),
                            _buildColorQuickButtons(),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    // Lower Section: Volume Suite & Media Playback
                    Column(
                      children: [
                        // Volume controls with Vol Up, Vol Down, Mute, and Volume Slider
                        VolumeControlsWidget(controller: widget.controller),
                        const SizedBox(height: 12),

                        // Media Playback Controls
                        MediaControlsWidget(controller: widget.controller),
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

  Widget _buildColorQuickButtons() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.buttonBorderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _colorDot(const Color(0xFFE53935), 'Red Key', TvKey.red),
          const SizedBox(width: 8),
          _colorDot(const Color(0xFF43A047), 'Green Key', TvKey.green),
          const SizedBox(width: 8),
          _colorDot(const Color(0xFFFDD835), 'Yellow Key', TvKey.yellow),
          const SizedBox(width: 8),
          _colorDot(const Color(0xFF1E88E5), 'Blue Key', TvKey.blue),
        ],
      ),
    );
  }

  Widget _colorDot(Color color, String label, TvKey key) {
    return Semantics(
      button: true,
      label: label,
      child: Tooltip(
        message: label,
        child: InkWell(
          onTap: () {
            AppHaptics.selection();
            widget.controller.sendKey(key);
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.35),
                  blurRadius: 4,
                  spreadRadius: 1,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
