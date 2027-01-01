import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/connection_state.dart';
import '../theme/app_motion.dart';
import '../theme/app_theme.dart';

/// Live Activity–style connection status pill showing current TV state:
/// Connected, Connecting, Discovering, Standby, Pairing Prompt Needed,
/// Disconnected, or Error. Tapping opens the discovery/connection sheet.
class ConnectionStatusBar extends StatefulWidget {
  const ConnectionStatusBar({
    super.key,
    required this.controller,
    required this.onTapOpenDiscovery,
  });

  final TvRemoteController controller;
  final VoidCallback onTapOpenDiscovery;

  @override
  State<ConnectionStatusBar> createState() => _ConnectionStatusBarState();
}

class _ConnectionStatusBarState extends State<ConnectionStatusBar> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.connectionState;
        final device = widget.controller.activeDevice;
        final isStandby =
            state == TvConnectionState.connected && !widget.controller.isPowerOn;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Live Activity Status Pill
            Semantics(
              button: true,
              label:
                  '${device != null ? device.name : 'LG webOS TV'}, ${_getStateSubtitle(state, device?.host)}',
              child: TactilePress(
                isPressed: _isPressed,
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.standard),
                  curve: AppMotion.curve,
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  decoration: BoxDecoration(
                    color: _isPressed ? c.surfaceElevated : c.surface,
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    border: Border.all(
                      color: _getStateBorderColor(c, state, isStandby),
                      width: 1.0,
                    ),
                  ),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(AppRadii.xl),
                    child: InkWell(
                      onTapDown: (_) => setState(() => _isPressed = true),
                      onTapUp: (_) => setState(() => _isPressed = false),
                      onTapCancel: () => setState(() => _isPressed = false),
                      onTap: () {
                        AppHaptics.selection();
                        widget.onTapOpenDiscovery();
                      },
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                      splashColor: c.accentTint,
                      highlightColor: Colors.transparent,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            _StatusIndicatorDot(
                              state: state,
                              isStandby: isStandby,
                            ),
                            const SizedBox(width: AppSpacing.md),

                            // TV Device Name & Live State Subtitle
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          device != null
                                              ? device.name
                                              : 'LG webOS TV',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: c.textPrimary,
                                            letterSpacing: -0.2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      if (isStandby) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: c.warningTint,
                                            borderRadius: BorderRadius.circular(
                                              AppRadii.pill,
                                            ),
                                          ),
                                          child: Text(
                                            'Standby',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                              color: c.warning,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _getStateSubtitle(state, device?.host),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: _getStateTextColor(
                                        c,
                                        state,
                                        isStandby,
                                      ),
                                      fontWeight: FontWeight.w500,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),

                            // Trailing Action Pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: state.isConnected
                                    ? c.successTint
                                    : c.accentTint,
                                borderRadius:
                                    BorderRadius.circular(AppRadii.pill),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    state.isConnected
                                        ? Icons.cast_connected_rounded
                                        : Icons.tv_rounded,
                                    size: 14,
                                    color: state.isConnected
                                        ? c.success
                                        : c.accent,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    state.isConnected ? 'Manage' : 'Connect',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: state.isConnected
                                          ? c.success
                                          : c.accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Inline Pairing Prompt Banner
            AnimatedSwitcher(
              duration: AppMotion.duration(context, AppMotion.standard),
              switchInCurve: AppMotion.curve,
              switchOutCurve: AppMotion.curve,
              child: state == TvConnectionState.pairingPromptNeeded
                  ? const _PairingPromptBanner(key: ValueKey('pairing'))
                  : const SizedBox.shrink(key: ValueKey('no-pairing')),
            ),

            // Inline Error Banner
            AnimatedSwitcher(
              duration: AppMotion.duration(context, AppMotion.standard),
              switchInCurve: AppMotion.curve,
              switchOutCurve: AppMotion.curve,
              child: state == TvConnectionState.error
                  ? _ErrorBanner(
                      key: const ValueKey('error'),
                      errorMessage:
                          widget.controller.errorMessage ?? 'Connection error',
                      onRetry: () {
                        if (device != null) {
                          widget.controller.connect(device);
                        } else {
                          widget.controller.startDiscovery();
                        }
                      },
                      onDismiss: widget.controller.clearError,
                    )
                  : const SizedBox.shrink(key: ValueKey('no-error')),
            ),
          ],
        );
      },
    );
  }

  Color _getStateBorderColor(
    IosCraftColors c,
    TvConnectionState state,
    bool isStandby,
  ) {
    if (isStandby) return c.warning.withValues(alpha: 0.35);
    switch (state) {
      case TvConnectionState.connected:
        return c.success.withValues(alpha: 0.35);
      case TvConnectionState.connecting:
      case TvConnectionState.discovering:
        return c.accent.withValues(alpha: 0.4);
      case TvConnectionState.pairingPromptNeeded:
        return c.warning.withValues(alpha: 0.55);
      case TvConnectionState.error:
        return c.danger.withValues(alpha: 0.55);
      case TvConnectionState.disconnected:
        return c.cardBorder;
    }
  }

  Color _getStateTextColor(
    IosCraftColors c,
    TvConnectionState state,
    bool isStandby,
  ) {
    if (isStandby) return c.warning;
    switch (state) {
      case TvConnectionState.connected:
        return c.success;
      case TvConnectionState.connecting:
      case TvConnectionState.discovering:
        return c.accent;
      case TvConnectionState.pairingPromptNeeded:
        return c.warning;
      case TvConnectionState.error:
        return c.danger;
      case TvConnectionState.disconnected:
        return c.textSecondary;
    }
  }

  String _getStateSubtitle(TvConnectionState state, String? host) {
    switch (state) {
      case TvConnectionState.connected:
        return host != null ? 'Connected ($host)' : 'Connected';
      case TvConnectionState.connecting:
        return 'Connecting to TV...';
      case TvConnectionState.discovering:
        return 'Scanning local network...';
      case TvConnectionState.pairingPromptNeeded:
        return 'Pairing prompt on TV screen';
      case TvConnectionState.error:
        return 'Connection Failed';
      case TvConnectionState.disconnected:
        return 'Not Connected • Tap to Connect';
    }
  }
}

