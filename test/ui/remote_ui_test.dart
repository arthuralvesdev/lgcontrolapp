import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/client/mock_tv_client.dart';
import 'package:lg_remote_control/controllers/tv_remote_controller.dart';
import 'package:lg_remote_control/models/connection_state.dart';
import 'package:lg_remote_control/models/tv_device.dart';
import 'package:lg_remote_control/models/tv_key.dart';
import 'package:lg_remote_control/theme/app_theme.dart';
import 'package:lg_remote_control/ui/connection_status_bar.dart';
import 'package:lg_remote_control/ui/discovery_sheet.dart';
import 'package:lg_remote_control/ui/dpad_widget.dart';
import 'package:lg_remote_control/ui/quick_actions.dart';
import 'package:lg_remote_control/ui/remote_screen.dart';
import 'package:lg_remote_control/ui/volume_controls.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Widget wrapWithTheme(Widget child) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: child),
      ),
    );
  }

  group('D-Pad Widget Rendering & Tap Event Tests', () {
    testWidgets('Renders all directional arrows and center OK button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          const DpadWidget(size: 250),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DpadWidget), findsOneWidget);
      expect(find.text('OK'), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_up_rounded), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_left_rounded), findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_right_rounded), findsOneWidget);
    });

    testWidgets('Tapping directional arrows and OK button fires callbacks',
        (WidgetTester tester) async {
      var upPressed = false;
      var downPressed = false;
      var leftPressed = false;
      var rightPressed = false;
      var okPressed = false;
      TvDirection? lastDirection;

      await tester.pumpWidget(
        wrapWithTheme(
          DpadWidget(
            size: 250,
            onUp: () => upPressed = true,
            onDown: () => downPressed = true,
            onLeft: () => leftPressed = true,
            onRight: () => rightPressed = true,
            onSelect: () => okPressed = true,
            onDirection: (d) => lastDirection = d,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Up
      await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
      await tester.pump();
      expect(upPressed, isTrue);
      expect(lastDirection, equals(TvDirection.up));

      // Tap Down
      await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
      await tester.pump();
      expect(downPressed, isTrue);
      expect(lastDirection, equals(TvDirection.down));

      // Tap Left
      await tester.tap(find.byIcon(Icons.keyboard_arrow_left_rounded));
      await tester.pump();
      expect(leftPressed, isTrue);
      expect(lastDirection, equals(TvDirection.left));

      // Tap Right
      await tester.tap(find.byIcon(Icons.keyboard_arrow_right_rounded));
      await tester.pump();
      expect(rightPressed, isTrue);
      expect(lastDirection, equals(TvDirection.right));

      // Tap Center OK
      await tester.tap(find.text('OK'));
      await tester.pump();
      expect(okPressed, isTrue);
    });

    testWidgets('D-Pad when disabled does not trigger tap callbacks',
        (WidgetTester tester) async {
      var tapCount = 0;

      await tester.pumpWidget(
        wrapWithTheme(
          DpadWidget(
            enabled: false,
            onUp: () => tapCount++,
            onSelect: () => tapCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.keyboard_arrow_up_rounded));
      await tester.tap(find.text('OK'));
      await tester.pump();

      expect(tapCount, equals(0));
    });
  });

  group('Connection State Banner Transition Tests', () {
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

    testWidgets(
        'Transitions across disconnected, discovering, connecting, prompt, connected',
        (WidgetTester tester) async {
      var discoveryOpened = false;

      await tester.pumpWidget(
        wrapWithTheme(
          ConnectionStatusBar(
            controller: controller,
            onTapOpenDiscovery: () => discoveryOpened = true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initial State: Disconnected
      expect(find.text('Not Connected • Tap to Connect'), findsOneWidget);

      // Tap to open discovery
      await tester.tap(find.byType(ConnectionStatusBar));
      await tester.pump();
      expect(discoveryOpened, isTrue);

      // 2. State transition: Discovering
      mockClient.setMockState(TvConnectionState.discovering);
      await tester.pump();
      expect(find.text('Scanning local network...'), findsOneWidget);

      // 3. State transition: Connecting
      mockClient.setMockState(TvConnectionState.connecting);
      await tester.pump();
      expect(find.text('Connecting to TV...'), findsOneWidget);

      // 4. State transition: Pairing prompt needed
      mockClient.setMockState(TvConnectionState.pairingPromptNeeded);
      await tester.pump();
      expect(find.text('Pairing prompt on TV screen'), findsOneWidget);
      expect(
        find.text(
            'Please accept the pairing prompt displayed on your TV screen.'),
        findsOneWidget,
      );

      // 5. State transition: Connected
      mockClient.setMockState(TvConnectionState.connected);
      await tester.pump();
      expect(find.text('Connected'), findsOneWidget);

      // 6. State transition: Error
      mockClient.setMockState(TvConnectionState.error);
      await tester.pump();
      expect(find.text('Connection Failed'), findsOneWidget);
    });

    testWidgets('Displays active TV device name and model when available',
        (WidgetTester tester) async {
      await controller.connect(
        const TvDevice(
          id: 'tv_1',
          name: 'Living Room OLED',
          host: '192.168.1.19',
          modelName: 'OLED48C1PSA',
        ),
      );
      mockClient.setMockState(TvConnectionState.connected);
      await tester.pump();

      await tester.pumpWidget(
        wrapWithTheme(
          ConnectionStatusBar(
            controller: controller,
            onTapOpenDiscovery: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Living Room OLED'), findsOneWidget);
      expect(find.text('Connected (192.168.1.19)'), findsOneWidget);
    });
  });

  group('Volume & Quick Actions Widget Tests', () {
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

    testWidgets(
        'VolumeControlsWidget renders and reacts to VOL +, VOL -, and MUTE',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          VolumeControlsWidget(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('VOLUME'), findsOneWidget);
      expect(find.text('VOL +'), findsOneWidget);
      expect(find.text('VOL -'), findsOneWidget);
      expect(find.text('MUTE'), findsOneWidget);
      expect(find.byType(Slider), findsOneWidget);

      final initialVol = controller.volume;

      // Tap VOL +
      await tester.tap(find.text('VOL +'));
      await tester.pump();
      expect(controller.volume, equals(initialVol + 1));
      expect(mockClient.sentKeys, contains(TvKey.volumeUp));

      // Tap VOL -
      await tester.tap(find.text('VOL -'));
      await tester.pump();
      expect(controller.volume, equals(initialVol));
      expect(mockClient.sentKeys, contains(TvKey.volumeDown));

      // Tap MUTE
      expect(controller.isMuted, isFalse);
      await tester.tap(find.text('MUTE'));
      await tester.pump();
      expect(controller.isMuted, isTrue);
      expect(mockClient.sentKeys, contains(TvKey.mute));

      // Unmute by tapping Unmute tooltip button
      await tester.tap(find.byTooltip('Unmute'));
      await tester.pump();
      expect(controller.isMuted, isFalse);
    });

    testWidgets(
        'QuickActionsWidget renders BACK, HOME, MENU, EXIT, INFO and triggers controller',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        wrapWithTheme(
          QuickActionsWidget(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('BACK'), findsOneWidget);
      expect(find.text('HOME'), findsOneWidget);
      expect(find.text('MENU'), findsOneWidget);
      expect(find.text('EXIT'), findsOneWidget);
      expect(find.text('INFO'), findsOneWidget);

      // Tap BACK
      await tester.tap(find.text('BACK'));
      await tester.pump();
      expect(mockClient.sentKeys, contains(TvKey.back));

      // Tap HOME
      await tester.tap(find.text('HOME'));
      await tester.pump();
      expect(mockClient.sentKeys, contains(TvKey.home));

      // Tap MENU
      await tester.tap(find.text('MENU'));
      await tester.pump();
      expect(mockClient.sentKeys, contains(TvKey.menu));

      // Tap EXIT
      await tester.tap(find.text('EXIT'));
      await tester.pump();
      expect(mockClient.sentKeys, contains(TvKey.exit));

      // Tap INFO
      await tester.tap(find.text('INFO'));
      await tester.pump();
      expect(mockClient.sentKeys, contains(TvKey.info));
    });

    testWidgets(
        'Full RemoteScreen renders top-to-bottom remote control interface',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: RemoteScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      // Top bar
      expect(find.byType(ConnectionStatusBar), findsOneWidget);

      // D-Pad
      expect(find.byType(DpadWidget), findsOneWidget);

      // Quick actions
      expect(find.byType(QuickActionsWidget), findsOneWidget);

      // Volume controls
      expect(find.byType(VolumeControlsWidget), findsOneWidget);
    });

    testWidgets('Color quick buttons dispatch Red, Green, Yellow, Blue keys',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: RemoteScreen(controller: controller),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Red Key'));
      await tester.tap(find.byTooltip('Green Key'));
      await tester.tap(find.byTooltip('Yellow Key'));
      await tester.tap(find.byTooltip('Blue Key'));
      await tester.pump();

      expect(
        mockClient.sentKeys,
        containsAllInOrder([
          TvKey.red,
          TvKey.green,
          TvKey.yellow,
          TvKey.blue,
        ]),
      );
    });
  });

  group('DiscoverySheet Validation & Error Feedback Widget Tests', () {
    testWidgets('Rejects invalid IPv4 octets and non-IPv4 input',
        (WidgetTester tester) async {
      final mockClient = MockTvClient();
      final controller = DefaultTvRemoteController(client: mockClient);
      addTearDown(() {
        controller.dispose();
        mockClient.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: DiscoverySheet(controller: controller),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final ipField = find.widgetWithText(TextFormField, 'e.g. 192.168.1.100');
      final connectBtn = find.text('Connect Manually');

      // Out-of-range octets
      await tester.enterText(ipField, '999.999.999.999');
      await tester.ensureVisible(connectBtn);
      await tester.tap(connectBtn);
      await tester.pump();

      expect(find.text('Enter valid IPv4 (e.g. 192.168.1.50)'), findsOneWidget);
      expect(controller.activeDevice, isNull);

      // Non-numeric dotted string
      await tester.enterText(ipField, 'a.b.c.d');
      await tester.tap(connectBtn);
      await tester.pump();

      expect(find.text('Enter valid IPv4 (e.g. 192.168.1.50)'), findsOneWidget);
      expect(controller.activeDevice, isNull);
    });

    testWidgets(
        'Stays open and displays error feedback when manual connection fails',
        (WidgetTester tester) async {
      final failingClient = _FailingConnectMockTvClient();
      final controller = DefaultTvRemoteController(client: failingClient);
      addTearDown(() {
        controller.dispose();
        failingClient.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () =>
                    DiscoverySheet.show(context, controller: controller),
                child: const Text('Open Sheet'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(DiscoverySheet), findsOneWidget);

      final ipField = find.widgetWithText(TextFormField, 'e.g. 192.168.1.100');
      final connectBtn = find.text('Connect Manually');

      await tester.enterText(ipField, '192.168.1.77');
      await tester.ensureVisible(connectBtn);
      await tester.tap(connectBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Sheet should remain visible with error feedback instead of dismissing
      expect(find.byType(DiscoverySheet), findsOneWidget);
      expect(find.textContaining('Connection failed'), findsOneWidget);
    });
  });
}

class _FailingConnectMockTvClient extends MockTvClient {
  @override
  Future<void> connect(TvDevice device) async {
    setMockState(TvConnectionState.error);
    throw Exception('TV refused connection');
  }
}
