/// Constants for LG webOS TV communication protocol.
class WebOsConstants {
  WebOsConstants._();

  /// Default insecure WebSocket port for legacy webOS TVs.
  static const int defaultWsPort = 3000;

  /// Default secure WebSocket port for webOS 6.x.
  static const int defaultWssPort = 3001;

  /// Default UPnP / SSDP multicast port.
  static const int ssdpPort = 1900;

  /// SSDP multicast group IPv4 address.
  static const String ssdpMulticastAddress = '239.255.255.250';

  /// webOS second screen SSDP search target (ST).
  static const String ssdpSearchTarget =
      'urn:lge-com:service:webos-second-screen:1';

  /// Standard Wake-on-LAN UDP port.
  static const int wolPort = 9;

  /// Standard request timeout for general SSAP requests.
  static const Duration defaultRequestTimeout = Duration(seconds: 15);

  /// Extended timeout for the initial pairing handshake (allows user to click on TV).
  static const Duration pairingTimeout = Duration(seconds: 90);

  /// Heartbeat interval for idle connections.
  static const Duration heartbeatInterval = Duration(seconds: 25);

  // --- SSAP URIs ---

  // Input & Pointer
  static const String uriGetPointerInputSocket =
      'ssap://com.webos.service.networkinput/getPointerInputSocket';

  // Audio
  static const String uriGetVolume = 'ssap://audio/getVolume';
  static const String uriSetVolume = 'ssap://audio/setVolume';
  static const String uriVolumeUp = 'ssap://audio/volumeUp';
  static const String uriVolumeDown = 'ssap://audio/volumeDown';
  static const String uriSetMute = 'ssap://audio/setMute';

  // Application Management
  static const String uriListLaunchPoints =
      'ssap://com.webos.applicationManager/listLaunchPoints';
  static const String uriGetForegroundAppInfo =
      'ssap://com.webos.applicationManager/getForegroundAppInfo';
  static const String uriLaunchApp = 'ssap://system.launcher/launch';
  static const String uriCloseApp = 'ssap://system.launcher/close';
  static const String uriOpenApp = 'ssap://system.launcher/open';

  // External Inputs
  static const String uriGetExternalInputList =
      'ssap://tv/getExternalInputList';
  static const String uriSwitchInput = 'ssap://tv/switchInput';

  // Media Controls
  static const String uriMediaPlay = 'ssap://media.controls/play';
  static const String uriMediaPause = 'ssap://media.controls/pause';
  static const String uriMediaStop = 'ssap://media.controls/stop';
  static const String uriMediaRewind = 'ssap://media.controls/rewind';
  static const String uriMediaFastForward = 'ssap://media.controls/fastForward';

  // Virtual Keyboard / IME
  static const String uriImeInsertText =
      'ssap://com.webos.service.ime/insertText';
  static const String uriImeSendEnterKey =
      'ssap://com.webos.service.ime/sendEnterKey';
  static const String uriImeDeleteCharacters =
      'ssap://com.webos.service.ime/deleteCharacters';

  // Power & System
  static const String uriTurnOff = 'ssap://system/turnOff';
  static const String uriTurnOffFallback =
      'ssap://com.webos.service.tvpower/power/turnOff';
  static const String uriGetPowerState =
      'ssap://com.webos.service.tvpower/power/getPowerState';
  static const String uriGetSystemInfo = 'ssap://system/getSystemInfo';
  static const String uriGetSystemSettings =
      'ssap://settings/getSystemSettings';
  static const String uriSetSystemSettings =
      'ssap://settings/setSystemSettings';

  /// Standard developer-signed manifest for LG webOS TV handshake.
  /// Matches the canonical manifest documented in webOS specification.
  static Map<String, dynamic> createRegistrationPayload({
    String? clientKey,
    bool forcePairing = false,
  }) {
    return {
      'forcePairing': forcePairing,
      'pairingType': 'PROMPT',
      if (clientKey != null && clientKey.isNotEmpty) 'client-key': clientKey,
      'manifest': {
        'manifestVersion': 1,
        'appVersion': '1.1',
        'permissions': [
          'LAUNCH',
          'CONTROL_AUDIO',
          'CONTROL_INPUT_MEDIA_PLAYBACK',
          'CONTROL_INPUT_TV',
          'CONTROL_POWER',
          'READ_APP_STATUS',
          'READ_CURRENT_CHANNEL',
          'READ_INPUT_DEVICE_LIST',
          'READ_RUNNING_APPS',
          'READ_POWER_STATE',
          'READ_TV_CHANNEL_LIST',
          'READ_STORAGE_DEVICE_LIST',
          'READ_SETTINGS',
          'READ_NETWORK_STATE',
          'READ_COUNTRY_INFO',
          'READ_TV_PROGRAM_INFO',
          'READ_RECORDING_STATE',
          'READ_RECORDING_LIST',
          'READ_RECORDING_SCHEDULE',
          'READ_TV_CURRENT_TIME',
          'READ_TV_CONTENT_STATE',
        ],
        'signatures': [
          {
            'signatureVersion': 1,
            'signature':
                'eyJhbGdvcml0aG0iOiJSU0EtU0hBMjU2Iiwia2V5SWQiOiJ0ZXN0LXNpZ25pbmctY2VydCIsInNpZ25hdHVyZVZlcnNpb24iOjF9.hrVRgjCwXVvE2OOSpDZ58hR+59aFNwYDyjQgKk3auukd7pcegmE2CzPCa0bJ0ZsRAcKkCTJrWo5iDzNhMBWRyaMOv5zWSrthlf7G128qvIlpMT0YNY+n/FaOHE73uLrS/g7swl3/qH/BGFG2Hu4RlL48eb3lLKqTt2xKHdCs6Cd4RMfJPYnzgvI4BNrFUKsjkcu+WD4OO2A27Pq1n50cMchmcaXadJhGrOqH5YmHdOCj5NSHzJYrsW0HPlpuAx/ECMeIZYDh6RMqaFM2DXzdKX9NmmyqzJ3o/0lkk/N97gfVRLW5hA29yeAwaCViZNCP8iC9aO0q9fQojoa7NQnAtw==',
          }
        ],
        'signed': {
          'appId': 'com.lge.test',
          'created': '20140509',
          'localizedAppNames': {
            '': 'LG Remote App',
            'ko-KR': '리모컨 앱',
            'zxx-XX': 'ЛГ Rэmоtэ AПП',
          },
          'localizedVendorNames': {'': 'LG Electronics'},
          'permissions': [
            'TEST_SECURE',
            'CONTROL_INPUT_TEXT',
            'CONTROL_MOUSE_AND_KEYBOARD',
            'READ_INSTALLED_APPS',
            'READ_LGE_SDX',
            'READ_NOTIFICATIONS',
            'SEARCH',
            'WRITE_SETTINGS',
            'WRITE_NOTIFICATION_ALERT',
            'CONTROL_POWER',
            'READ_CURRENT_CHANNEL',
            'READ_RUNNING_APPS',
            'READ_UPDATE_INFO',
            'UPDATE_FROM_REMOTE_APP',
            'READ_LGE_TV_INPUT_EVENTS',
            'READ_TV_CURRENT_TIME',
          ],
          'serial': '2f930e2d2cfe083771f68e4fe7bb07',
          'vendorId': 'com.lge',
        },
      },
    };
  }
}
