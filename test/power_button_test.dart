import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lg_remote_control/client/mock_tv_client.dart';
import 'package:lg_remote_control/controllers/tv_remote_controller.dart';
import 'package:lg_remote_control/models/tv_device.dart';
import 'package:lg_remote_control/theme/app_theme.dart';
import 'package:lg_remote_control/ui/power_button.dart';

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

  Widget buildTestWidget({bool requireConfirmation = true}) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(
        body: Center(
          child: PowerButton(
            controller: controller,
            requireConfirmation: requireConfirmation,
          ),
        ),
      ),
    );
  }

  testWidgets('Power button toggles without confirmation when disconnected',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final initialPower = controller.isPowerOn;

    // Tap power button
    await tester.tap(find.byType(PowerButton));
    await tester.pumpAndSettle();

    expect(find.text('Power Off TV?'), findsNothing);
    expect(controller.isPowerOn, equals(!initialPower));
  });

  testWidgets('Power button prompts confirmation dialog when connected',
      (WidgetTester tester) async {
    const device = TvDevice(
      id: 'active-tv',
      name: 'Main OLED',
      host: '192.168.1.80',
    );
    await controller.connect(device);

    await tester.pumpWidget(buildTestWidget(requireConfirmation: true));
    await tester.pumpAndSettle();

    // Tap power button
    await tester.tap(find.byType(PowerButton));
    await tester.pumpAndSettle();

    // Confirmation dialog should be visible
    expect(find.text('Power Off TV?'), findsOneWidget);
    expect(
        find.text('Turn off "Main OLED"? This will place the TV in standby.'),
        findsOneWidget);

    // Cancel dialog
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Power Off TV?'), findsNothing);
    expect(controller.isConnected, isTrue);

    // Tap again and confirm
    await tester.tap(find.byType(PowerButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Power Off'));
    await tester.pumpAndSettle();

    expect(controller.isConnected, isFalse);
    expect(controller.isPowerOn, isFalse);
  });
}
