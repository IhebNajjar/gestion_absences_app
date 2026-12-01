import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'providers/attendance_provider.dart';
import 'providers/ai_assistant_provider.dart';
import 'providers/audit_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/claim_provider.dart';
import 'providers/supervision_provider.dart';
import 'providers/timetable_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // English is the only user-facing language of the platform.
  await initializeDateFormatting('en_US', null);

  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    debugPrint('Could not load .env: $e');
  }

  final supabaseUrl = dotenv.env['SUPABASE_URL'] ?? '';
  final supabaseKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';

  if (supabaseUrl.isNotEmpty &&
      supabaseKey.isNotEmpty &&
      !supabaseUrl.contains('your-project-id')) {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabaseKey,
      );
    } catch (e) {
      debugPrint('Supabase init failed, offline demo mode enabled: $e');
    }
  }

  runApp(const EduPresenceApp());
}

class EduPresenceApp extends StatelessWidget {
  const EduPresenceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => TimetableProvider()),
        ChangeNotifierProvider(create: (_) => AttendanceProvider()),
        ChangeNotifierProvider(create: (_) => ClaimProvider()),
        ChangeNotifierProvider(create: (_) => AuditProvider()),
        ChangeNotifierProvider(create: (_) => SupervisionProvider()),
        ChangeNotifierProvider(create: (_) => AiAssistantProvider()),
      ],
      child: MaterialApp(
        title: 'EduPresence — DSI 31 Attendance',
        debugShowCheckedModeBanner: false,
        locale: const Locale('en', 'US'),
        theme: AppTheme.build(),
        home: const AuthGate(),
      ),
    );
  }
}

/// Keeps the authentication boundary in one place: the login screen is only
/// replaced by the workspace once a profile is active.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      child: auth.isAuthenticated
          ? const HomeShell(key: ValueKey('workspace'))
          : const LoginScreen(key: ValueKey('login')),
    );
  }
}
