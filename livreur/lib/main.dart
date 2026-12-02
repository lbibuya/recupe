import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fasocolis_shared/fasocolis_shared.dart';

import 'providers/auth_provider.dart';
import 'providers/delivery_provider.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppEnvironment.initialize();
  final configured = AppEnvironment.isConfigured;
  runApp(LivreurApp(configured: configured));
}

class LivreurApp extends StatelessWidget {
  const LivreurApp({super.key, required this.configured});
  final bool configured;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => DeliveryProvider()),
      ],
      child: MaterialApp(
        title: 'Livraison Livreur',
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
          appBarTheme: const AppBarTheme(
            backgroundColor: Color(0xFFF8F9FA),
            foregroundColor: Color(0xFF111111),
            elevation: 0,
            centerTitle: false,
          ),
          cardTheme: CardThemeData(
            color: Colors.white,
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
        home: configured
            ? Consumer<AuthProvider>(
                builder: (_, auth, __) {
                  if (auth.loading) {
                    return const Scaffold(
                        body: Center(child: CircularProgressIndicator()));
                  }
                  if (auth.needsPasswordUpdate) {
                    return PasswordRecoveryScreen(onSubmit: auth.updatePassword);
                  }
                  return auth.isLivreur
                      ? const HomeScreen()
                      : const LoginScreen();
                },
              )
            : const _ConfigurationScreen(),
      ),
    );
  }
}

class _ConfigurationScreen extends StatelessWidget {
  const _ConfigurationScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.settings_rounded,
                        size: 42, color: Color(0xFFFF6B00)),
                    const SizedBox(height: 16),
                    Text('Configuration requise',
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    const Text(
                        'Ajoutez SUPABASE_URL et SUPABASE_ANON_KEY, puis relancez l’application.',
                        textAlign: TextAlign.center),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}
