/// Enumeration of remote control keys and commands for LG webOS TV.
enum TvKey {
  // Navigation
  up('UP'),
  down('DOWN'),
  left('LEFT'),
  right('RIGHT'),
  enter('ENTER'),

  // Quick actions
  back('BACK'),
  home('HOME'),
  menu('MENU'),
  exit('EXIT'),
  info('INFO'),

  // Power
  power('POWER'),
  powerOff('POWER_OFF'),

  // Volume
  volumeUp('VOLUMEUP'),
  volumeDown('VOLUMEDOWN'),
  mute('MUTE'),

  // Channel
  channelUp('CHANNELUP'),
  channelDown('CHANNELDOWN'),

  // Media
  play('PLAY'),
  pause('PAUSE'),
  stop('STOP'),
  rewind('REWIND'),
  fastForward('FASTFORWARD'),

  // Numeric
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

  // Color keys
  red('RED'),
  green('GREEN'),
  yellow('YELLOW'),
  blue('BLUE'),

  // Extra
  input('INPUT'),
  aspectRatio('ASPECT_RATIO'),
  caption('CAPTION');

  const TvKey(this.code);

  /// The webOS command code string.
  final String code;
}

/// Directional movement enum for D-Pad.
enum TvDirection {
  up,
  down,
  left,
  right,
}
