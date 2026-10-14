/// Remote control buttons supported by the LG webOS Pointer Input Socket.
///
/// Corresponds to the button names transmitted over the secondary
/// input WebSocket using the format: `type:button\nname:<webosName>\n\n`.
enum RemoteButton {
  // Navigation / D-Pad
  up('UP'),
  down('DOWN'),
  left('LEFT'),
  right('RIGHT'),
  enter('ENTER'),
  back('BACK'),
  home('HOME'),
  menu('MENU'),
  exit('EXIT'),

  // Color Buttons
  red('RED'),
  green('GREEN'),
  yellow('YELLOW'),
  blue('BLUE'),

  // Numeric Keypad
  num0('0'),
  num1('1'),
  num2('2'),
  num3('3'),
  num4('4'),
  num5('5'),
  num6('6'),
  num7('7'),
  num8('8'),
  num9('9'),

  // Audio / Channels
  volumeUp('VOLUMEUP'),
  volumeDown('VOLUMEDOWN'),
  mute('MUTE'),
  channelUp('CHANNELUP'),
  channelDown('CHANNELDOWN'),

  // Media Playback
  play('PLAY'),
  pause('PAUSE'),
  stop('STOP'),
  rewind('REWIND'),
  fastForward('FASTFORWARD'),

  // System / Display
  power('POWER'),
  info('INFO'),
  aspect('ASPECT'),
  cc('CC');

  /// The exact command string expected by the webOS pointer input socket.
  final String webosName;

  const RemoteButton(this.webosName);

  /// Resolves a [RemoteButton] from its webOS button name string (case-insensitive).
  static RemoteButton? fromWebosName(String name) {
    final upper = name.toUpperCase();
    for (final btn in RemoteButton.values) {
      if (btn.webosName == upper) {
        return btn;
      }
    }
    return null;
  }

  /// Returns the wire message formatted for the pointer WebSocket.
  String get wireCommand => 'type:button\nname:$webosName\n\n';
}
