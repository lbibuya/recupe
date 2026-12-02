import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

import 'providers/admin_auth.dart';
import 'screens/login_screen.dart';
import 'screens/admin_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppEnvironment.initialize();
  runApp(const AdministrationApp());
}

class AdministrationApp extends StatelessWidget {
  const AdministrationApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppEnvironment.isConfigured) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Center(child: Text('Configuration Supabase requise')),
        ),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => AdminAuth(),
      child: Consumer<AdminAuth>(
        builder: (_, auth, __) => MaterialApp(
          title: 'FasoColis Administration',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'Inter',
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFFFF6B00),
              primary: const Color(0xFFFF6B00),
              secondary: const Color(0xFF111111),
              error: const Color(0xFFFF3B30),
            ),
            scaffoldBackgroundColor: const Color(0xFFF8F9FA),
          ),
          home: auth.loading
              ? const Scaffold(body: Center(child: CircularProgressIndicator()))
              : auth.needsPasswordUpdate
                  ? PasswordRecoveryScreen(onSubmit: auth.updatePassword)
              : auth.isAdmin
                  ? const AdminShell()
                  : const LoginScreen(),
        ),
      ),
    );
  }
}
