import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/config/api_config.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/providers/auth_provider.dart';
import 'shared/widgets/main_shell.dart';

class FitXProMemberApp extends ConsumerStatefulWidget {
  const FitXProMemberApp({super.key});

  @override
  ConsumerState<FitXProMemberApp> createState() => _FitXProMemberAppState();
}

class _FitXProMemberAppState extends ConsumerState<FitXProMemberApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(unauthorizedCallbackProvider.notifier).setCallback(() {
        ref.read(authProvider.notifier).logout();
      });
      await ref.read(apiBaseUrlProvider.notifier).init();
      await ref.read(authProvider.notifier).restoreSession();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return MaterialApp(
      title: 'FITX PRO',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: !auth.isInitialized
          ? const _SplashScreen()
          : (auth.isAuthenticated
              ? KeyedSubtree(
                  key: ValueKey(auth.username ?? 'member'),
                  child: const MainShell(),
                )
              : const LoginScreen()),
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'FITX PRO',
              style: AppText.display(
                size: 46,
                weight: FontWeight.w800,
                color: AppColors.red,
                letterSpacing: 0.08,
              ),
            ),
            const SizedBox(height: 16),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: AppColors.red,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
