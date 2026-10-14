import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'client/webos_tv_client.dart';
import 'controllers/tv_remote_controller.dart';
import 'theme/app_theme.dart';
import 'ui/remote_screen.dart';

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

  // Production WebOS client for LG webOS TV communication
  final client = WebOsTvClient();
  final controller = DefaultTvRemoteController(client: client);

  runApp(LgRemoteApp(controller: controller));
}

class LgRemoteApp extends StatelessWidget {
  const LgRemoteApp({
    super.key,
    required this.controller,
  });

  final TvRemoteController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'LG TV Remote',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: RemoteScreen(controller: controller),
    );
  }
}