class _StatusIndicatorDot extends StatelessWidget {
  const _StatusIndicatorDot({
    required this.state,
    required this.isStandby,
  });

  final TvConnectionState state;
  final bool isStandby;

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;
    final reduced = AppMotion.isReduced(context);

    if (state == TvConnectionState.discovering ||
        state == TvConnectionState.connecting) {
      if (reduced) {
        return Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.accentTint,
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.accent,
              ),
            ),
          ),
        );
      }
      return SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          strokeWidth: 2.0,
          valueColor: AlwaysStoppedAnimation<Color>(c.accent),
        ),
      );
    }

    final Color dotColor;
    final Color ringColor;

    if (isStandby) {
      dotColor = c.warning;
      ringColor = c.warningTint;
    } else {
      switch (state) {
        case TvConnectionState.connected:
          dotColor = c.success;
          ringColor = c.successTint;
          break;
        case TvConnectionState.pairingPromptNeeded:
          dotColor = c.warning;
          ringColor = c.warningTint;
          break;
        case TvConnectionState.error:
          dotColor = c.danger;
          ringColor = c.dangerTint;
          break;
        case TvConnectionState.disconnected:
        case TvConnectionState.discovering:
        case TvConnectionState.connecting:
          dotColor = c.textMuted;
          ringColor = c.control;
          break;
      }
    }

    return Container(
      width: 18,
      height: 18,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ringColor,
      ),
      child: Center(
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: dotColor,
          ),
        ),
      ),
    );
  }
}

class _PairingPromptBanner extends StatelessWidget {
  const _PairingPromptBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 10,
      ),
      decoration: BoxDecoration(
        color: c.warningTint,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: c.warning.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.tv_rounded, color: c.warning, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Please accept the pairing prompt displayed on your TV screen.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: c.isLight ? c.textPrimary : c.warning,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    super.key,
    required this.errorMessage,
    required this.onRetry,
    required this.onDismiss,
  });

  final String errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final c = context.craftColors;

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: c.dangerTint,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: c.danger.withValues(alpha: 0.45)),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, color: c.danger, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              errorMessage,
              style: TextStyle(
                fontSize: 12,
                color: c.textPrimary,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: c.danger,
              minimumSize: const Size(
                AppSpacing.minTouchTarget,
                AppSpacing.minTouchTarget,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10),
            ),
            child: const Text(
              'Retry',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          IconButton(
            constraints: const BoxConstraints(
              minWidth: AppSpacing.minTouchTarget,
              minHeight: AppSpacing.minTouchTarget,
            ),
            tooltip: 'Dismiss error',
            icon: Icon(Icons.close_rounded, color: c.textSecondary, size: 18),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}
