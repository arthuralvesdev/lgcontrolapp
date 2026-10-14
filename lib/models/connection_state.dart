/// Represents the connection state of the TV remote to a TV device.
enum TvConnectionState {
  /// Remote is not connected to any TV.
  disconnected,

  /// Scanning the local network for available TVs.
  discovering,

  /// Connecting to a target TV.
  connecting,

  /// A pairing prompt has been sent; waiting for user to accept on TV screen.
  pairingPromptNeeded,

  /// Successfully connected and authenticated with the TV.
  connected,

  /// An error occurred during connection or communication.
  error,
}

extension TvConnectionStateX on TvConnectionState {
  /// User-friendly display label.
  String get label {
    switch (this) {
      case TvConnectionState.disconnected:
        return 'Disconnected';
      case TvConnectionState.discovering:
        return 'Discovering TVs...';
      case TvConnectionState.connecting:
        return 'Connecting...';
      case TvConnectionState.pairingPromptNeeded:
        return 'Pairing Prompt Needed';
      case TvConnectionState.connected:
        return 'Connected';
      case TvConnectionState.error:
        return 'Connection Error';
    }
  }

  /// Detailed description for accessibility and banner messages.
  String get description {
    switch (this) {
      case TvConnectionState.disconnected:
        return 'Tap to scan and connect to an LG webOS TV on your Wi-Fi.';
      case TvConnectionState.discovering:
        return 'Searching your local network for compatible TVs...';
      case TvConnectionState.connecting:
        return 'Establishing secure connection to TV...';
      case TvConnectionState.pairingPromptNeeded:
        return 'Please confirm the pairing prompt on your TV screen.';
      case TvConnectionState.connected:
        return 'Ready to control your TV.';
      case TvConnectionState.error:
        return 'Failed to communicate with TV. Check network connection.';
    }
  }

  bool get isConnected => this == TvConnectionState.connected;
  bool get isConnecting => this == TvConnectionState.connecting;
  bool get isDiscovering => this == TvConnectionState.discovering;
  bool get isPairing => this == TvConnectionState.pairingPromptNeeded;
  bool get isError => this == TvConnectionState.error;
  bool get isDisconnected => this == TvConnectionState.disconnected;
}
