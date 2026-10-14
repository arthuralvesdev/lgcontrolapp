import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'client/mock_tv_client.dart';
import 'client/tv_client.dart';
import 'client/webos_tv_client.dart';
import 'controllers/tv_remote_controller.dart';
import 'models/connection_state.dart';
import 'models/tv_device.dart';
import 'theme/app_theme.dart';
import 'ui/discovery_sheet.dart';
import 'ui/remote_screen.dart';
import 'ui/text_input_dialog.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set system UI overlay style for immersive dark remote experience
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final previewMode = Platform.environment['REMOTE_PREVIEW_MODE'];
  final TvClient client;
  final DefaultTvRemoteController controller;

  if (previewMode != null) {
    client = MockTvClient(
      initialState: previewMode == 'disconnected'
          ? TvConnectionState.disconnected
          : TvConnectionState.connected,
    );
    controller = DefaultTvRemoteController(client: client);
  } else {
    client = WebOsTvClient();
    controller = DefaultTvRemoteController(client: client);
  }

  runApp(LgRemoteApp(
    controller: controller,
    previewMode: previewMode,
  ));
}

class LgRemoteApp extends StatelessWidget {
  const LgRemoteApp({
    super.key,
    required this.controller,
    this.previewMode,
  });

  final TvRemoteController controller;
  final String? previewMode;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LG TV Remote',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: RemoteAppHost(
        controller: controller,
        previewMode: previewMode,
      ),
    );
  }
}

class RemoteAppHost extends StatefulWidget {
  const RemoteAppHost({
    super.key,
    required this.controller,
    this.previewMode,
  });

  final TvRemoteController controller;
  final String? previewMode;

  @override
  State<RemoteAppHost> createState() => _RemoteAppHostState();
}

class _RemoteAppHostState extends State<RemoteAppHost> {
  @override
  void initState() {
    super.initState();
    if (widget.previewMode != null) {
      if (widget.previewMode != 'disconnected') {
        widget.controller.connect(const TvDevice(
          id: 'tv_c1',
          name: 'ArthurTV (Living Room)',
          host: '192.168.1.19',
          modelName: 'OLED48C1PSA',
          isSaved: true,
        ));
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _triggerPreviewModal();
      });
    }
  }

  void _triggerPreviewModal() {
    if (!mounted) return;
    if (widget.previewMode == 'discovery') {
      DiscoverySheet.show(context, controller: widget.controller);
    } else if (widget.previewMode == 'keyboard') {
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) => TvKeyboardBottomSheet(controller: widget.controller),
      );
    } else if (widget.previewMode == 'power') {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.cardSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.buttonBorder),
          ),
          title: const Row(
            children: [
              Icon(Icons.power_settings_new_rounded, color: AppColors.powerRed),
              SizedBox(width: 10),
              Text('Power Off TV?'),
            ],
          ),
          content: const Text(
            'Are you sure you want to turn off ArthurTV (OLED48C1PSA)?',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.powerRed,
              ),
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Turn Off'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return RemoteScreen(controller: widget.controller);
  }
}
