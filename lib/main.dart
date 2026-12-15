import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/env.dart';
import 'core/state.dart';
import 'core/strings.dart';
import 'core/theme.dart';
import 'features/auth/change_password_page.dart';
import 'features/auth/login_page.dart';
import 'features/profile/profile_page.dart';
import 'features/shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: '.env');
  await loadLang();
  // HTTPS only in release builds.
  if (!kDebugMode && !Env.apiBaseUrl.startsWith('https://')) {
    throw StateError('API_BASE_URL must use https in release builds');
  }
  runApp(const ProviderScope(child: StudentApp()));
}

class StudentApp extends ConsumerWidget {
  const StudentApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(langProvider);
    final auth = ref.watch(authProvider);
    final Widget home = switch (auth.status) {
      AuthStatus.loading => const Scaffold(body: Center(child: CircularProgressIndicator())),
      AuthStatus.signedOut => const LoginPage(),
      AuthStatus.mustChangePassword => const ChangePasswordPage(forced: true),
      AuthStatus.signedIn => const Shell(),
    };
    return MaterialApp(
      title: Env.appName,
      debugShowCheckedModeBanner: false,
      key: ValueKey('${auth.status}-$lang'), // resets pushed screens on sign-out / language change
      theme: buildTheme(),
      home: home,
    );
  }
}
