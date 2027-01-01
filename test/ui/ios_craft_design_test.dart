import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/client/mock_tv_client.dart';
import 'package:lg_remote_control/controllers/tv_remote_controller.dart';
import 'package:lg_remote_control/main.dart';
import 'package:lg_remote_control/models/connection_state.dart';
import 'package:lg_remote_control/theme/app_motion.dart';
import 'package:lg_remote_control/theme/app_theme.dart';
import 'package:lg_remote_control/ui/connection_status_bar.dart';
import 'package:lg_remote_control/ui/discovery_sheet.dart';
import 'package:lg_remote_control/ui/power_button.dart';
import 'package:lg_remote_control/ui/text_input_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('iOS Craft Theme Tokens (Light, Dark, Dark OLED)', () {
    test('defines exact Apple HIG canvas and surface tokens for all 3 modes', () {
      final light = AppTheme.lightTheme.extension<IosCraftColors>()!;
      final dark = AppTheme.darkTheme.extension<IosCraftColors>()!;
      final oled = AppTheme.darkOledTheme.extension<IosCraftColors>()!;

      expect(light.canvas, equals(const Color(0xFFF2F2F7)));
      expect(light.surface, equals(const Color(0xFFFFFFFF)));

      expect(dark.canvas, equals(const Color(0xFF0E0E10)));
      expect(dark.surface, equals(const Color(0xFF1C1C1E)));

      expect(oled.canvas, equals(const Color(0xFF000000)));
      expect(oled.surface, equals(const Color(0xFF141416)));
    });

    testWidgets('LgRemoteApp cycles Dark -> OLED -> Light -> Dark live',
        (WidgetTester tester) async {
      final client = MockTvClient();
      final controller = DefaultTvRemoteController(client: client);
      addTearDown(() {
        controller.dispose();
        client.dispose();
      });

      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(LgRemoteApp(controller: controller));
      await tester.pumpAndSettle();

      Scaffold scaffold() => tester.widget<Scaffold>(find.byType(Scaffold));

      // Default: iOS Dark
      expect(scaffold().backgroundColor, equals(const Color(0xFF0E0E10)));

      // Switch to iOS Dark OLED
      await tester.tap(find.byTooltip('Appearance: Dark (tap to switch)'));
      await tester.pumpAndSettle();
      expect(scaffold().backgroundColor, equals(const Color(0xFF000000)));

      // Switch to iOS Light
      await tester.tap(find.byTooltip('Appearance: OLED (tap to switch)'));
      await tester.pumpAndSettle();
      expect(scaffold().backgroundColor, equals(const Color(0xFFF2F2F7)));

      // Cycle back to iOS Dark
      await tester.tap(find.byTooltip('Appearance: Light (tap to switch)'));
      await tester.pumpAndSettle();
      expect(scaffold().backgroundColor, equals(const Color(0xFF0E0E10)));
    });
  });

  group('Emil Kowalski Motion & Reduced Motion Compliance', () {
    test('all motion durations remain strictly under 300ms', () {
      expect(AppMotion.fast.inMilliseconds, lessThan(300));
      expect(AppMotion.standard.inMilliseconds, lessThan(300));
      expect(AppMotion.emphasis.inMilliseconds, lessThan(300));
    });

    testWidgets('TactilePress scales on press and snaps cleanly when reduced motion is enabled',
        (WidgetTester tester) async {
      // Normal motion
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: false),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: TactilePress(
              isPressed: true,
              child: SizedBox(width: 48, height: 48),
            ),
          ),
        ),
      );

      final normalScale =
          tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(normalScale.scale, equals(AppMotion.pressedScale));
      expect(normalScale.duration, equals(AppMotion.fast));

      // Reduced motion enabled
      await tester.pumpWidget(
        const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: TactilePress(
              isPressed: true,
              child: SizedBox(width: 48, height: 48),
            ),
          ),
        ),
      );

      final reducedScale =
          tester.widget<AnimatedScale>(find.byType(AnimatedScale));
      expect(reducedScale.scale, equals(1.0));
      expect(reducedScale.duration, equals(Duration.zero));
    });

    testWidgets(
        'ConnectionStatusBar omits animated spinner when reduced motion is active',
        (WidgetTester tester) async {
      final client = MockTvClient(initialState: TvConnectionState.connecting);
      final controller = DefaultTvRemoteController(client: client);
      addTearDown(() {
        controller.dispose();
        client.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: ConnectionStatusBar(
                controller: controller,
                onTapOpenDiscovery: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Connecting to TV...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('Touch Targets (>= 44x44) & Inline Feedback', () {
    testWidgets('Color keys, PowerButton, and appearance toggle meet >= 44x44 HIG minimum',
        (WidgetTester tester) async {
      final client = MockTvClient();
      final controller = DefaultTvRemoteController(client: client);
      addTearDown(() {
        controller.dispose();
        client.dispose();
      });

      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(LgRemoteApp(controller: controller));
      await tester.pumpAndSettle();

      for (final tooltip in const [
        'Red Key',
        'Green Key',
        'Yellow Key',
        'Blue Key',
        'Appearance: Dark (tap to switch)',
      ]) {
        final size = tester.getSize(find.byTooltip(tooltip));
        expect(size.width, greaterThanOrEqualTo(44.0), reason: tooltip);
        expect(size.height, greaterThanOrEqualTo(44.0), reason: tooltip);
      }

      final powerSize = tester.getSize(find.byType(PowerButton));
      expect(powerSize.width, greaterThanOrEqualTo(44.0));
      expect(powerSize.height, greaterThanOrEqualTo(44.0));
    });

    testWidgets(
        'TvKeyboardBottomSheet shows calm inline confirmation without SnackBar spam',
        (WidgetTester tester) async {
      final client = MockTvClient();
      final controller = DefaultTvRemoteController(client: client);
      addTearDown(() {
        controller.dispose();
        client.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkOledTheme,
          home: Scaffold(
            body: TvKeyboardBottomSheet(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Interstellar');
      await tester.tap(find.text('Send to TV'));
      await tester.pumpAndSettle();

      expect(client.sentTexts, contains('Interstellar'));
      expect(find.text('Sent "Interstellar" to TV'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });
  });

  group('Zero Overflow on Compact Mobile Viewports (360x640, 375x812)', () {
    for (final entry in <(Size, AppThemeMode)>[
      (const Size(360, 640), AppThemeMode.light),
      (const Size(360, 640), AppThemeMode.dark),
      (const Size(360, 640), AppThemeMode.darkOled),
      (const Size(375, 812), AppThemeMode.dark),
      (const Size(375, 812), AppThemeMode.darkOled),
    ]) {
      final size = entry.$1;
      final mode = entry.$2;
      testWidgets(
        'RemoteScreen renders without overflow at ${size.width.toInt()}x${size.height.toInt()} in ${mode.label}',
        (WidgetTester tester) async {
          final client = MockTvClient();
          final controller = DefaultTvRemoteController(client: client);
          addTearDown(() {
            controller.dispose();
            client.dispose();
          });

          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);

          await tester.pumpWidget(
            LgRemoteApp(
              controller: controller,
              initialThemeMode: mode,
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('DiscoverySheet renders without overflow at 360x640 in Light mode',
        (WidgetTester tester) async {
      final client = MockTvClient();
      final controller = DefaultTvRemoteController(client: client);
      addTearDown(() {
        controller.dispose();
        client.dispose();
      });

      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: DiscoverySheet(controller: controller),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(tester.takeException(), isNull);
    });
  });
}
