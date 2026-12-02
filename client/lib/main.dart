import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

import 'providers/client_auth.dart';
import 'screens/login_screen.dart';
import 'screens/client_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppEnvironment.initialize();
  runApp(const ClientApp());
}

class ClientApp extends StatelessWidget {
  const ClientApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppEnvironment.isConfigured) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Configuration Supabase requise. Copiez '
                'supabase.local.json.example vers supabase.local.json, '
                'renseignez l URL et la cle publique du projet, puis lancez '
                'Flutter avec --dart-define-from-file=../supabase.local.json.',
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => ClientAuth(),
      child: Consumer<ClientAuth>(
        builder: (_, auth, __) => MaterialApp(
          title: 'FasoColis Client',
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
              : auth.isClient
                  ? const ClientShell()
                  : const LoginScreen(),
        ),
      ),
    );
  }
}
