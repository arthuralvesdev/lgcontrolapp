import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/client/mock_tv_client.dart';
import 'package:lg_remote_control/controllers/tv_remote_controller.dart';
import 'package:lg_remote_control/main.dart';
import 'package:lg_remote_control/models/connection_state.dart';
import 'package:lg_remote_control/models/tv_key.dart';
import 'package:lg_remote_control/ui/discovery_sheet.dart';
import 'package:lg_remote_control/ui/dpad_widget.dart';
import 'package:lg_remote_control/ui/text_input_dialog.dart';

void main() {
  late MockTvClient mockClient;
  late DefaultTvRemoteController controller;

  setUp(() {
    mockClient = MockTvClient();
    controller = DefaultTvRemoteController(client: mockClient);
  });

  tearDown(() {
    controller.dispose();
    mockClient.dispose();
  });

  testWidgets('Renders all remote control components cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    // Connection status bar
    expect(find.text('LG webOS TV'), findsOneWidget);
    expect(find.text('Not Connected • Tap to Connect'), findsOneWidget);

    // Power button
    expect(find.byIcon(Icons.power_settings_new_rounded), findsOneWidget);

    // Quick actions
    expect(find.text('BACK'), findsOneWidget);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('MENU'), findsOneWidget);
    expect(find.text('EXIT'), findsOneWidget);
    expect(find.text('INFO'), findsOneWidget);

    // D-Pad widget
    expect(find.byType(DpadWidget), findsOneWidget);
    expect(find.text('OK'), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.keyboard_arrow_right_rounded), findsOneWidget);

    // Text input button
    expect(find.text('KEYBOARD'), findsOneWidget);

    // Volume controls
    expect(find.text('VOLUME'), findsOneWidget);
    expect(find.text('VOL +'), findsOneWidget);
    expect(find.text('VOL -'), findsOneWidget);
    expect(find.text('MUTE'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);

    // Media controls
    expect(find.text('MEDIA PLAYBACK'), findsOneWidget);
    expect(find.byIcon(Icons.fast_rewind_rounded), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.byIcon(Icons.stop_rounded), findsOneWidget);
    expect(find.byIcon(Icons.fast_forward_rounded), findsOneWidget);
  });

  testWidgets('D-Pad directional and select clicks work and log keys',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    // Tap Up
    await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.up));

    // Tap Down
    await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.down));

    // Tap Left
    await tester.tap(find.byIcon(Icons.keyboard_arrow_left_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.left));

    // Tap Right
    await tester.tap(find.byIcon(Icons.keyboard_arrow_right_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.right));

    // Tap Center OK
    await tester.tap(find.text('OK'));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.enter));
  });

  testWidgets('Volume controls and mute toggle work reactively',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    final initialVol = controller.volume;

    // Tap Volume Up
    await tester.tap(find.text('VOL +'));
    await tester.pump();
    expect(controller.volume, equals(initialVol + 1));
    expect(mockClient.sentKeys, contains(TvKey.volumeUp));

    // Tap Volume Down
    await tester.tap(find.text('VOL -'));
    await tester.pump();
    expect(controller.volume, equals(initialVol));
    expect(mockClient.sentKeys, contains(TvKey.volumeDown));

    // Tap Mute
    await tester.tap(find.byTooltip('Mute Audio'));
    await tester.pump();
    expect(controller.isMuted, isTrue);
    expect(find.text('MUTED'), findsWidgets);
    expect(mockClient.sentKeys, contains(TvKey.mute));

    // Tap Muted to unmute
    await tester.tap(find.byTooltip('Unmute'));
    await tester.pump();
    expect(controller.isMuted, isFalse);
  });

  testWidgets('Quick actions trigger expected TV keys',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.text('BACK'));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.back));

    await tester.tap(find.text('HOME'));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.home));

    await tester.tap(find.text('MENU'));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.menu));

    await tester.tap(find.text('EXIT'));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.exit));

    await tester.tap(find.text('INFO'));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.info));
  });

  testWidgets('Media playback controls trigger play, pause, stop, rw, ff',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.play));

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.pause));

    await tester.tap(find.byIcon(Icons.stop_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.stop));

    await tester.tap(find.byIcon(Icons.fast_rewind_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.rewind));

    await tester.tap(find.byIcon(Icons.fast_forward_rounded));
    await tester.pump();
    expect(mockClient.sentKeys, contains(TvKey.fastForward));
  });

  testWidgets('Text input button opens keyboard bottom sheet and sends text',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    // Tap KEYBOARD button
    await tester.tap(find.text('KEYBOARD'));
    await tester.pumpAndSettle();

    // Verify bottom sheet is open
    expect(find.byType(TvKeyboardBottomSheet), findsOneWidget);
    expect(find.text('Send Text to TV'), findsOneWidget);

    // Enter text in the text field
    await tester.enterText(find.byType(TextField), 'House of the Dragon');
    await tester.pump();

    // Tap Send
    await tester.tap(find.text('Send to TV'));
    await tester.pump();

    expect(mockClient.sentTexts, contains('House of the Dragon'));
  });

  testWidgets('Connection status banner and Discovery sheet flow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    // Tap Connect button / Status bar to open discovery sheet
    await tester.tap(find.text('Connect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(DiscoverySheet), findsOneWidget);
    expect(find.text('Connect to LG TV'), findsOneWidget);
    expect(find.text('DISCOVERED ON NETWORK'), findsOneWidget);
    expect(find.text('MANUAL IP CONNECTION'), findsOneWidget);

    // Test Manual IP input validation
    await tester.enterText(
        find.widgetWithText(TextFormField, 'e.g. 192.168.1.100'),
        '192.168.1.99');
    await tester.tap(find.text('Connect Manually'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // After connecting, device should be set
    expect(controller.activeDevice?.host, equals('192.168.1.99'));
  });

  testWidgets('Reflects pairing prompt needed state with banner',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    // Set pairing state
    mockClient.setMockState(TvConnectionState.pairingPromptNeeded);
    await tester.pumpAndSettle();

    expect(
        find.text(
            'Please accept the pairing prompt displayed on your TV screen.'),
        findsOneWidget);
  });

  testWidgets('Reflects error state with error banner and retry option',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(LgRemoteApp(controller: controller));
    await tester.pumpAndSettle();

    // Trigger an error
    mockClient.setMockState(TvConnectionState.error);
    await tester.pumpAndSettle();

    expect(find.text('Connection Failed'), findsOneWidget);
  });
}
