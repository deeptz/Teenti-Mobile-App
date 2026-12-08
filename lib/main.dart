import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'screens/home_shell_screen.dart';
import 'screens/sign_in_screen.dart';
import 'services/app_state.dart';
import 'widgets/common.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Checks the saved token (GET /me) during native launch.
  appState.restoreSession();
  runApp(const TeentiApp());
}

class TeentiApp extends StatelessWidget {
  const TeentiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => MaterialApp(
        title: 'Teenti',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: appState.themeMode,
        navigatorKey: navigatorKey,
        home: const AuthGate(),
      ),
    );
  }
}

/// Chooses between sign-in and the main screen. When the server rejects the
/// token (401), the state is cleared and this shows the sign-in screen.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        if (appState.starting) {
          return const Scaffold(body: Spinner());
        }
        if (appState.startError != null) {
          return Scaffold(
            body: ErrorView(
              message: appState.startError!,
              onRetry: appState.restoreSession,
            ),
          );
        }
        return appState.signedIn ? const HomeShell() : const SignInScreen();
      },
    );
  }
}
