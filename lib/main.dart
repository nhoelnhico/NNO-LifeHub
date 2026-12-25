import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/theme/matrix_theme.dart';
import 'core/widgets/matrix_lock_screen.dart';
import 'core/widgets/matrix_splash_screen.dart';
import 'data/store/lifehub_store.dart';
import 'features/shell/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Color(0xFF060A06),
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF060A06),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  final store = LifeHubStore();
  // Fire store initialization immediately while Matrix ASCII boot animation plays
  store.init();

  runApp(NnoLifeHubApp(store: store));
}

class NnoLifeHubApp extends StatefulWidget {
  const NnoLifeHubApp({
    super.key,
    required this.store,
    this.skipSplash = false,
  });

  final LifeHubStore store;
  final bool skipSplash;

  @override
  State<NnoLifeHubApp> createState() => _NnoLifeHubAppState();
}

class _NnoLifeHubAppState extends State<NnoLifeHubApp> {
  late bool _showSplash;
  bool _unlocked = false;

  @override
  void initState() {
    super.initState();
    _showSplash = !widget.skipSplash;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final settings = widget.store.settings;
        final needsUnlock = settings.lockEnabled && !_unlocked;

        return MaterialApp(
          title: 'NNO-LifeHub',
          debugShowCheckedModeBanner: false,
          theme: MatrixTheme.build(dark: false),
          darkTheme: MatrixTheme.build(dark: true),
          themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: _showSplash
              ? MatrixSplashScreen(
                  onComplete: () {
                    if (mounted) setState(() => _showSplash = false);
                  },
                )
              : needsUnlock
                  ? MatrixLockScreen(
                      isPasswordMode: settings.lockIsPassword,
                      onVerify: widget.store.verifySecret,
                      onUnlocked: () => setState(() => _unlocked = true),
                    )
                  : MainShell(
                      store: widget.store,
                      onReplayBoot: () => setState(() => _showSplash = true),
                      onLockNow: () => setState(() => _unlocked = false),
                    ),
        );
      },
    );
  }
}
