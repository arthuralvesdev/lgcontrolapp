/// Connection lifecycle states for TV communication.
enum TvConnectionState {
  /// No active connection to the TV.
  disconnected,

  /// In the process of establishing TLS socket or initiating handshake.
  connecting,

  /// Registration handshake initiated; TV is displaying an on-screen prompt
  /// asking the user to accept the connection.
  pairingPrompt,

  /// Authenticated and ready to transmit SSAP and pointer commands.
  connected,

  /// An error occurred during connection, pairing, or transport.
  error;

  /// Whether the client is currently in an authenticated and ready state.
  bool get isConnected => this == TvConnectionState.connected;

  /// Whether a connection attempt is in progress.
  bool get isConnecting =>
      this == TvConnectionState.connecting ||
      this == TvConnectionState.pairingPrompt;

  /// Whether the user needs to interact with the physical TV screen.
  bool get isPairingPrompt => this == TvConnectionState.pairingPrompt;
}
