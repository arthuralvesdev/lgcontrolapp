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

  const initialMode = AppThemeMode.dark;
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlayStyleFor(initialMode));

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
    initialThemeMode: initialMode,
  ));
}

class LgRemoteApp extends StatefulWidget {
  const LgRemoteApp({
    super.key,
    required this.controller,
    this.previewMode,
    this.initialThemeMode = AppThemeMode.dark,
  });

  final TvRemoteController controller;
  final String? previewMode;
  final AppThemeMode initialThemeMode;

  @override
  State<LgRemoteApp> createState() => _LgRemoteAppState();
}

class _LgRemoteAppState extends State<LgRemoteApp> {
  late AppThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  void _cycleThemeMode() {
    setState(() {
      _themeMode = _themeMode.next;
    });
    SystemChrome.setSystemUIOverlayStyle(AppTheme.overlayStyleFor(_themeMode));
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LG TV Remote',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.forMode(_themeMode),
      home: RemoteAppHost(
        controller: widget.controller,
        previewMode: widget.previewMode,
        themeMode: _themeMode,
        onCycleTheme: _cycleThemeMode,
      ),
    );
  }
}

class RemoteAppHost extends StatefulWidget {
  const RemoteAppHost({
    super.key,
    required this.controller,
    this.previewMode,
    this.themeMode = AppThemeMode.dark,
    this.onCycleTheme,
  });

  final TvRemoteController controller;
  final String? previewMode;
  final AppThemeMode themeMode;
  final VoidCallback? onCycleTheme;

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
    final c = context.craftColors;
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
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.lg),
            side: BorderSide(color: c.divider),
          ),
          title: Row(
            children: [
              Icon(Icons.power_settings_new_rounded, color: c.danger),
              const SizedBox(width: 10),
              const Text('Power Off TV?'),
            ],
          ),
          content: Text(
            'Are you sure you want to turn off ArthurTV (OLED48C1PSA)?',
            style: TextStyle(color: c.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.danger,
                foregroundColor: Colors.white,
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
    return RemoteScreen(
      controller: widget.controller,
      themeMode: widget.themeMode,
      onCycleTheme: widget.onCycleTheme,
    );
  }
}
