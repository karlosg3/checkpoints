import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'features/goals/presentation/providers/goals_di_providers.dart';
import 'features/goals/presentation/providers/theme_mode_provider.dart';
import 'features/goals/presentation/screens/checkpoints_shell.dart';
import 'features/goals/presentation/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const CheckpointsApp(),
    ),
  );
}

class CheckpointsApp extends ConsumerWidget {
  const CheckpointsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: themeMode,
      home: const _CheckpointsRootHost(),
    );
  }
}

class _CheckpointsRootHost extends ConsumerWidget {
  const _CheckpointsRootHost();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final splashState = ref.watch(splashProvider);

    return Stack(
      fit: StackFit.expand,
      children: [
        const CheckpointsShell(),
        if (splashState.isShowing)
          CheckpointsSplashScreen(
            key: ValueKey<int>(splashState.replayToken),
            onFinished: () {
              ref.read(splashProvider.notifier).markSplashCompleted();
            },
          ),
      ],
    );
  }
}
