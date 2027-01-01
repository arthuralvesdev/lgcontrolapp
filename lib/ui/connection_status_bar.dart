import 'package:flutter/material.dart';
import '../controllers/tv_remote_controller.dart';
import '../models/connection_state.dart';
import '../theme/app_theme.dart';

/// Connection status banner and header bar showing current TV connection state:
/// Disconnected, Discovering, Connecting, Pairing Prompt Needed, Connected, Error.
/// Tapping the bar opens discovery/connection options.
class ConnectionStatusBar extends StatelessWidget {
  const ConnectionStatusBar({
    super.key,
    required this.controller,
    required this.onTapOpenDiscovery,
  });

  final TvRemoteController controller;
  final VoidCallback onTapOpenDiscovery;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.connectionState;
        final device = controller.activeDevice;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Main Top Bar Card
            InkWell(
              onTap: onTapOpenDiscovery,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.cardSurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _getStateBorderColor(state),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    // Status glowing indicator
                    _StatusIndicatorDot(state: state),
                    const SizedBox(width: 12),

                    // TV Device Name & State Text
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device != null ? device.name : 'LG webOS TV',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                              letterSpacing: 0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _getStateSubtitle(state, device?.host),
                            style: TextStyle(
                              fontSize: 12,
                              color: _getStateTextColor(state),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),

                    // Trailing Action Icon / Chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.buttonSurface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.buttonBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            state.isConnected
                                ? Icons.cast_connected_rounded
                                : Icons.tv_rounded,
                            size: 16,
                            color: state.isConnected
                                ? AppColors.statusConnected
                                : AppColors.iconSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            state.isConnected ? 'Manage' : 'Connect',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: state.isConnected
                                  ? AppColors.statusConnected
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Persistent Warning Banner if Pairing Prompt is Needed
            if (state == TvConnectionState.pairingPromptNeeded)
              _PairingPromptBanner(device: device),

            // Persistent Error Banner if Error occurred
            if (state == TvConnectionState.error)
              _ErrorBanner(
                errorMessage: controller.errorMessage ?? 'Connection error',
                onRetry: () {
                  if (device != null) {
                    controller.connect(device);
                  } else {
                    controller.startDiscovery();
                  }
                },
                onDismiss: controller.clearError,
              ),
          ],
        );
      },
    );
  }

  Color _getStateBorderColor(TvConnectionState state) {
    switch (state) {
      case TvConnectionState.connected:
        return AppColors.statusConnected.withValues(alpha: 0.4);
      case TvConnectionState.connecting:
      case TvConnectionState.discovering:
        return AppColors.statusConnecting.withValues(alpha: 0.5);
      case TvConnectionState.pairingPromptNeeded:
        return AppColors.statusPairing;
      case TvConnectionState.error:
        return AppColors.statusError.withValues(alpha: 0.6);
      case TvConnectionState.disconnected:
        return AppColors.buttonBorder;
    }
  }

  Color _getStateTextColor(TvConnectionState state) {
    switch (state) {
      case TvConnectionState.connected:
        return AppColors.statusConnected;
      case TvConnectionState.connecting:
      case TvConnectionState.discovering:
        return AppColors.statusConnecting;
      case TvConnectionState.pairingPromptNeeded:
        return AppColors.statusPairing;
      case TvConnectionState.error:
        return AppColors.statusError;
      case TvConnectionState.disconnected:
        return AppColors.textMuted;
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
  const _StatusIndicatorDot({required this.state});

  final TvConnectionState state;

  @override
  Widget build(BuildContext context) {
    if (state == TvConnectionState.discovering ||
        state == TvConnectionState.connecting) {
      return const SizedBox(
        width: 14,
        height: 14,
        child: CircularProgressIndicator(
          strokeWidth: 2.2,
          valueColor: AlwaysStoppedAnimation<Color>(AppColors.statusConnecting),
        ),
      );
    }

    Color color;
    Color glowColor;

    switch (state) {
      case TvConnectionState.connected:
        color = AppColors.statusConnected;
        glowColor = AppColors.statusConnectedGlow;
        break;
      case TvConnectionState.pairingPromptNeeded:
        color = AppColors.statusPairing;
        glowColor = AppColors.statusPairing.withValues(alpha: 0.4);
        break;
      case TvConnectionState.error:
        color = AppColors.statusError;
        glowColor = AppColors.statusError.withValues(alpha: 0.4);
        break;
      case TvConnectionState.disconnected:
      default:
        color = AppColors.statusDisconnected;
        glowColor = Colors.transparent;
        break;
    }

    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
        boxShadow: [
          if (glowColor != Colors.transparent)
            BoxShadow(
              color: glowColor,
              blurRadius: 8,
              spreadRadius: 2,
            ),
        ],
      ),
    );
  }
}

class _PairingPromptBanner extends StatelessWidget {
  const _PairingPromptBanner({this.device});

  final dynamic device;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.statusPairing.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.statusPairing),
      ),
      child: const Row(
        children: [
          Icon(Icons.tv_rounded, color: AppColors.statusPairing, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Please accept the pairing prompt displayed on your TV screen.',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.statusPairing,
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
    required this.errorMessage,
    required this.onRetry,
    required this.onDismiss,
  });

  final String errorMessage;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.statusError.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.statusError.withValues(alpha: 0.8)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.statusError, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              errorMessage,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.statusError,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text('Retry'),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded,
                color: AppColors.textMuted, size: 18),
            onPressed: onDismiss,
          ),
        ],
      ),
    );
  }
}
