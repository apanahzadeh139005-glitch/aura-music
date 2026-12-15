import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'home_shell.dart';
import 'play_tracker.dart';
import 'player_service.dart';
import 'settings.dart';
import 'theme.dart';
import 'user_data.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await Settings.instance.init();
  await PlayerService.instance.init();
  await UserData.instance.init();
  PlayTracker.instance.start();
  runApp(const AuraApp());
}

class AuraApp extends StatelessWidget {
  const AuraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.instance,
      builder: (context, _) {
        final s = Settings.instance;
        return MaterialApp(
          key: ValueKey(s.lang),
          title: 'Aura Music',
          debugShowCheckedModeBanner: false,
          themeMode: s.themeMode,
          theme: AuraTheme.build(Brightness.light),
          darkTheme: AuraTheme.build(Brightness.dark),
          builder: (context, child) =>
              Directionality(textDirection: s.direction, child: child!),
          home: const HomeShell(),
        );
      },
    );
  }
}